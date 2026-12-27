import {
  assert,
  assertEquals,
} from "https://deno.land/std@0.224.0/assert/mod.ts";
import {
  appleClientSecret,
  type AppleConfig,
  appleConfigFrom,
  revokeAppleAuthorizationCode,
} from "./apple.ts";

async function testKey() {
  const pair = await crypto.subtle.generateKey(
    { name: "ECDSA", namedCurve: "P-256" },
    true,
    ["sign", "verify"],
  );
  const der = new Uint8Array(
    await crypto.subtle.exportKey("pkcs8", pair.privateKey),
  );
  let s = "";
  for (const b of der) s += String.fromCharCode(b);
  const pem = `-----BEGIN PRIVATE KEY-----\n${
    btoa(s).match(/.{1,64}/g)!.join("\n")
  }\n-----END PRIVATE KEY-----`;
  return { pem, publicKey: pair.publicKey };
}

function b64urlDecode(s: string): Uint8Array {
  const b64 = s.replace(/-/g, "+").replace(/_/g, "/") +
    "=".repeat((4 - s.length % 4) % 4);
  return Uint8Array.from(atob(b64), (c) => c.charCodeAt(0));
}

const NOW = new Date("2026-12-28T10:00:00Z");

Deno.test("the client secret is an ES256 JWT Apple can verify", async () => {
  const { pem, publicKey } = await testKey();
  const config: AppleConfig = {
    teamId: "TEAM123456",
    keyId: "KEY1234567",
    privateKey: pem,
    clientId: "com.leo.storyni",
  };
  const jwt = await appleClientSecret(config, NOW);
  const [h, p, sig] = jwt.split(".");
  const dec = new TextDecoder();
  assertEquals(JSON.parse(dec.decode(b64urlDecode(h))), {
    alg: "ES256",
    kid: "KEY1234567",
  });
  const iat = NOW.getTime() / 1000;
  assertEquals(JSON.parse(dec.decode(b64urlDecode(p))), {
    iss: "TEAM123456",
    iat,
    exp: iat + 300,
    aud: "https://appleid.apple.com",
    sub: "com.leo.storyni",
  });
  const ok = await crypto.subtle.verify(
    { name: "ECDSA", hash: "SHA-256" },
    publicKey,
    b64urlDecode(sig).slice().buffer,
    new TextEncoder().encode(`${h}.${p}`),
  );
  assert(ok);
});

Deno.test("revoke: exchanges the code, then revokes the refresh token", async () => {
  const { pem } = await testKey();
  const calls: { url: string; body: URLSearchParams }[] = [];
  const fetchFn = (url: string, init?: RequestInit) => {
    calls.push({ url, body: new URLSearchParams(init!.body as string) });
    return Promise.resolve(
      url.endsWith("/token")
        ? Response.json({ access_token: "a", refresh_token: "r" })
        : new Response(null, { status: 200 }),
    );
  };
  await revokeAppleAuthorizationCode(
    "code-1",
    { teamId: "T", keyId: "K", privateKey: pem, clientId: "com.leo.storyni" },
    fetchFn,
    NOW,
  );
  assertEquals(calls.map((c) => c.url), [
    "https://appleid.apple.com/auth/token",
    "https://appleid.apple.com/auth/revoke",
  ]);
  assertEquals(calls[0].body.get("code"), "code-1");
  assertEquals(calls[0].body.get("grant_type"), "authorization_code");
  assertEquals(calls[0].body.get("client_id"), "com.leo.storyni");
  assertEquals(calls[1].body.get("token"), "r");
  assertEquals(calls[1].body.get("token_type_hint"), "refresh_token");
  assert(calls[1].body.get("client_secret")!.split(".").length === 3);
});

Deno.test("revoke: Apple's error is thrown", async () => {
  const { pem } = await testKey();
  const fetchFn = () =>
    Promise.resolve(Response.json({ error: "invalid_grant" }, { status: 400 }));
  let message = "";
  try {
    await revokeAppleAuthorizationCode(
      "old",
      { teamId: "T", keyId: "K", privateKey: pem, clientId: "c" },
      fetchFn,
      NOW,
    );
  } catch (e) {
    message = (e as Error).message;
  }
  assertEquals(message, "apple token: 400 invalid_grant");
});

Deno.test("config: null until the three secrets are set; the bundle id defaults", () => {
  const env = (vars: Record<string, string>) => (n: string) => vars[n];
  assertEquals(appleConfigFrom(env({})), null);
  assertEquals(
    appleConfigFrom(env({ APPLE_TEAM_ID: "T", APPLE_SIGN_IN_KEY_ID: "K" })),
    null,
  );
  const config = appleConfigFrom(env({
    APPLE_TEAM_ID: "T",
    APPLE_SIGN_IN_KEY_ID: "K",
    APPLE_SIGN_IN_PRIVATE_KEY: "-----BEGIN-----\\nabc\\n-----END-----",
  }))!;
  assertEquals(config.clientId, "com.leo.storyni");
  assertEquals(config.privateKey, "-----BEGIN-----\nabc\n-----END-----");
});
