// Request-detail truncation must PRESERVE THE SHAPE, not replace the body.
//
// Two bugs this covers:
//   1. truncateField() replaced an over-cap body with
//      {"_truncated":true,"_preview":"..."} — the stored `request` lost its
//      `messages` array, so POST /api/usage/request-details/:id/replay
//      answered "Stored request has no messages to replay" for every big
//      request, and the panel showed nothing useful.
//   2. The passthrough stream reader only read `choices[0].delta.content`, so
//      a CLAUDE-format provider stream (content_block_delta / delta.text)
//      accumulated no content and the stored response was
//      "[Empty streaming response]".
import { describe, it, expect } from "vitest";

import { __test__ as requestDetails } from "@/lib/db/repos/requestDetailsRepo.js";
import { createSSEStream } from "../../open-sse/utils/stream.js";

const { truncateField } = requestDetails;

describe("truncateField — shape-preserving truncation", () => {
  it("keeps a small body intact", () => {
    const body = { model: "m", messages: [{ role: "user", content: "hi" }] };
    expect(truncateField(body, 5 * 1024)).toEqual(body);
  });

  it("keeps `messages` (and its length) when the body exceeds the cap", () => {
    const messages = [{ role: "system", content: "S".repeat(50_000) }];
    const body = { model: "m", stream: true, messages };
    const out = truncateField(body, 5 * 1024);

    expect(out._truncated).toBe(true);
    expect(out._originalSize).toBe(JSON.stringify(body).length);
    expect(Array.isArray(out.messages)).toBe(true);
    expect(out.messages).toHaveLength(1);
    expect(out.messages[0].role).toBe("system");
    expect(out.model).toBe("m");
    expect(out.stream).toBe(true);
  });

  it("marks the elision inside the shortened string leaf", () => {
    const body = { messages: [{ role: "user", content: "X".repeat(50_000) }] };
    const out = truncateField(body, 5 * 1024);
    expect(out.messages[0].content).toContain("chars elided");
    expect(out.messages[0].content.length).toBeLessThan(50_000);
  });

  it("fits inside the cap when the body is huge", () => {
    const body = { messages: [{ role: "user", content: "Y".repeat(2_000_000) }] };
    const out = truncateField(body, 5 * 1024);
    expect(JSON.stringify(out).length).toBeLessThanOrEqual(5 * 1024);
    expect(out.messages[0].content.length).toBeGreaterThan(0);
  });

  it("keeps array length even with many elements", () => {
    const messages = Array.from({ length: 50 }, (_, i) => ({
      role: i % 2 ? "assistant" : "user",
      content: "Z".repeat(20_000),
    }));
    const out = truncateField({ messages }, 5 * 1024);
    expect(out.messages).toHaveLength(50);
  });
});

describe("passthrough stream accumulates Claude-format content", () => {
  const claudeChunk = (text) =>
    JSON.stringify({
      type: "content_block_delta",
      index: 0,
      delta: { type: "text_delta", text },
    });

  async function run(sse) {
    const stream = createSSEStream({ mode: "passthrough", provider: "minimax-code-global" });
    const writer = stream.writable.getWriter();
    const reader = stream.readable.getReader();
    const decoder = new TextDecoder();
    const readPromise = (async () => {
      let out = "";
      for (;;) {
        const { done, value } = await reader.read();
        if (done) break;
        out += decoder.decode(value, { stream: true });
      }
      return out;
    })();
    await writer.write(new TextEncoder().encode(sse));
    await writer.close();
    return readPromise;
  }

  it("accumulates text from a Claude-format provider stream", async () => {
    let captured = null;
    const stream = createSSEStream({
      mode: "passthrough",
      provider: "minimax-code-global",
      onStreamComplete: (contentObj) => { captured = contentObj; },
    });
    const writer = stream.writable.getWriter();
    const reader = stream.readable.getReader();
    const readPromise = (async () => {
      for (;;) {
        const { done } = await reader.read();
        if (done) break;
      }
    })();
    await writer.write(new TextEncoder().encode(
      `data: ${claudeChunk("Hello ")}\n\ndata: ${claudeChunk("world")}\n\ndata: [DONE]\n\n`
    ));
    await writer.close();
    await readPromise;

    expect(captured).toBeTruthy();
    expect(captured.content).toBe("Hello world");
  });

  it("still accumulates OpenAI-format content", async () => {
    let captured = null;
    const stream = createSSEStream({
      mode: "passthrough",
      provider: "openai",
      onStreamComplete: (contentObj) => { captured = contentObj; },
    });
    const writer = stream.writable.getWriter();
    const reader = stream.readable.getReader();
    const readPromise = (async () => {
      for (;;) {
        const { done } = await reader.read();
        if (done) break;
      }
    })();
    const openaiChunk = JSON.stringify({
      id: "c1", object: "chat.completion.chunk", created: 1, model: "m",
      choices: [{ index: 0, delta: { content: "hi" }, finish_reason: null }],
    });
    await writer.write(new TextEncoder().encode(`data: ${openaiChunk}\n\ndata: [DONE]\n\n`));
    await writer.close();
    await readPromise;

    expect(captured.content).toBe("hi");
  });
});
