import { describe, it, expect, vi, beforeEach } from "vitest";

vi.mock("@/lib/localDb", () => ({
  getApiKeyById: vi.fn(async () => ({ id: "k1" })),
  updateApiKey: vi.fn(async (id, data) => ({ id, ...data })),
  deleteApiKey: vi.fn(),
}));
vi.mock("@/dashboardGuard", () => ({ isLocalRequest: vi.fn(), isMemberSession: vi.fn() }));
import { updateApiKey } from "@/lib/localDb";
import { PUT } from "@/app/api/keys/[id]/route.js";

const put = (body) => PUT(new Request("http://localhost/api/keys/k1", {
  method: "PUT", body: JSON.stringify(body),
}), { params: Promise.resolve({ id: "k1" }) });
beforeEach(() => vi.clearAllMocks());

describe("API key policy updates", () => {
  it("updates upstream fields alongside fork policies without accepting secrets or counters", async () => {
    const response = await put({ name: " Renamed ", note: " note ", limit: { type: "tokens", value: 100, reset: "daily" },
      expiresAt: "2030-01-01", budgetLimitCents: 500, budgetPeriod: "monthly", rpmLimit: 12, tpmLimit: 345,
      key: "never-write", budgetSpentCents: 999, budgetStartedAt: "never-write" });
    expect(response.status).toBe(200);
    expect(updateApiKey).toHaveBeenCalledWith("k1", { name: "Renamed", note: "note", limit: { type: "tokens", value: 100, reset: "daily" },
      expiresAt: "2030-01-01T00:00:00.000Z", budgetLimitCents: 500, budgetPeriod: "monthly", rpmLimit: 12, tpmLimit: 345 });
  });
  it("clears nullable policies and leaves omitted policies untouched", async () => {
    expect((await put({ note: null, limit: null, expiresAt: null })).status).toBe(200);
    expect(updateApiKey).toHaveBeenLastCalledWith("k1", { note: null, limit: null, expiresAt: null });
    await put({ isActive: false });
    expect(updateApiKey).toHaveBeenLastCalledWith("k1", { isActive: false });
  });
  it.each([{ note: 123 }, { note: "x".repeat(10001) }, { name: " " }, { limit: { type: "invalid", value: 1 } },
    { expiresAt: "bad-date" }, { rpmLimit: -1 }, { tpmLimit: -1 }, { budgetLimitCents: -1 }])("rejects invalid input %j before writing", async (body) => {
    expect((await put(body)).status).toBe(400);
    expect(updateApiKey).not.toHaveBeenCalled();
  });
});
