// AetherForge Durable Object: strict per-IP and global daily quotas for the public AI endpoint.
export class VFXJobs {
  constructor(state, env) {
    this.state = state;
    this.env = env;
  }

  async fetch(request) {
    const url = new URL(request.url);
    if (request.method !== "POST" || (url.pathname !== "/rate" && url.pathname !== "/global")) {
      return new Response(JSON.stringify({ error: "Not found" }), {
        status: 404,
        headers: { "content-type": "application/json; charset=utf-8" },
      

--- TRUNCATED ---
Response was ~6,282 tokens (limit: 6,000). Use more specific queries to reduce response size.