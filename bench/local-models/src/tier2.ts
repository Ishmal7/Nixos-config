import { spawn } from "node:child_process";
import { cpSync, existsSync, mkdirSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { join, resolve } from "node:path";
import { MODELS, findModel } from "../models";
import { gradeWorkspace } from "./grade";
import { startOllamaProxy } from "./ollama-proxy";
import { loadTasks } from "./tasks";
import type { GradeResult, RunResult } from "./types";

const BENCH_ROOT = resolve(import.meta.dir, "..");
const DEFAULT_OUT = "/tmp/opencode/model-bench-v2/runs/tier2";
const OPENCODE_CLI = "/home/james/.config/ai.opencode.desktop/cli/2.4.1-x64/opencode-cli";
const TIMEOUT_MS = 10 * 60 * 1000;
const COOLDOWN_MS = 10 * 60 * 1000;
const DEFAULT_TASKS = ["mod-hardened-service", "fix-logic", "wire-options", "script-writeShellApplication"];

interface Args {
  models: string[];
  out: string;
  tasksDir: string;
  tasks: string[];
  force: boolean;
}

function parseArgs(argv: string[]): Args {
  const args: Args = {
    models: [],
    out: DEFAULT_OUT,
    tasksDir: join(BENCH_ROOT, "tasks"),
    tasks: DEFAULT_TASKS,
    force: false,
  };
  for (let i = 0; i < argv.length; i++) {
    const a = argv[i];
    if (a === "--models") args.models = argv[++i].split(",").filter(Boolean);
    else if (a === "--out") args.out = argv[++i];
    else if (a === "--tasks") args.tasks = argv[++i].split(",").filter(Boolean);
    else if (a === "--tasks-dir") args.tasksDir = argv[++i];
    else if (a === "--force") args.force = true;
    else throw new Error(`Unknown argument: ${a}`);
  }
  if (args.models.length === 0) throw new Error("--models is required");
  return args;
}

function writeOpencodeConfig(envDir: string, baseURL: string): void {
  const configDir = join(envDir, "config", "opencode");
  mkdirSync(configDir, { recursive: true });
  const models: Record<string, unknown> = {};
  for (const m of MODELS) {
    models[m.alias] = {
      modelID: m.model,
      name: m.slug,
      limit: { context: m.context },
    };
  }
  const config = {
    $schema: "https://opencode.ai/config.json",
    providers: {
      ollama: {
        name: "Ollama",
        package: "@opencode/ai/providers/openai-compatible",
        settings: { baseURL },
        models,
      },
    },
  };
  writeFileSync(join(configDir, "opencode.json"), JSON.stringify(config, null, 2));
}

function buildPrompt(taskId: string, target: string, prompt: string): string {
  return [
    `You are working inside a scratch workspace for the task "${taskId}".`,
    `Create or modify the file "${target}" in the workspace so that it satisfies the task below.`,
    "Use your file and shell tools to write the file. Do not ask questions, do not commit changes, do not access files outside the workspace, and finish with a short summary.",
    "The original one-shot instructions below may say to output only the file contents; for this run, write the file into the workspace instead (you may also print it).",
    "",
    "--- TASK ---",
    prompt,
  ].join("\n");
}

interface SpawnOutcome {
  stdout: string;
  stderr: string;
  exitCode: number | null;
  signal: string | null;
  timedOut: boolean;
  durationMs: number;
  spawnError: string | null;
}

function runOpencode(cwd: string, env: NodeJS.ProcessEnv, modelAlias: string, prompt: string): Promise<SpawnOutcome> {
  return new Promise((resolvePromise) => {
    const start = Date.now();
    const child = spawn(
      OPENCODE_CLI,
      ["run", "--standalone", "--auto", "--model", `ollama/${modelAlias}`, "--format", "json", prompt],
      { cwd, env, detached: true, stdio: ["ignore", "pipe", "pipe"] },
    );
    let stdout = "";
    let stderr = "";
    let timedOut = false;
    let spawnError: string | null = null;
    let settled = false;

    child.stdout.on("data", (d) => {
      stdout += d.toString();
    });
    child.stderr.on("data", (d) => {
      stderr += d.toString();
    });

    const killGroup = (signal: NodeJS.Signals) => {
      if (child.pid) {
        try {
          process.kill(-child.pid, signal);
        } catch {}
      }
      try {
        child.kill(signal);
      } catch {}
    };

    const timer = setTimeout(() => {
      timedOut = true;
      killGroup("SIGKILL");
    }, TIMEOUT_MS);

    const finish = (exitCode: number | null, signal: string | null) => {
      if (settled) return;
      settled = true;
      clearTimeout(timer);
      // Clean up any lingering children left in the process group.
      killGroup("SIGKILL");
      resolvePromise({
        stdout,
        stderr,
        exitCode,
        signal,
        timedOut,
        durationMs: Date.now() - start,
        spawnError,
      });
    };

    child.on("close", (code, signal) => finish(code, signal));
    child.on("error", (err) => {
      spawnError = String(err);
      finish(null, null);
    });
  });
}

function categorize(grade: GradeResult | null, timedOut: boolean, spawnError: string | null, exitCode: number | null): string {
  if (timedOut) return "timeout";
  if (spawnError) return "spawn-error";
  if (!grade) return "no-grade";
  if (grade.pass) return "pass";
  if (grade.timedOut) return "check-timeout";
  const text = `${grade.stdout}\n${grade.stderr}`;
  if (/syntax error|unexpected end of file|unexpected token/i.test(text)) return "parse-error";
  if (/error:/i.test(text)) return "eval-error";
  if (exitCode !== 0) return "agent-exit-nonzero";
  return "check-failed";
}

function writeResult(runDir: string, result: RunResult): void {
  writeFileSync(join(runDir, "result.json"), JSON.stringify(result, null, 2));
}

async function main(): Promise<void> {
  const args = parseArgs(process.argv.slice(2));
  const allTasks = loadTasks(args.tasksDir);
  const taskById = new Map(allTasks.map((t) => [t.id, t]));
  const tasks = args.tasks.map((id) => {
    const task = taskById.get(id);
    if (!task) throw new Error(`Unknown task: ${id}`);
    return task;
  });
  const models = args.models.map(findModel);
  const proxy = startOllamaProxy();
  try {
    await runAll(args, models, tasks, proxy.url);
  } finally {
    proxy.close();
  }
  console.log("TIER2 DONE");
}

async function runAll(args: Args, models: ReturnType<typeof findModel>[], tasks: ReturnType<typeof loadTasks>, proxyUrl: string): Promise<void> {
  const runs = models.flatMap((model) => tasks.map((task) => ({ model, task })));
  for (let runIndex = 0; runIndex < runs.length; runIndex++) {
    const { model, task } = runs[runIndex];
    {
      const runDir = join(args.out, model.slug, task.id);
      mkdirSync(runDir, { recursive: true });
      if (existsSync(join(runDir, "result.json")) && !args.force) {
        console.log(`[tier2][${model.slug}] ${task.id} already complete, skipping`);
        continue;
      }

      // Fresh run directory contents (keep env and workspace inside the run dir).
      for (const sub of ["workspace", "env"]) rmSync(join(runDir, sub), { recursive: true, force: true });
      const workspace = join(runDir, "workspace");
      const envDir = join(runDir, "env");
      mkdirSync(workspace, { recursive: true });
      const fixtures = join(task.dir, "fixtures");
      if (existsSync(fixtures)) cpSync(fixtures, workspace, { recursive: true });

      // Initialize a git repo so the agent sees a normal repository root.
      await new Promise<void>((resolvePromise) => {
        const git = spawn("git", ["init", "-q"], { cwd: workspace, stdio: "ignore" });
        git.on("close", () => resolvePromise());
        git.on("error", () => resolvePromise());
      });
      writeFileSync(join(workspace, ".gitignore"), ".bench-scratch\n");

      const home = join(envDir, "home");
      const configHome = join(envDir, "config");
      const dataHome = join(envDir, "data");
      const cacheHome = join(envDir, "cache");
      const stateHome = join(envDir, "state");
      const runtimeDir = join(envDir, "runtime");
      for (const d of [home, configHome, dataHome, cacheHome, stateHome, runtimeDir]) {
        mkdirSync(d, { recursive: true });
      }
      const runtimeMode = 0o700;
      try {
        const fs = await import("node:fs");
        fs.chmodSync(runtimeDir, runtimeMode);
      } catch {}
      writeOpencodeConfig(envDir, `${proxyUrl}/v1`);

      const prompt = buildPrompt(task.id, task.target, task.prompt);
      writeFileSync(join(runDir, "prompt.txt"), prompt);

      const env: NodeJS.ProcessEnv = {
        PATH: process.env.PATH ?? "/run/current-system/sw/bin:/usr/bin:/bin",
        HOME: home,
        XDG_CONFIG_HOME: configHome,
        XDG_DATA_HOME: dataHome,
        XDG_CACHE_HOME: cacheHome,
        XDG_STATE_HOME: stateHome,
        XDG_RUNTIME_DIR: runtimeDir,
        TERM: "dumb",
        NO_COLOR: "1",
        CI: "1",
      };

      console.log(`[tier2][${model.slug}] ${task.id} starting`);
      const outcome = await runOpencode(workspace, env, model.alias, prompt);

      writeFileSync(join(runDir, "transcript.json"), outcome.stdout);
      writeFileSync(join(runDir, "stderr.log"), outcome.stderr);
      writeFileSync(
        join(runDir, "agent-stats.json"),
        JSON.stringify(
          {
            exitCode: outcome.exitCode,
            signal: outcome.signal,
            timedOut: outcome.timedOut,
            durationMs: outcome.durationMs,
            spawnError: outcome.spawnError,
          },
          null,
          2,
        ),
      );

      let grade: GradeResult | null = null;
      if (!outcome.timedOut && !outcome.spawnError) {
        grade = await gradeWorkspace(task, workspace);
        writeFileSync(join(runDir, "grade.out"), grade.stdout);
        writeFileSync(join(runDir, "grade.err"), grade.stderr);
      }

      const result: RunResult = {
        slug: model.slug,
        task: task.id,
        sample: 1,
        pass: grade?.pass ?? false,
        timeout: outcome.timedOut,
        skipped: false,
        failureCategory: categorize(grade, outcome.timedOut, outcome.spawnError, outcome.exitCode),
        durationMs: outcome.durationMs,
        stats: null,
        grade,
      };
      writeResult(runDir, result);
      console.log(
        `[tier2][${model.slug}] ${task.id} ${result.pass ? "PASS" : "FAIL"} ${result.failureCategory} wall=${(outcome.durationMs / 1000).toFixed(1)}s exit=${outcome.exitCode}`,
      );
      const hasRemaining = runs
        .slice(runIndex + 1)
        .some((r) => args.force || !existsSync(join(args.out, r.model.slug, r.task.id, "result.json")));
      if (hasRemaining) {
        console.log(`[tier2][${model.slug}] ${task.id} cooling down ${COOLDOWN_MS / 1000}s before next task`);
        await new Promise((resolvePromise) => setTimeout(resolvePromise, COOLDOWN_MS));
      }
    }
  }
}

await main();
