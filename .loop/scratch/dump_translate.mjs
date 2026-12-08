// Reproduce the openai->claude translation the router does for minimax-code-global
// and dump the outgoing body so we can see the prefix shape.
import { claudeToOpenAIRequest } from "../../open-sse/translator/request/claude-to-openai.js";
import { openaiToClaudeRequest } from "../../open-sse/translator/request/openai-to-claude.js";
import { prepareClaudeRequest } from "../../open-sse/translator/formats/claude.js";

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

const asClaude = openaiToClaudeRequest("MiniMax-M3.1-Flash", body, false);
const prepared = prepareClaudeRequest(asClaude, "minimax-code-global", null, "conn-1", {}, "sess-1");

console.log("=== system blocks ===");
for (const b of prepared.system || []) {
  console.log(`  text[${String(b.text).length}] cc=${JSON.stringify(b.cache_control)} head=${String(b.text).slice(0, 70)}`);
}
console.log("=== tools ===");
for (const t of prepared.tools || []) {
  console.log(`  ${t.name} cc=${JSON.stringify(t.cache_control)}`);
}
console.log("=== messages ===");
for (const m of prepared.messages || []) {
  const parts = Array.isArray(m.content) ? m.content : [{ type: "str", text: m.content }];
  for (const p of parts) {
    const txt = typeof p.content === "string" ? p.content : (p.text ?? "");
    console.log(`  role=${m.role} type=${p.type} len=${String(txt).length} cc=${JSON.stringify(p.cache_control)}`);
  }
}
console.log("=== back to openai (round trip) ===");
const back = claudeToOpenAIRequest("MiniMax-M3.1-Flash", prepared, false);
for (const m of back.messages || []) {
  const c = typeof m.content === "string" ? m.content : JSON.stringify(m.content);
  console.log(`  role=${m.role} len=${String(c).length} head=${String(c).slice(0, 60)}`);
}
