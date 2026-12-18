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
      });
    }

    const now = Date.now();
    const isGlobal = url.pathname === "/global";
    const key = isGlobal ? "globalDaily" : "ipRate";
    const limit = isGlobal ? 60 : 6;
    const windowMs = isGlobal ? 86_400_000 : 60_000;
    const day = Math.floor(now / 86_400_000);

    const allowed = await this.state.storage.transaction(async (txn) => {
      const current = await txn.get(key);
      const expired = isGlobal
        ? (!current || current.day !== day)
        : (!current || now - current.start >= windowMs);

      if (expired) {
        await txn.put(key, isGlobal ? { day, count: 1 } : { start: now, count: 1 });
        return true;
      }
      if (current.count >= limit) return false;
      await txn.put(key, isGlobal
        ? { day, count: current.count + 1 }
        : { start: current.start, count: current.count + 1 });
      return true;
    });

    return Response.json({ allowed, limit, windowSeconds: isGlobal ? 86400 : 60 }, {
      status: allowed ? 200 : 429,
      headers: { "cache-control": "no-store" },
    });
  }
}