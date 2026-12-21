import { readdirSync, readFileSync } from "node:fs";
import { join } from "node:path";
import type { Task, TaskMeta } from "./types";

export function loadTasks(tasksDir: string): Task[] {
  return readdirSync(tasksDir, { withFileTypes: true })
    .filter((d) => d.isDirectory())
    .map((d) => {
      const dir = join(tasksDir, d.name);
      const meta = JSON.parse(readFileSync(join(dir, "meta.json"), "utf8")) as TaskMeta;
      const prompt = readFileSync(join(dir, "prompt.md"), "utf8");
      return {
        ...meta,
        id: meta.id ?? d.name,
        dir,
        prompt,
        checkTimeoutMs: (meta.checkTimeout ?? 120) * 1000,
      };
    })
    .sort((a, b) => a.id.localeCompare(b.id));
}
