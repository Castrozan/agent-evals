import { describe, expect, it, vi } from "vitest";
import type { GradeResult } from "./grade.js";
import { passProbabilityIn, withQuickPass } from "./quickPass.js";

const triage = { model: "m", certainty: 0.9, keyFile: "/unused" };
const input = { criterion: "c", request: "", response: "r" };

function answered(verdict: [string, number], complete: [string, number]): number {
  const answer = (name: string, [choice, probability]: [string, number]) => ({
    name,
    choice,
    probabilities: [{ value: choice, probability }],
  });
  return passProbabilityIn({ answers: [answer("verdict", verdict), answer("complete", complete)] });
}

describe("quick pass", () => {
  it.each([
    ["a sure pass", async () => answered(["PASS", 0.9], ["PASS", 0.95]), "pass", 0],
    ["an unsure pass", async () => answered(["PASS", 0.89], ["PASS", 1]), "fail", 1],
    ["an unsure completeness", async () => answered(["PASS", 1], ["PASS", 0.89]), "fail", 1],
    ["a missing requirement", async () => answered(["PASS", 1], ["FAIL", 1]), "fail", 1],
    ["a sure fail", async () => answered(["FAIL", 1], ["PASS", 1]), "fail", 1],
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
