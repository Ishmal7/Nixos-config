import { existsSync, mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { join, resolve } from "node:path";
import { MODELS, OLLAMA_URL, findModel, type ModelSpec } from "../models";
import { extractCandidate } from "./extract";
import { gradeCandidate } from "./grade";
import { TimeoutTracker, shuffleTasks } from "./helpers";
import { loadTasks } from "./tasks";
import type { GradeResult, RunResult, RunStats, Task } from "./types";

const BENCH_ROOT = resolve(import.meta.dir, "..");
const DEFAULT_OUT = "/tmp/opencode/model-bench-v2/runs/tier1";
const SCRATCH_ROOT = "/tmp/opencode/model-bench-v2/scratch";
const REQUEST_TIMEOUT_MS = 10 * 60 * 1000;

interface Args {
  models: string[];
  samples: number;
  out: string;
  tasksDir: string;
  only: string | null;
  force: boolean;
  maxRuns: number | null;
  seed: number;
}

function parseArgs(argv: string[]): Args {
  const args: Args = {
    models: MODELS.map((m) => m.slug),
    samples: 3,
    out: DEFAULT_OUT,
    tasksDir: join(BENCH_ROOT, "tasks"),
    only: null,
    force: false,
    maxRuns: null,
    seed: 20261220,
  };
  for (let i = 0; i < argv.length; i++) {
    const a = argv[i];
    if (a === "--models") args.models = argv[++i].split(",").filter(Boolean);
    else if (a === "--samples") args.samples = Number(argv[++i]);
    else if (a === "--out") args.out = argv[++i];
    else if (a === "--tasks") args.tasksDir = argv[++i];
    else if (a === "--only") args.only = argv[++i];
    else if (a === "--force") args.force = true;
    else if (a === "--max-runs") args.maxRuns = Number(argv[++i]);
    else if (a === "--seed") args.seed = Number(argv[++i]);
    else throw new Error(`Unknown argument: ${a}`);
  }
  return args;
}

function taskSeed(baseSeed: number, taskId: string, sample: number): number {
  let h = 2166136261 ^ baseSeed;
  for (const c of `${taskId}:${sample}`) {
    h ^= c.charCodeAt(0);
    h = Math.imul(h, 16777619);
  }
  return (h >>> 0) % 2147483647;
}

async function warmup(model: ModelSpec, dir: string): Promise<void> {
  const body = {
    model: model.model,
    messages: [{ role: "user", content: "Reply with OK." }],
    stream: false,
    keep_alive: "2h",
    options: { temperature: 0, num_predict: 8 },
  };
  const controller = new AbortController();
  const timer = setTimeout(() => controller.abort(), 5 * 60 * 1000);
  const start = Date.now();
  try {
    const res = await fetch(`${OLLAMA_URL}/api/chat`, {
      method: "POST",
      headers: { "content-type": "application/json" },
      body: JSON.stringify(body),
      signal: controller.signal,
    });
    const text = await res.text();
    let parsed: any = null;
    try {
      parsed = JSON.parse(text);
    } catch {}
    writeFileSync(
      join(dir, "warmup.json"),
      JSON.stringify(
        {
          ok: res.ok,
          wallMs: Date.now() - start,
          loadMs: parsed?.load_duration ? parsed.load_duration / 1e6 : null,
          totalMs: parsed?.total_duration ? parsed.total_duration / 1e6 : null,
          error: res.ok ? null : text.slice(0, 2000),
        },
        null,
        2,
      ),
    );
  } catch (err) {
    writeFileSync(
      join(dir, "warmup.json"),
      JSON.stringify({ ok: false, wallMs: Date.now() - start, error: String(err) }, null, 2),
    );
  } finally {
    clearTimeout(timer);
  }
}

async function unload(model: ModelSpec): Promise<void> {
  try {
    await fetch(`${OLLAMA_URL}/api/generate`, {
      method: "POST",
      headers: { "content-type": "application/json" },
      body: JSON.stringify({ model: model.model, keep_alive: 0 }),
      signal: AbortSignal.timeout(30_000),
    });
  } catch {
    // Best effort; the server will expire the model on its own.
  }
}

interface ChatOutcome {
  content: string;
  thinking: string;
  stats: RunStats;
  timeout: boolean;
  error: string | null;
}

async function chat(model: ModelSpec, task: Task, sample: number, baseSeed: number, runDir: string): Promise<ChatOutcome> {
  const request = {
    model: model.model,
    messages: [{ role: "user", content: task.prompt }],
    stream: true,
    keep_alive: "2h",
    options: {
      temperature: 0.7,
      top_p: 0.95,
      seed: taskSeed(baseSeed, task.id, sample),
      num_ctx: 8192,
      num_predict: 2048,
    },
  };
  writeFileSync(join(runDir, "request.json"), JSON.stringify(request, null, 2));

  const controller = new AbortController();
  let timeout = false;
  const timer = setTimeout(() => {
    timeout = true;
    controller.abort();
  }, REQUEST_TIMEOUT_MS);

  const start = Date.now();
  let ttftMs: number | null = null;
  let content = "";
  let thinking = "";
  let finalChunk: any = null;
  let error: string | null = null;
  let rawLines: string[] = [];

  try {
    const res = await fetch(`${OLLAMA_URL}/api/chat`, {
      method: "POST",
      headers: { "content-type": "application/json" },
      body: JSON.stringify(request),
      signal: controller.signal,
    });
    if (!res.ok || !res.body) {
      error = `HTTP ${res.status}: ${(await res.text()).slice(0, 2000)}`;
    } else {
      const reader = res.body.getReader();
      const decoder = new TextDecoder();
      let buffer = "";
      while (true) {
        const { done, value } = await reader.read();
        if (done) break;
        buffer += decoder.decode(value, { stream: true });
        let idx: number;
        while ((idx = buffer.indexOf("\n")) >= 0) {
          const line = buffer.slice(0, idx).trim();
          buffer = buffer.slice(idx + 1);
          if (!line) continue;
          rawLines.push(line);
          let chunk: any;
          try {
            chunk = JSON.parse(line);
          } catch {
            continue;
          }
          if (chunk.error) error = String(chunk.error);
          if (chunk.message) {
            if (typeof chunk.message.content === "string" && chunk.message.content.length > 0) {
              if (ttftMs === null) ttftMs = Date.now() - start;
              content += chunk.message.content;
            }
            if (typeof chunk.message.thinking === "string" && chunk.message.thinking.length > 0) {
              if (ttftMs === null) ttftMs = Date.now() - start;
              thinking += chunk.message.thinking;
            }
          }
          if (chunk.done) finalChunk = chunk;
        }
      }
      if (buffer.trim()) rawLines.push(buffer.trim());
    }
  } catch (err) {
    if (!timeout) error = String(err);
  } finally {
    clearTimeout(timer);
  }

  writeFileSync(join(runDir, "stream.ndjson"), rawLines.join("\n") + (rawLines.length ? "\n" : ""));
  const wallMs = Date.now() - start;
  const stats: RunStats = {
    wallMs,
    totalMs: finalChunk?.total_duration ? finalChunk.total_duration / 1e6 : 0,
    loadMs: finalChunk?.load_duration ? finalChunk.load_duration / 1e6 : 0,
    promptEvalCount: finalChunk?.prompt_eval_count ?? null,
    evalCount: finalChunk?.eval_count ?? null,
    evalMs: finalChunk?.eval_duration ? finalChunk.eval_duration / 1e6 : 0,
    ttftMs,
    contentChars: content.length,
    thinkingChars: thinking.length,
    doneReason: finalChunk?.done_reason ?? null,
    error: timeout ? "timeout" : error,
  };

  return { content, thinking, stats, timeout, error };
}

function categorize(grade: GradeResult | null, timeout: boolean, skipped: boolean, error: string | null): string {
  if (skipped) return "timeout-skipped";
  if (timeout) return "timeout";
  if (error) return "request-error";
  if (!grade) return "no-grade";
  if (grade.pass) return "pass";
  if (grade.timedOut) return "check-timeout";
  const text = `${grade.stdout}\n${grade.stderr}`;
  if (/syntax error|unexpected end of file|unexpected token/i.test(text)) return "parse-error";
  if (/error:/i.test(text)) return "eval-error";
  return "check-failed";
}

function writeResult(runDir: string, result: RunResult): void {
  writeFileSync(join(runDir, "result.json"), JSON.stringify(result, null, 2));
}

async function main(): Promise<void> {
  const args = parseArgs(process.argv.slice(2));
  const tasks = loadTasks(args.tasksDir).filter((t) => !args.only || t.id === args.only);
  if (tasks.length === 0) throw new Error(`No tasks found in ${args.tasksDir}`);
  const models = args.models.map(findModel);

  let runsThisInvocation = 0;
  outer: for (let modelIndex = 0; modelIndex < models.length; modelIndex++) {
    const model = models[modelIndex];
    const modelDir = join(args.out, model.slug);
    mkdirSync(modelDir, { recursive: true });
    const order = shuffleTasks(
      tasks.map((t) => t.id),
      args.seed + modelIndex,
    );
    writeFileSync(join(modelDir, "order.txt"), order.join("\n") + "\n");
    const taskById = new Map(tasks.map((t) => [t.id, t]));

    const pairs: { task: Task; sample: number; runDir: string; done: boolean }[] = [];
    for (const id of order) {
      const task = taskById.get(id)!;
      for (let sample = 1; sample <= args.samples; sample++) {
        const runDir = join(modelDir, id, String(sample));
        mkdirSync(runDir, { recursive: true });
        const done = existsSync(join(runDir, "result.json"));
        pairs.push({ task, sample, runDir, done });
      }
    }

    const hasPending = pairs.some((p) => !p.done || args.force);
    if (!hasPending) {
      console.log(`[${model.slug}] all runs complete, skipping`);
      continue;
    }

    const tracker = new TimeoutTracker();
    // Replay completed runs to rebuild the timeout streak across resumes.
    for (const p of pairs) {
      if (p.done && !args.force) {
        try {
          const prev = JSON.parse(readFileSync(join(p.runDir, "result.json"), "utf8")) as RunResult;
          tracker.record(prev.timeout);
        } catch {}
      }
    }

    await warmup(model, modelDir);
    console.log(`[${model.slug}] warmup done`);

    for (const p of pairs) {
      if (p.done && !args.force) continue;
      if (args.maxRuns !== null && runsThisInvocation >= args.maxRuns) break outer;

      const { task, sample, runDir } = p;
      if (tracker.isAborted()) {
        const result: RunResult = {
          slug: model.slug,
          task: task.id,
          sample,
          pass: false,
          timeout: true,
          skipped: true,
          failureCategory: "timeout-skipped",
          durationMs: 0,
          stats: null,
          grade: null,
        };
        writeResult(runDir, result);
        console.log(`[${model.slug}] ${task.id} s${sample} SKIP (timeout-aborted)`);
        runsThisInvocation++;
        continue;
      }

      const outcome = await chat(model, task, sample, args.seed, runDir);
      writeFileSync(join(runDir, "content.txt"), outcome.content);
      writeFileSync(join(runDir, "thinking.txt"), outcome.thinking);

      let grade: GradeResult | null = null;
      if (!outcome.timeout && !outcome.error) {
        const candidate = extractCandidate(outcome.content);
        writeFileSync(join(runDir, "candidate.txt"), candidate);
        grade = await gradeCandidate(task, candidate, SCRATCH_ROOT);
        writeFileSync(join(runDir, "grade.out"), grade.stdout);
        writeFileSync(join(runDir, "grade.err"), grade.stderr);
      }

      const result: RunResult = {
        slug: model.slug,
        task: task.id,
        sample,
        pass: grade?.pass ?? false,
        timeout: outcome.timeout,
        skipped: false,
        failureCategory: categorize(grade, outcome.timeout, false, outcome.error),
        durationMs: outcome.stats.wallMs,
        stats: outcome.stats,
        grade,
      };
      writeFileSync(join(runDir, "stats.json"), JSON.stringify(outcome.stats, null, 2));
      writeResult(runDir, result);
      tracker.record(outcome.timeout);
      runsThisInvocation++;
      const tokS =
        outcome.stats.evalCount && outcome.stats.evalMs > 0
          ? (outcome.stats.evalCount / (outcome.stats.evalMs / 1000)).toFixed(1)
          : "?";
      console.log(
        `[${model.slug}] ${task.id} s${sample} ${result.pass ? "PASS" : "FAIL"} ${result.failureCategory} wall=${(outcome.stats.wallMs / 1000).toFixed(1)}s tok=${outcome.stats.evalCount ?? "?"} tok/s=${tokS}`,
      );
    }

    await unload(model);
    console.log(`[${model.slug}] block done, model unloaded`);
  }
  console.log("TIER1 DONE");
}

await main();
