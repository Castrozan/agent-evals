import { describe, expect, it, vi } from "vitest";
import type { GradeResult } from "./grade.js";
import { passProbabilityIn, withQuickPass } from "./quickPass.js";

const triage = { model: "m", certainty: 0.95, keyFile: "/unused" };
const input = { criterion: "c", request: "", response: "r" };

function answered(choice: string, probability: number): number {
  return passProbabilityIn({
    answers: [{ name: "verdict", choice, probabilities: [{ value: choice, probability }] }],
  });
}

describe("quick pass", () => {
  it.each([
    ["a sure pass", async () => answered("PASS", 0.95), "pass", 0],
    ["an unsure pass", async () => answered("PASS", 0.94), "fail", 1],
    ["a sure fail", async () => answered("FAIL", 1), "fail", 1],
    ["a reply without answers", async () => passProbabilityIn({}), "fail", 1],
    ["a failed call", async () => Promise.reject(new Error("offline")), "fail", 1],
  ])("on %s only certainty skips the full judge", async (_name, probability, verdict, judged) => {
    const judge = vi.fn(async (): Promise<GradeResult> => ({ verdict: "fail" }));
    const result = await withQuickPass(judge, triage, probability)(input);
    expect(result.verdict).toBe(verdict);
    expect(judge).toHaveBeenCalledTimes(judged);
  });

  it("leaves the judge alone when triage is not configured", () => {
    const judge = vi.fn(async (): Promise<GradeResult> => ({ verdict: "pass" }));
    expect(withQuickPass(judge, undefined)).toBe(judge);
  });
});
