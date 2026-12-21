import { describe, expect, it } from "bun:test";
import {
  bootstrapIndices,
  bootstrapMeanCI,
  detectTie,
  median,
  pairedDiffCI,
} from "./analysis";

describe("bootstrapIndices", () => {
  it("is deterministic for a fixed seed", () => {
    expect(bootstrapIndices(16, 100, 123)).toEqual(bootstrapIndices(16, 100, 123));
  });

  it("differs for a different seed", () => {
    expect(bootstrapIndices(16, 100, 123)).not.toEqual(bootstrapIndices(16, 100, 124));
  });

  it("returns resamples of task indices in range", () => {
    const samples = bootstrapIndices(5, 10, 7);
    expect(samples.length).toBe(10);
    for (const s of samples) {
      expect(s.length).toBe(5);
      for (const i of s) {
        expect(i).toBeGreaterThanOrEqual(0);
        expect(i).toBeLessThan(5);
      }
    }
  });
});

describe("bootstrapMeanCI", () => {
  it("is stable and brackets the point estimate", () => {
    const rates = [1, 1, 0.67, 1, 0, 0.33, 1, 0.67, 1, 0, 0.33, 1, 0.67, 1, 0, 1];
    const a = bootstrapMeanCI(rates, bootstrapIndices(rates.length, 1000, 42));
    const b = bootstrapMeanCI(rates, bootstrapIndices(rates.length, 1000, 42));
    expect(a).toEqual(b);
    const mean = rates.reduce((x, y) => x + y, 0) / rates.length;
    expect(a.low).toBeLessThanOrEqual(mean);
    expect(a.high).toBeGreaterThanOrEqual(mean);
  });

  it("collapses to the constant value when all rates are equal", () => {
    const ci = bootstrapMeanCI([1, 1, 1, 1], bootstrapIndices(4, 500, 9));
    expect(ci).toEqual({ low: 1, high: 1 });
  });
});

describe("pairedDiffCI and detectTie", () => {
  it("reports a tie when the difference interval includes zero", () => {
    const a = [1, 0.5, 0.5, 1, 0.5, 0.5, 1, 0.5];
    const b = [1, 0.5, 0.5, 1, 0.5, 0.5, 1, 0.5];
    const idx = bootstrapIndices(a.length, 1000, 5);
    const ci = pairedDiffCI(a, b, idx);
    expect(ci.low).toBe(0);
    expect(ci.high).toBe(0);
    expect(detectTie(ci)).toBe(true);
  });

  it("does not report a tie when one model dominates on every task", () => {
    const a = [1, 1, 1, 1, 1, 1];
    const b = [0, 0, 0, 0, 0, 0];
    const idx = bootstrapIndices(a.length, 1000, 5);
    const ci = pairedDiffCI(a, b, idx);
    expect(ci.low).toBeGreaterThan(0);
    expect(detectTie(ci)).toBe(false);
  });
});

describe("median", () => {
  it("computes the median for odd and even counts", () => {
    expect(median([5, 1, 3])).toBe(3);
    expect(median([4, 1, 3, 2])).toBe(2.5);
  });

  it("returns null for no values", () => {
    expect(median([])).toBeNull();
  });
});
