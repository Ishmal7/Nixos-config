import { existsSync, readdirSync, readFileSync } from "node:fs";
import { join } from "node:path";
import { gradeCandidate } from "./grade";
import { loadTasks } from "./tasks";
import type { GradeResult, Task } from "./types";

const BENCH_ROOT = new URL("..", import.meta.url).pathname;
const SCRATCH_ROOT = "/tmp/opencode/model-bench-v2/validate-scratch";

function listFiles(dir: string): string[] {
  if (!existsSync(dir)) return [];
  const out: string[] = [];
  const walk = (current: string) => {
    for (const entry of readdirSync(current, { withFileTypes: true })) {
      const full = join(current, entry.name);
      if (entry.isDirectory()) walk(full);
      else if (entry.isFile()) out.push(full);
    }
  };
  walk(dir);
  return out.sort();
}

function summarize(result: GradeResult): string {
  if (result.pass) return "PASS";
  const detail = (result.stderr || result.stdout).trim().split("\n").slice(-3).join(" | ");
  return `FAIL(${result.exitCode}${result.timedOut ? ",timeout" : ""}) ${detail.slice(0, 300)}`;
}

async function main(): Promise<void> {
  const tasksDir = process.argv[2] ?? join(BENCH_ROOT, "tasks");
  const tasks = loadTasks(tasksDir);
  let failures = 0;

  for (const task of tasks) {
    const solutionPath = join(task.dir, "solution", task.target);
    if (!existsSync(solutionPath)) {
      console.log(`[${task.id}] MISSING solution at ${solutionPath}`);
      failures++;
      continue;
    }
    const solution = readFileSync(solutionPath, "utf8");
    const solutionResult = await gradeCandidate(task, solution, SCRATCH_ROOT);
    if (!solutionResult.pass) {
      console.log(`[${task.id}] solution ${summarize(solutionResult)}`);
      failures++;
    } else {
      console.log(`[${task.id}] solution PASS (${solutionResult.durationMs}ms)`);
    }

    const mutantFiles = listFiles(join(task.dir, "mutants"));
    if (mutantFiles.length === 0) {
      console.log(`[${task.id}] NO mutants`);
      failures++;
      continue;
    }
    for (const file of mutantFiles) {
      const result = await gradeCandidate(task, readFileSync(file, "utf8"), SCRATCH_ROOT);
      const name = file.slice(join(task.dir, "mutants").length + 1);
      if (result.pass) {
        console.log(`[${task.id}] mutant ${name} unexpectedly PASSED`);
        failures++;
      } else {
        console.log(`[${task.id}] mutant ${name} failed as expected (${result.durationMs}ms)`);
      }
    }
  }

  console.log(`\nValidated ${tasks.length} tasks, ${failures} failures`);
  process.exit(failures === 0 ? 0 : 1);
}

await main();
