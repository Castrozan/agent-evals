import { execFileSync } from "node:child_process";
import fs from "node:fs";
import path from "node:path";
import type { Baseline } from "../../domain/baseline.js";

function gitOutput(directory: string, gitArguments: string[]): string | undefined {
  try {
    return execFileSync("git", gitArguments, { cwd: directory, encoding: "utf8", stdio: ["ignore", "pipe", "ignore"] });
  } catch {
    return undefined;
  }
}

function contentAtRevision(directory: string, revision: string, fileName: string): string | undefined {
  return gitOutput(directory, ["show", `${revision}:./${fileName}`]);
}

export function previousCommittedBaseline(root: string, baselinePath: string): Baseline | undefined {
  const absolutePath = path.resolve(root, baselinePath);
  const directory = path.dirname(absolutePath);
  const fileName = path.basename(absolutePath);
  const commits = (gitOutput(directory, ["log", "--format=%H", "-n", "2", "--", fileName]) ?? "")
    .split("\n")
    .filter(Boolean);
  const headContent = contentAtRevision(directory, "HEAD", fileName);
  const workingContent = fs.existsSync(absolutePath) ? fs.readFileSync(absolutePath, "utf8") : undefined;
  const workingCopyChanged = headContent !== undefined && workingContent !== headContent;
  const previousCommit = workingCopyChanged ? commits[0] : commits[1];
  const previousContent =
    previousCommit === undefined ? undefined : contentAtRevision(directory, previousCommit, fileName);
  return previousContent === undefined ? undefined : (JSON.parse(previousContent) as Baseline);
}
