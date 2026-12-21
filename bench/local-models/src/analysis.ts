export interface Interval {
  low: number;
  high: number;
}

function mulberry32(seed: number): () => number {
  let a = seed >>> 0;
  return () => {
    a = (a + 0x6d2b79f5) >>> 0;
    let t = a;
    t = Math.imul(t ^ (t >>> 15), t | 1);
    t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

export function bootstrapIndices(taskCount: number, resamples: number, seed: number): number[][] {
  const rand = mulberry32(seed);
  const out: number[][] = [];
  for (let r = 0; r < resamples; r++) {
    const sample: number[] = [];
    for (let i = 0; i < taskCount; i++) {
      sample.push(Math.floor(rand() * taskCount));
    }
    out.push(sample);
  }
  return out;
}

function quantile(sorted: number[], p: number): number {
  if (sorted.length === 0) return NaN;
  if (sorted.length === 1) return sorted[0];
  const pos = (sorted.length - 1) * p;
  const lower = Math.floor(pos);
  const upper = Math.ceil(pos);
  const weight = pos - lower;
  return sorted[lower] * (1 - weight) + sorted[upper] * weight;
}

function bootstrapStatistic(
  values: number[],
  samples: number[][],
  statistic: (sample: number[], values: number[]) => number,
): Interval {
  const stats: number[] = [];
  for (const sample of samples) {
    stats.push(statistic(sample, values));
  }
  stats.sort((a, b) => a - b);
  return {
    low: quantile(stats, 0.025),
    high: quantile(stats, 0.975),
  };
}

export function bootstrapMeanCI(rates: number[], samples: number[][]): Interval {
  return bootstrapStatistic(rates, samples, (sample, values) => {
    let sum = 0;
    for (const idx of sample) sum += values[idx];
    return sum / sample.length;
  });
}

export function pairedDiffCI(a: number[], b: number[], samples: number[][]): Interval {
  const diffs = a.map((value, i) => value - b[i]);
  return bootstrapMeanCI(diffs, samples);
}

export function detectTie(ci: Interval): boolean {
  return ci.low <= 0 && ci.high >= 0;
}

export function median(values: number[]): number | null {
  if (values.length === 0) return null;
  const sorted = [...values].sort((a, b) => a - b);
  const mid = Math.floor(sorted.length / 2);
  if (sorted.length % 2 === 1) return sorted[mid];
  return (sorted[mid - 1] + sorted[mid]) / 2;
}

export function mean(values: number[]): number | null {
  if (values.length === 0) return null;
  return values.reduce((a, b) => a + b, 0) / values.length;
}
