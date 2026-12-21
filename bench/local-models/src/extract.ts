export function extractCandidate(raw: string): string {
  const t = raw.replace(/\r\n/g, "\n").trim();
  const fenceLines = t.match(/^```/gm) ?? [];
  if (fenceLines.length === 2 && t.startsWith("```") && t.endsWith("```")) {
    const m = t.match(/^```[^\n]*\n([\s\S]*?)\n```$/);
    if (m) return m[1].trim();
  }
  return t;
}
