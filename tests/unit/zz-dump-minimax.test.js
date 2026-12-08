import { describe, expect, it } from "vitest";
import { translateRequest } from "../../open-sse/translator/index.js";
import { FORMATS } from "../../open-sse/translator/formats.js";

describe("dump openai->claude body for minimax", () => {
  it("prints shape", () => {
    const SYS = "P".repeat(2000);
    const TOOLRES = "T".repeat(20000);
    const body = {
      model: "MiniMax-M3.1-Flash",
      messages: [
        { role: "system", content: SYS },
        { role: "assistant", content: "calling tool" },
        { role: "tool", tool_call_id: "call_1", content: TOOLRES },
        { role: "user", content: "next" },
      ],
      tools: [{ type: "function", function: { name: "read_file", description: "d", parameters: { type: "object", properties: {} } } }],
      stream: false,
    };
    const out = translateRequest(FORMATS.OPENAI, FORMATS.CLAUDE, "MiniMax-M3.1-Flash", body, false, null, "minimax-code-global");
    console.log("system blocks:", JSON.stringify((out.system || []).map((b) => ({ len: String(b.text).length, cc: b.cache_control, head: String(b.text).slice(0, 60) })), null, 1));
    console.log("tools:", JSON.stringify((out.tools || []).map((t) => ({ name: t.name, cc: t.cache_control }))));
    for (const m of out.messages || []) {
      const parts = Array.isArray(m.content) ? m.content : [{ text: m.content }];
      for (const p of parts) {
        console.log(`msg role=${m.role} type=${p.type} len=${String(typeof p.content === "string" ? p.content : (p.text ?? "")).length} cc=${JSON.stringify(p.cache_control)}`);
      }
    }
    expect(out).toBeTruthy();
  });
});
