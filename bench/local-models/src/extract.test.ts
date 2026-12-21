import { describe, expect, it } from "bun:test";
import { extractCandidate } from "./extract";

describe("extractCandidate", () => {
  it("returns plain nix trimmed", () => {
    expect(extractCandidate("\n\n{ a = 1; }\n\n")).toBe("{ a = 1; }");
  });

  it("unwraps a single fenced block with a language tag", () => {
    expect(extractCandidate("```nix\n{ a = 1; }\n```\n")).toBe("{ a = 1; }");
  });

  it("unwraps a single fenced block with no language tag", () => {
    expect(extractCandidate("```\n{ a = 1; }\n```")).toBe("{ a = 1; }");
  });

  it("leaves prose plus fence verbatim", () => {
    const raw = "Here is the file:\n```nix\n{ a = 1; }\n```";
    expect(extractCandidate(raw)).toBe(raw);
  });

  it("leaves two fenced blocks verbatim", () => {
    const raw = "```nix\na\n```\n```nix\nb\n```";
    expect(extractCandidate(raw)).toBe(raw);
  });

  it("handles CRLF fences", () => {
    expect(extractCandidate("```nix\r\n{ a = 1; }\r\n```\r\n")).toBe("{ a = 1; }");
  });
});
