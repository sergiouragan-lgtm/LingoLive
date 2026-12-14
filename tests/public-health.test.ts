import express from "express";
import { once } from "node:events";
import { expect, it, vi } from "vitest";
import healthRouter from "../server/routes/health.routes";

vi.mock("../server/config/firebaseAdmin", () => ({ dbAdmin: null }));
vi.mock("../server/config/gemini", () => ({ ai: null }));

it("identifies the running Cloud Run revision without requiring external services", async () => {
  const app = express();
  app.use("/api/service-health", healthRouter);
  const server = app.listen(0, "127.0.0.1");
  try {
    vi.stubEnv("K_REVISION", "lingolive-server-00042");
    await once(server, "listening");
    const address = server.address();
    if (!address || typeof address === "string") throw new Error("Missing HTTP port");
    const response = await fetch(`http://127.0.0.1:${address.port}/api/service-health/public`);
    expect(response.status).toBe(200);
    expect(response.headers.get("cache-control")).toBe("no-store");
    expect(await response.json()).toMatchObject({
      status: "healthy",
      revision: "lingolive-server-00042",
      services: { firestore: { status: "unchecked" }, gemini: { status: "unchecked" } },
    });
  } finally {
    server.close();
    vi.unstubAllEnvs();
  }
});
