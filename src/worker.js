const BUCKET_ORIGIN = "https://bucket.2lp.in";
const ALIAS_PREFIXES = ["/patilera", "/prateleira", "/repo"];

/**
 * Resolve o destino de roteamento para `pratilera.2lp.in` e `banca.2lp.in`.
 * Retorna `{ kind: "redirect", location, status }`, `{ kind: "proxy", upstream, fallbackAssetPath }`
 * ou `{ kind: "asset" }`.
 */
export function resolveRoute(urlString) {
  const url = new URL(urlString);
  const path = url.pathname;

  if (url.hostname === "pratilera.2lp.in") {
    const normalized = path.startsWith("/pratilera/")
      ? path.slice("/pratilera".length)
      : path === "/pratilera"
        ? "/"
        : path;
    const subPath = normalized === "/" || normalized === "" ? "/index-v1.json" : normalized;
    return {
      kind: "proxy",
      upstream: `${BUCKET_ORIGIN}/pratilera${subPath}`,
      fallbackAssetPath: `/pratilera${subPath}`,
    };
  }

  for (const prefix of ALIAS_PREFIXES) {
    if (path === prefix || path === `${prefix}/`) {
      return { kind: "redirect", location: `${url.origin}/pratilera/`, status: 301 };
    }
    if (path.startsWith(`${prefix}/`)) {
      const rest = path.slice(prefix.length);
      return { kind: "redirect", location: `${url.origin}/pratilera${rest}`, status: 301 };
    }
  }

  // Índice F-Droid da raiz → canônico /pratilera (banca#146, contrato:
  // docs/dev/indice-raiz-pratilera-146.md): a raiz não serve cópia do
  // índice — redireciona pro canônico, como os aliases acima.
  if (path === "/index-v1.jar" || path === "/index-v1.json") {
    return { kind: "redirect", location: `${url.origin}/pratilera${path}`, status: 301 };
  }

  if (path.startsWith("/downloads/")) {
    // Redirect seletivo (banca#123, contrato:
    // docs/dev/worker-redirect-seletivo-123.md): só arquivos sob canal
    // vivem no bucket. Manifestos (catalog.json, <app>/index.json,
    // <app>/nightly.json, <app>/stable.json) e a vitrine são assets do
    // site — redirecioná-los quebra os updaters em silêncio.
    const segments = path.split("/").filter(Boolean);
    const isChannelFile =
      segments.length >= 4 &&
      ["stable", "nightly", "stable-latest", "nightly-latest"].includes(segments[2]);
    if (isChannelFile) {
      return { kind: "redirect", location: `${BUCKET_ORIGIN}${path}${url.search}`, status: 302 };
    }
    return { kind: "asset" };
  }

  if (path.startsWith("/pratilera/") && path.length > "/pratilera/".length) {
    return {
      kind: "proxy",
      upstream: `${BUCKET_ORIGIN}${path}`,
      fallbackAssetPath: path,
    };
  }

  return { kind: "asset" };
}


const SECURITY_HEADERS = {
  "Strict-Transport-Security": "max-age=31536000; includeSubDomains",
  "X-Content-Type-Options": "nosniff",
  "X-Frame-Options": "DENY",
  "Referrer-Policy": "strict-origin-when-cross-origin",
};

export function withSecurityHeaders(response) {
  const headers = new Headers(response.headers);
  for (const [k, v] of Object.entries(SECURITY_HEADERS)) {
    if (!headers.has(k)) headers.set(k, v);
  }
  return new Response(response.body, {
    status: response.status,
    statusText: response.statusText,
    headers,
  });
}

export default {
  async fetch(request, env) {
    const route = resolveRoute(request.url);

    if (route.kind === "redirect") {
      return Response.redirect(route.location, route.status);
    }

    if (route.kind === "proxy") {
      const isIndex =
        route.upstream.endsWith("/index-v1.json") || route.upstream.endsWith("/index-v1.jar");
      const upstreamReq = new Request(route.upstream, {
        method: request.method,
        headers: request.headers,
      });
      const upstreamRes = await fetch(
        upstreamReq,
        isIndex ? { cf: { cacheTtl: 0 } } : undefined,
      );
      if (upstreamRes.status !== 404 || !env?.ASSETS) {
        if (!isIndex) {
          return withSecurityHeaders(upstreamRes);
        }
        const headers = new Headers(upstreamRes.headers);
        headers.set("Cache-Control", "no-store, must-revalidate");
        for (const [k, v] of Object.entries(SECURITY_HEADERS)) {
          if (!headers.has(k)) headers.set(k, v);
        }
        return new Response(upstreamRes.body, {
          status: upstreamRes.status,
          statusText: upstreamRes.statusText,
          headers,
        });
      }
      const assetUrl = new URL(request.url);
      assetUrl.pathname = route.fallbackAssetPath;
      return withSecurityHeaders(await env.ASSETS.fetch(new Request(assetUrl.toString(), request)));
    }

    return withSecurityHeaders(await env.ASSETS.fetch(request));
  },
};
