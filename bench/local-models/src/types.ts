export interface TaskMeta {
  id: string;
  category: string;
  difficulty: string;
  target: string;
  checkTimeout?: number;
}

export interface Task extends TaskMeta {
  dir: string;
  prompt: string;
  checkTimeoutMs: number;
}

export interface GradeResult {
  pass: boolean;
  exitCode: number | null;
  timedOut: boolean;
  stdout: string;
  stderr: string;
  durationMs: number;
}

export interface RunStats {
  wallMs: number;
  totalMs: number;
  loadMs: number;
  promptEvalCount: number | null;
  evalCount: number | null;
  evalMs: number;
  ttftMs: number | null;
  contentChars: number;
  thinkingChars: number;
  doneReason: string | null;
  error: string | null;
}

export interface RunResult {
  slug: string;
  task: string;
  sample: number;
  pass: boolean;
  timeout: boolean;
  skipped: boolean;
  failureCategory: string;
  durationMs: number;
  stats: RunStats | null;
  grade: GradeResult | null;
}
