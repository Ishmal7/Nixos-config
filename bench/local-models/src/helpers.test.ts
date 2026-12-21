import { describe, expect, it } from "bun:test";
import { TimeoutTracker, shuffleTasks } from "./helpers";

describe("shuffleTasks", () => {
  const ids = ["a", "b", "c", "d", "e", "f"];

  it("is deterministic for a seed", () => {
    expect(shuffleTasks(ids, 42)).toEqual(shuffleTasks(ids, 42));
  });

  it("changes order for different seeds", () => {
    expect(shuffleTasks(ids, 42)).not.toEqual(shuffleTasks(ids, 43));
  });

  it("keeps every task exactly once", () => {
    expect([...shuffleTasks(ids, 7)].sort()).toEqual([...ids].sort());
  });
});

describe("TimeoutTracker", () => {
  it("aborts on the third consecutive timeout", () => {
    const t = new TimeoutTracker();
    expect(t.record(true)).toBe(false);
    expect(t.record(true)).toBe(false);
    expect(t.record(true)).toBe(true);
  });

  it("resets the streak on a non-timeout", () => {
    const t = new TimeoutTracker();
    t.record(true);
    t.record(true);
    expect(t.record(false)).toBe(false);
    expect(t.record(true)).toBe(false);
    expect(t.record(true)).toBe(false);
    expect(t.record(true)).toBe(true);
  });

  it("stays aborted once triggered", () => {
    const t = new TimeoutTracker();
    t.record(true);
    t.record(true);
    t.record(true);
    expect(t.record(false)).toBe(true);
  });

  it("reports aborted without mutating the streak", () => {
    const t = new TimeoutTracker();
    t.record(true);
    t.record(true);
    expect(t.isAborted()).toBe(false);
    t.record(true);
    expect(t.isAborted()).toBe(true);
  });
});
