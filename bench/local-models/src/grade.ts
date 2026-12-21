import { spawn } from "node:child_process";
import { cpSync, existsSync, mkdirSync, mkdtempSync, rmSync, writeFileSync } from "node:fs";
import { dirname, join, resolve } from "node:path";
import type { GradeResult, Task } from "./types";

function runCheck(task: Task, cwd: string): Promise<GradeResult> {
  return new Promise((resolvePromise) => {
    const start = Date.now();
    const script = resolve(task.dir, "tests/check.sh");
    const child = spawn("bash", [script], {
      cwd,
      env: {
        ...process.env,
        NIX_PATH: process.env.NIX_PATH ?? "nixpkgs=flake:nixpkgs",
        BENCH_TASK: task.id,
        BENCH_LIB: resolve(import.meta.dir, ".."),
      },
      stdio: ["ignore", "pipe", "pipe"],
    });
    let stdout = "";
    let stderr = "";
    let timedOut = false;
    let settled = false;

    child.stdout.on("data", (d) => {
      stdout += d.toString();
    });
    child.stderr.on("data", (d) => {
      stderr += d.toString();
    });

    const timer = setTimeout(() => {
      timedOut = true;
      child.kill("SIGKILL");
    }, task.checkTimeoutMs);

    const finish = (exitCode: number | null) => {
      if (settled) return;
      settled = true;
      clearTimeout(timer);
      resolvePromise({
        pass: exitCode === 0 && !timedOut,
        exitCode,
        timedOut,
        stdout,
        stderr,
        durationMs: Date.now() - start,
      });
    };

    child.on("close", (code) => finish(code));
    child.on("error", (err) => {
      stderr += `\n${String(err)}`;
      finish(null);
    });
  });
}

export async function gradeWorkspace(task: Task, workspaceDir: string): Promise<GradeResult> {
  return runCheck(task, workspaceDir);
}

export async function gradeCandidate(task: Task, candidate: string, scratchRoot: string): Promise<GradeResult> {
  mkdirSync(scratchRoot, { recursive: true });
  const scratch = mkdtempSync(join(scratchRoot, `${task.id}-`));
  try {
    const fixtures = join(task.dir, "fixtures");
    if (existsSync(fixtures)) cpSync(fixtures, scratch, { recursive: true });
    const target = join(scratch, task.target);
    mkdirSync(dirname(target), { recursive: true });
    writeFileSync(target, candidate);
    return await runCheck(task, scratch);
  } finally {
    rmSync(scratch, { recursive: true, force: true });
  }
}
