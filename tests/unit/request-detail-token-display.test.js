// RequestDetailsTab token display helpers (issue #3890).
// The component is "use client" JSX, so the pure helpers live in
// tokenDisplay.js and are imported here directly.
import { describe, it, expect } from "vitest";
import { getOutputTokens, getInputTokens, getCacheHitRatio } from "@/app/(dashboard)/dashboard/usage/components/tokenDisplay.js";

describe("getOutputTokens — issue #3890", () => {
  it("Claude-format usage {output_tokens: 100} displays 100, not 0", () => {
    expect(getOutputTokens({ input_tokens: 50, output_tokens: 100 })).toBe(100);
  });

  it("OpenAI-format usage {completion_tokens: 100} still displays 100", () => {
    expect(getOutputTokens({ prompt_tokens: 50, completion_tokens: 100 })).toBe(100);
  });

  it("missing/empty tokens → 0, no throw", () => {
    expect(getOutputTokens(undefined)).toBe(0);
    expect(getOutputTokens(null)).toBe(0);
    expect(getOutputTokens({})).toBe(0);
    expect(() => getOutputTokens(undefined).toLocaleString()).not.toThrow();
  });

  it("input helper unchanged: Claude input_tokens fallback still works", () => {
    expect(getInputTokens({ input_tokens: 50 })).toBe(50);
  });
});

describe("getCacheHitRatio — cache read share of the input tokens", () => {
  it("returns the cached/prompt percentage", () => {
    expect(getCacheHitRatio({ prompt_tokens: 1000, cached_tokens: 995 })).toBe(100);
    expect(getCacheHitRatio({ prompt_tokens: 1000, cached_tokens: 500 })).toBe(50);
  });

  it("uses the Claude field names too", () => {
    expect(getCacheHitRatio({ input_tokens: 200, cache_read_input_tokens: 100 })).toBe(50);
  });

  it("returns null when there is no prompt to divide by", () => {
    expect(getCacheHitRatio({})).toBeNull();
    expect(getCacheHitRatio(undefined)).toBeNull();
    expect(getCacheHitRatio({ prompt_tokens: 0, cached_tokens: 0 })).toBeNull();
  });

  it("never exceeds 100", () => {
    expect(getCacheHitRatio({ prompt_tokens: 100, cached_tokens: 200 })).toBe(100);
  });
});
