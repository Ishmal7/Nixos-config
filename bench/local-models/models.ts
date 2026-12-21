export interface ModelSpec {
  slug: string;
  model: string;
  alias: string;
  context: number;
}

export const OLLAMA_URL = "http://192.168.0.156:11434";

export const MODELS: ModelSpec[] = [
  {
    slug: "muse-glimmer-30b",
    model: "hf.co/unsloth/Muse-Glimmer-1.5-30B-GGUF:Muse-Glimmer-1.5-30B-UD-Q3_K_XL.gguf",
    alias: "muse-glimmer-30b",
    context: 8192,
  },
  {
    slug: "qwen3.8-27b",
    model: "qwen3.8:27b",
    alias: "qwen3.8-27b",
    context: 32768,
  },
  {
    slug: "gemma-4-26b",
    model: "hf.co/unsloth/gemma-4-26B-A4B-it-GGUF:UD-Q4_K_M",
    alias: "gemma-4-26b",
    context: 65536,
  },
  {
    slug: "qwen3.5-9b",
    model: "qwen3.5:9b",
    alias: "qwen3.5-9b",
    context: 131072,
  },
  {
    slug: "ministral-3-14b",
    model: "ministral-3:14b-LC",
    alias: "ministral-3-14b",
    context: 8192,
  },
];

export function findModel(slug: string): ModelSpec {
  const found = MODELS.find((m) => m.slug === slug);
  if (!found) throw new Error(`Unknown model slug "${slug}". Known: ${MODELS.map((m) => m.slug).join(", ")}`);
  return found;
}
