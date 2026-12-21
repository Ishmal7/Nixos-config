import { existsSync, readdirSync, readFileSync, writeFileSync, mkdirSync } from "node:fs";
import { dirname, join, resolve } from "node:path";
import { MODELS } from "../models";
import {
  bootstrapIndices,
  bootstrapMeanCI,
  detectTie,
  mean,
  median,
  pairedDiffCI,
  type Interval,
} from "./analysis";
import { loadTasks } from "./tasks";
import type { GradeResult, RunResult } from "./types";

const BENCH_ROOT = resolve(import.meta.dir, "..");
const DEFAULT_RUNS = "/tmp/opencode/model-bench-v2/runs";
const DEFAULT_REPORT = resolve(BENCH_ROOT, "../../docs/benchmarks/2026-12-20-local-coding-models.md");

interface Args {
  runs: string;
  report: string;
  tier1: string;
  tier2: string;
  resamples: number;
  seed: number;
  tasksDir: string;
}

function parseArgs(argv: string[]): Args {
  const runs = DEFAULT_RUNS;
  const args: Args = {
    runs,
    report: DEFAULT_REPORT,
    tier1: join(runs, "tier1"),
    tier2: join(runs, "tier2"),
    resamples: 10000,
    seed: 20261220,
    tasksDir: join(BENCH_ROOT, "tasks"),
  };
  for (let i = 0; i < argv.length; i++) {
    const a = argv[i];
    if (a === "--runs") {
      args.runs = argv[++i];
      args.tier1 = join(args.runs, "tier1");
      args.tier2 = join(args.runs, "tier2");
    } else if (a === "--tier1") args.tier1 = argv[++i];
    else if (a === "--tier2") args.tier2 = argv[++i];
    else if (a === "--report") args.report = argv[++i];
    else if (a === "--resamples") args.resamples = Number(argv[++i]);
    else if (a === "--seed") args.seed = Number(argv[++i]);
    else if (a === "--tasks") args.tasksDir = argv[++i];
    else throw new Error(`Unknown argument: ${a}`);
  }
  return args;
}

function walkResultFiles(dir: string): string[] {
  if (!existsSync(dir)) return [];
  const out: string[] = [];
  const walk = (current: string) => {
    for (const entry of readdirSync(current, { withFileTypes: true })) {
      const full = join(current, entry.name);
      if (entry.isDirectory()) walk(full);
      else if (entry.isFile() && entry.name === "result.json") out.push(full);
    }
  };
  walk(dir);
  return out.sort();
}

function loadResults(dir: string): RunResult[] {
  const results: RunResult[] = [];
  for (const file of walkResultFiles(dir)) {
    try {
      results.push(JSON.parse(readFileSync(file, "utf8")) as RunResult);
    } catch {}
  }
  return results;
}

interface ModelSummary {
  slug: string;
  taskRates: number[];
  taskRateByTask: Map<string, number>;
  mean: number;
  ci: Interval;
  passes: number;
  runs: number;
  failureCounts: Record<string, number>;
  medianPassWallExclLoadMs: number | null;
  medianWallMs: number | null;
  medianLoadMs: number | null;
  medianTtftMs: number | null;
  medianTokensPerSec: number | null;
  medianOutputTokens: number | null;
  medianThinkingChars: number | null;
}

interface Tier2Summary {
  slug: string;
  passes: number;
  runs: number;
  results: RunResult[];
  rateByTask: Map<string, boolean>;
}

function fmtPct(value: number): string {
  return `${(value * 100).toFixed(1)}%`;
}

function fmtPp(value: number): string {
  const sign = value > 0 ? "+" : "";
  return `${sign}${(value * 100).toFixed(1)} pp`;
}

function fmtSec(ms: number | null): string {
  return ms === null ? "—" : `${(ms / 1000).toFixed(1)}s`;
}

function fmtNum(value: number | null, digits = 1): string {
  return value === null ? "—" : value.toFixed(digits);
}

function pctCell(passes: number, total: number): string {
  if (total === 0) return "—";
  return `${passes}/${total}`;
}

async function main(): Promise<void> {
  const args = parseArgs(process.argv.slice(2));
  const tier1Results = loadResults(args.tier1);
  const tier2Results = loadResults(args.tier2);

  if (tier1Results.length === 0) {
    throw new Error(`No Tier 1 results found under ${args.tier1}`);
  }

  const suiteTasks = loadTasks(args.tasksDir);
  const taskIds = new Set<string>(suiteTasks.map((t) => t.id));
  for (const r of tier1Results) taskIds.add(r.task);
  for (const r of tier2Results) taskIds.add(r.task);
  const taskList = [...taskIds].sort();
  const taskMeta = new Map(suiteTasks.map((t) => [t.id, t]));

  const modelSlugs = new Set<string>(MODELS.map((m) => m.slug));
  for (const r of tier1Results) modelSlugs.add(r.slug);
  const orderedSlugs = [
    ...MODELS.map((m) => m.slug).filter((s) => modelSlugs.has(s)),
    ...[...modelSlugs].filter((s) => !MODELS.some((m) => m.slug === s)).sort(),
  ].filter((slug) => tier1Results.some((r) => r.slug === slug));

  const indices = bootstrapIndices(taskList.length, args.resamples, args.seed);

  const summaries: ModelSummary[] = [];
  for (const slug of orderedSlugs) {
    const runs = tier1Results.filter((r) => r.slug === slug);
    const taskRates: number[] = [];
    const taskRateByTask = new Map<string, number>();
    for (const taskId of taskList) {
      const taskRuns = runs.filter((r) => r.task === taskId);
      const rate = taskRuns.length > 0 ? taskRuns.filter((r) => r.pass).length / taskRuns.length : 0;
      taskRates.push(rate);
      taskRateByTask.set(taskId, rate);
    }
    const ci = bootstrapMeanCI(taskRates, indices);
    const passing = runs.filter((r) => r.pass && r.stats);
    const wallExclLoad = passing.map((r) => Math.max(0, (r.stats?.wallMs ?? 0) - (r.stats?.loadMs ?? 0)));
    const wallAll = runs.filter((r) => r.stats).map((r) => r.stats!.wallMs);
    const loads = runs.filter((r) => r.stats).map((r) => r.stats!.loadMs);
    const ttf = runs.filter((r) => r.stats?.ttftMs !== null && r.stats?.ttftMs !== undefined).map((r) => r.stats!.ttftMs!);
    const tokS = runs
      .filter((r) => r.stats && r.stats.evalCount && r.stats.evalCount > 0 && r.stats.evalMs > 0)
      .map((r) => r.stats!.evalCount! / (r.stats!.evalMs / 1000));
    const outTokens = runs.filter((r) => r.stats?.evalCount != null).map((r) => r.stats!.evalCount!);
    const thinkChars = runs.filter((r) => r.stats).map((r) => r.stats!.thinkingChars);
    const failureCounts: Record<string, number> = {};
    for (const r of runs) {
      failureCounts[r.failureCategory] = (failureCounts[r.failureCategory] ?? 0) + 1;
    }
    summaries.push({
      slug,
      taskRates,
      taskRateByTask,
      mean: mean(taskRates) ?? 0,
      ci,
      passes: runs.filter((r) => r.pass).length,
      runs: runs.length,
      failureCounts,
      medianPassWallExclLoadMs: median(wallExclLoad),
      medianWallMs: median(wallAll),
      medianLoadMs: median(loads),
      medianTtftMs: median(ttf),
      medianTokensPerSec: median(tokS),
      medianOutputTokens: median(outTokens),
      medianThinkingChars: median(thinkChars),
    });
  }

  const tier2Summaries: Tier2Summary[] = [];
  const tier2Slugs = [...new Set(tier2Results.map((r) => r.slug))];
  for (const slug of orderedSlugs.filter((s) => tier2Slugs.includes(s))) {
    const runs = tier2Results.filter((r) => r.slug === slug);
    const rateByTask = new Map<string, boolean>();
    for (const r of runs) rateByTask.set(r.task, r.pass);
    tier2Summaries.push({
      slug,
      passes: runs.filter((r) => r.pass).length,
      runs: runs.length,
      results: runs,
      rateByTask,
    });
  }
  const tier2BySlug = new Map(tier2Summaries.map((s) => [s.slug, s]));

  // Pairwise comparisons.
  interface PairComparison {
    a: string;
    b: string;
    diff: number;
    ci: Interval;
    tied: boolean;
  }
  const pairs: PairComparison[] = [];
  const pairMap = new Map<string, PairComparison>();
  for (let i = 0; i < summaries.length; i++) {
    for (let j = i + 1; j < summaries.length; j++) {
      const a = summaries[i];
      const b = summaries[j];
      const diff = a.mean - b.mean;
      const ci = pairedDiffCI(a.taskRates, b.taskRates, indices);
      const comp = { a: a.slug, b: b.slug, diff, ci, tied: detectTie(ci) };
      pairs.push(comp);
      pairMap.set(`${a.slug}|${b.slug}`, comp);
      pairMap.set(`${b.slug}|${a.slug}`, { ...comp, a: b.slug, b: a.slug, diff: -diff, ci: { low: -ci.high, high: -ci.low } });
    }
  }

  // Group models tied on Tier 1 (compared with each group's leader), then apply
  // Tier 2 tie-break, then speed tie-break.
  const byTier1 = [...summaries].sort((a, b) => b.mean - a.mean || a.slug.localeCompare(b.slug));
  interface Group {
    leader: ModelSummary;
    members: ModelSummary[];
  }
  const groups: Group[] = [];
  for (const model of byTier1) {
    let placed = false;
    for (const group of groups) {
      const comp = pairMap.get(`${group.leader.slug}|${model.slug}`);
      if (comp && comp.tied) {
        group.members.push(model);
        placed = true;
        break;
      }
    }
    if (!placed) groups.push({ leader: model, members: [model] });
  }

  const speedValue = (s: ModelSummary): number =>
    s.medianPassWallExclLoadMs === null ? Number.POSITIVE_INFINITY : s.medianPassWallExclLoadMs;
  const tier2Value = (s: ModelSummary): number => {
    const t = tier2BySlug.get(s.slug);
    return t && t.runs > 0 ? t.passes / t.runs : -1;
  };
  for (const group of groups) {
    group.members.sort((a, b) => {
      const t2 = tier2Value(b) - tier2Value(a);
      if (Math.abs(t2) > 1e-9) return t2;
      const sp = speedValue(a) - speedValue(b);
      if (sp !== 0) return sp;
      return a.slug.localeCompare(b.slug);
    });
  }
  const recommendedOrder = groups.flatMap((g) => g.members);
  const groupLetter = new Map<string, string>();
  groups.forEach((g, idx) => {
    const letter = String.fromCharCode(65 + idx);
    for (const m of g.members) groupLetter.set(m.slug, letter);
  });
  const summaryBySlug = new Map(summaries.map((s) => [s.slug, s]));

  const lines: string[] = [];
  lines.push("# Local coding-model benchmark for OpenCode subagents");
  lines.push("");
  lines.push("- **Date:** 2026-12-20");
  lines.push("- **Ollama server:** `http://192.168.0.156:11434` (Ollama 0.40.25)");
  lines.push("- **Raw artifacts:** `/tmp/opencode/model-bench-v2/runs/` (Tier 1 under `tier1/`, Tier 2 under `tier2/`)");
  lines.push("- **Harness and tasks:** `bench/local-models/`");
  lines.push("");
  lines.push("## Protocol summary");
  lines.push("");
  lines.push(
    "- **Tier 1 (ranking instrument):** 16 hidden-test tasks × 3 samples × 5 models = 240 one-shot `/api/chat` runs. Single user message from `prompt.md`, no system prompt. temperature 0.7, top_p 0.95, fixed seed per (task, sample), `num_ctx` 8192, `num_predict` 2048, thinking at model default. 10-minute wall cap counts as failure.",
  );
  lines.push(
    "- **Extraction:** trim; unwrap a response that is exactly one fenced code block; otherwise use verbatim.",
  );
  lines.push(
    "- **Primary metric:** mean over tasks of per-task pass rate. 95% CI by cluster bootstrap over tasks (resample tasks with all samples, 10,000 resamples, fixed seed). Two models are tied when the 95% CI of their paired per-task difference includes 0.",
  );
  lines.push(
    "- **Speed tiebreaker:** median wall time per passing Tier 1 run excluding model load time; a model with no passing runs cannot win a tie.",
  );
  lines.push(
    "- **Tier 2 (confirmatory):** top Tier 1 models run through `opencode-cli run --standalone --auto` in isolated scratch workspaces and temporary `HOME`/`XDG_*` directories, one run per selected task, 10-minute cap, graded on the final tree with the same hidden checks. Tier 2 cannot promote a model over a clear Tier 1 winner; it breaks Tier 1 ties (then speed).",
  );
  lines.push("- **Pilot:** `qwen3.5-9b` one-sample pilot under `runs/pilot/` was unscored; task set was frozen before the scored runs.");
  lines.push("");
  lines.push("## Ranking (Tier 1)");
  lines.push("");
  lines.push("Models in the same tie group (letter) are not statistically distinguishable on Tier 1.");
  lines.push("");
  lines.push("| Tie group | Model | Mean pass rate (95% CI) | Passes / runs | Tier 2 | Median wall / passing run (excl. load) | Median tok/s |");
  lines.push("|---|---|---|---|---|---|---|");
  const rankRows = [...summaries].sort((a, b) => b.mean - a.mean || a.slug.localeCompare(b.slug));
  for (const s of rankRows) {
    const t2 = tier2BySlug.get(s.slug);
    const t2Cell = t2 ? `${t2.passes}/${t2.runs}` : "—";
    lines.push(
      `| ${groupLetter.get(s.slug)} | \`${s.slug}\` | ${fmtPct(s.mean)} (${fmtPct(s.ci.low)}–${fmtPct(s.ci.high)}) | ${s.passes}/${s.runs} | ${t2Cell} | ${fmtSec(s.medianPassWallExclLoadMs)} | ${fmtNum(s.medianTokensPerSec)} |`,
    );
  }
  lines.push("");
  lines.push("### Recommended order");
  lines.push("");
  lines.push(
    "Within each Tier 1 tie group: Tier 2 pass rate first, then speed tiebreaker. Models in different groups are ordered by Tier 1 point estimate.",
  );
  lines.push("");
  recommendedOrder.forEach((s, idx) => {
    const g = groupLetter.get(s.slug);
    lines.push(`${idx + 1}. \`${s.slug}\` — Tier 1 ${fmtPct(s.mean)}, tie group ${g}${tier2BySlug.has(s.slug) ? `, Tier 2 ${tier2BySlug.get(s.slug)!.passes}/${tier2BySlug.get(s.slug)!.runs}` : ""}`);
  });
  lines.push("");
  lines.push(
    "**Resolution limit:** with 16 tasks, differences smaller than roughly 15–20 percentage points may not be distinguishable; such pairs are reported as ties rather than ordered.",
  );
  lines.push("");
  lines.push("## Pairwise Tier 1 comparisons");
  lines.push("");
  lines.push("| Model A | Model B | Mean difference (A − B) | 95% CI of paired difference | Result |");
  lines.push("|---|---|---|---|---|");
  for (const p of pairs) {
    lines.push(
      `| \`${p.a}\` | \`${p.b}\` | ${fmtPp(p.diff)} | ${fmtPp(p.ci.low)} to ${fmtPp(p.ci.high)} | ${p.tied ? "tied" : "distinct"} |`,
    );
  }
  lines.push("");
  lines.push("## Per-task pass rates (Tier 1)");
  lines.push("");
  lines.push(`| Task | Category | Difficulty | ${rankRows.map((s) => `\`${s.slug}\``).join(" | ")} |`);
  lines.push(`|---|---|---|${rankRows.map(() => "---").join("|")}|`);
  for (const taskId of taskList) {
    const meta = taskMeta.get(taskId);
    const cells = rankRows.map((s) => {
      const runs = tier1Results.filter((r) => r.slug === s.slug && r.task === taskId);
      const passes = runs.filter((r) => r.pass).length;
      return pctCell(passes, runs.length);
    });
    lines.push(`| \`${taskId}\` | ${meta?.category ?? "?"} | ${meta?.difficulty ?? "?"} | ${cells.join(" | ")} |`);
  }
  lines.push("");
  lines.push("## Failure taxonomy (Tier 1)");
  lines.push("");
  const allCategories = new Set<string>();
  for (const s of summaries) for (const c of Object.keys(s.failureCounts)) allCategories.add(c);
  const categories = [...allCategories].sort();
  lines.push(`| Model | ${categories.join(" | ")} |`);
  lines.push(`|---|${categories.map(() => "---").join("|")}|`);
  for (const s of rankRows) {
    lines.push(`| \`${s.slug}\` | ${categories.map((c) => String(s.failureCounts[c] ?? 0)).join(" | ")} |`);
  }
  lines.push("");
  lines.push("## Timing (Tier 1)");
  lines.push("");
  lines.push(
    "| Model | Runs | Passes | Median wall (all) | Median load | Median wall / passing run (excl. load) | Median TTFT | Median tok/s | Median output tokens | Median thinking chars |",
  );
  lines.push("|---|---|---|---|---|---|---|---|---|---|");
  for (const s of rankRows) {
    lines.push(
      `| \`${s.slug}\` | ${s.runs} | ${s.passes} | ${fmtSec(s.medianWallMs)} | ${fmtSec(s.medianLoadMs)} | ${fmtSec(s.medianPassWallExclLoadMs)} | ${fmtSec(s.medianTtftMs)} | ${fmtNum(s.medianTokensPerSec)} | ${fmtNum(s.medianOutputTokens, 0)} | ${fmtNum(s.medianThinkingChars, 0)} |`,
    );
  }
  lines.push("");
  lines.push("## Tier 2 results (OpenCode-native, confirmatory)");
  lines.push("");
  if (tier2Summaries.length === 0) {
    lines.push("No Tier 2 results were available when this report was generated.");
  } else {
    lines.push(
      "Each run used a fresh scratch copy of the task fixtures, `git init`, isolated temporary `HOME`/`XDG_*`, a minimal `opencode.json` with the five model aliases and no plugins or MCP servers, and `opencode-cli run --standalone --auto --model ollama/<alias> --format json`. A localhost proxy translated OpenAI chat-completions requests to Ollama's native `/api/chat` with an explicit `num_ctx` (capped at 32768), because Ollama's OpenAI-compatible endpoint ignores context-length overrides and defaults to 4096 tokens; the Ollama server itself was not modified.",
    );
    lines.push("");
    lines.push("| Model | Tier 2 pass rate | Detail |");
    lines.push("|---|---|---|");
    for (const s of tier2Summaries) {
      const details = s.results
        .map((r) => `${r.task}: ${r.pass ? "PASS" : `FAIL (${r.failureCategory}, ${(r.durationMs / 1000).toFixed(1)}s)`}`)
        .join("; ");
      lines.push(`| \`${s.slug}\` | ${s.passes}/${s.runs} | ${details} |`);
    }
  }
  lines.push("");
  lines.push("## Limitations");
  lines.push("");
  lines.push("- Only 16 tasks, mostly NixOS modules/fixes plus wiring, script, package, refactor, and debug tasks; this is not a general coding leaderboard.");
  lines.push("- Models are tested at their deployed quantizations on one server; other hardware, quantization, or server defaults may change rankings and throughput.");
  lines.push("- Tier 1 is one-shot with no tools or self-verification; it measures single-response correctness under the hidden checks, not multi-turn collaboration.");
  lines.push("- Tier 2 is confirmatory with at most 4 tasks × 1 run per model; a single failure there is noisy and is flagged rather than over-interpreted.");
  lines.push("- Timeouts at 10 minutes and the three-consecutive-timeout rule are recorded as failures; slow models may lose passes purely to the cap.");
  lines.push("- Speed is a tiebreaker only, measured as median wall time per passing run excluding model load; it ignores load time and server contention.");
  lines.push("- The bootstrap over 16 task clusters is discrete; intervals are approximate and depend on the task sample.");
  lines.push("");
  lines.push("## Reproduce");
  lines.push("");
  lines.push("```bash");
  lines.push("cd bench/local-models");
  lines.push("nix shell nixpkgs#bun -c bun test src");
  lines.push("nix shell nixpkgs#bun -c bun run src/validate.ts");
  lines.push("# pilot (unscored)");
  lines.push("nix shell nixpkgs#bun -c bun run src/tier1.ts --models qwen3.5-9b --samples 1 --out /tmp/opencode/model-bench-v2/runs/pilot");
  lines.push("# scored Tier 1");
  lines.push("nix shell nixpkgs#bun -c bun run src/tier1.ts --samples 3 --out /tmp/opencode/model-bench-v2/runs/tier1");
  lines.push("# Tier 2 on selected models/tasks");
  lines.push("nix shell nixpkgs#bun -c bun run src/tier2.ts --models <slugs> --tasks <tasks> --out /tmp/opencode/model-bench-v2/runs/tier2");
  lines.push("# report");
  lines.push("nix shell nixpkgs#bun -c bun run src/analyze.ts --runs /tmp/opencode/model-bench-v2/runs --report docs/benchmarks/2026-12-20-local-coding-models.md");
  lines.push("```");
  lines.push("");

  mkdirSync(dirname(args.report), { recursive: true });
  writeFileSync(args.report, lines.join("\n"));
  console.log(`Wrote ${args.report}`);
  console.log(`Models analyzed: ${summaries.length}; Tier 1 results: ${tier1Results.length}; Tier 2 results: ${tier2Results.length}`);
}

await main();
