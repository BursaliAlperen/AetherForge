// AetherForge Durable Object used only for shared request rate limiting.
// No VFX templates, skill presets, or model inference live in this file.
export class VFXJobs {
  constructor(state, env) {
    this.state = state;
    this.env = env;
  }

  async fetch(request) {
    const url = new URL(request.url);
    if (request.method !== "POST" || url.pathname !== "/rate") {
      return new Response(JSON.stringify({ error: "Not found" }), {
        status: 404,
        headers: { "content-type": "application/json; charset=utf-8" },
      });
    }

    const now = Date.now();
    const windowMs = 60_000;
    const maxRequests = 8;
    const current = await this.state.storage.get("rate");

    if (!current || now - current.start >= windowMs) {
      await this.state.storage.put("rate", { start: now, count: 1 });
      return Response.json({ allowed: true });
    }

    if (current.count >= maxRequests) {
      return Response.json({ allowed: false }, { status: 429 });
    }

    await this.state.storage.put("rate", {
      start: current.start,
      count: current.count + 1,
    });
    return Response.json({ allowed: true });
  }
}
