import { describe, expect, it } from "vitest";
import fs from "node:fs";
import path from "node:path";

const read = (name: string) => fs.readFileSync(path.join(process.cwd(), name), "utf8");

describe("Astra pilot safety regression guards", () => {
  it("keeps Astra opt-in, bounded and away from JSON requests", () => {
    const source = read("server/services/ai/orchestration/providers/OpenAIProvider.ts");
    expect(source).toContain('process.env.LINGOLIVE_ASTRA_PILOT === "true"');
    expect(source).toContain('options?.responseFormat !== "json"');
    expect(source).toContain("max_output_tokens: Math.min(maxTokens, 1000)");
    expect(source).toContain("store: false");
    expect(source).not.toContain("dangerouslyAllowBrowser");
  });
  it("does not write student audio to temporary files and uses the recording", () => {
    const source = read("server/routes/pronunciation.routes.ts");
    expect(source).not.toContain("tempFilePath");
    expect(source).not.toContain("writeFileSync");
    expect(source).toContain("await toFile(buffer");
    expect(source).toContain("audio-assisted-ai-estimate");
    expect(source).toContain('contents: [{ inlineData: { mimeType: mimeType || "audio/webm", data: cleanBase64 } }, userPrompt]');
  });
  it("fails explicitly rather than simulating a tutor answer", () => {
    const source = read("server/openaiOrchestrator.ts");
    expect(source).toContain('throw new Error("AI_TUTOR_UNAVAILABLE")');
    expect(source).not.toContain("[Modo de Demonstração");
  });
});
