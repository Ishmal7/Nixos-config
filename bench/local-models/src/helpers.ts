function fnv1a(input: string): number {
  let h = 2166136261;
  for (let i = 0; i < input.length; i++) {
    h ^= input.charCodeAt(i);
    h = Math.imul(h, 16777619);
  }
  return h >>> 0;
}

export function shuffleTasks(ids: string[], seed: number): string[] {
  return [...ids].sort((a, b) => {
    const d = fnv1a(`${seed}:${a}`) - fnv1a(`${seed}:${b}`);
    return d !== 0 ? d : a.localeCompare(b);
  });
}

export class TimeoutTracker {
  private consecutive = 0;
  private aborted = false;

  isAborted(): boolean {
    return this.aborted;
  }

  record(timeout: boolean): boolean {
    if (this.aborted) return true;
    if (timeout) {
      this.consecutive++;
      if (this.consecutive >= 3) this.aborted = true;
    } else {
      this.consecutive = 0;
    }
    return this.aborted;
  }
}
