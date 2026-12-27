// Revoking a Sign in with Apple token (#656, App Store Guideline 5.1.1(v)):
// the app's fresh authorization code is exchanged for tokens
// (/auth/token), and the refresh token revoked (/auth/revoke). Both calls
// are signed with a client secret: an ES256 JWT made from the Sign in with
// Apple key (Apple Developer → Keys), its Key ID and the Team ID.

export interface AppleConfig {
  teamId: string;
  keyId: string;
  // The .p8 file's contents (PEM, PKCS #8).
  privateKey: string;
  // The app's bundle id: native Sign in with Apple's client id.
  clientId: string;
}

export type FetchFn = (
  input: string,
  init?: RequestInit,
) => Promise<Response>;

const AUDIENCE = "https://appleid.apple.com";
const TOKEN_URL = "https://appleid.apple.com/auth/token";
const REVOKE_URL = "https://appleid.apple.com/auth/revoke";

function base64url(bytes: Uint8Array): string {
  let s = "";
  for (const b of bytes) s += String.fromCharCode(b);
  return btoa(s).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
}

function pemToDer(pem: string): ArrayBuffer {
  const b64 = pem.replace(/-----[^-]+-----/g, "").replace(/\s+/g, "");
  return Uint8Array.from(atob(b64), (c) => c.charCodeAt(0)).buffer;
}

// The client secret: valid for 5 minutes, which covers both calls.
export async function appleClientSecret(
  config: AppleConfig,
  now: Date = new Date(),
): Promise<string> {
  const iat = Math.floor(now.getTime() / 1000);
  const enc = new TextEncoder();
  const header = base64url(
    enc.encode(JSON.stringify({ alg: "ES256", kid: config.keyId })),
  );
  const payload = base64url(enc.encode(JSON.stringify({
    iss: config.teamId,
    iat,
    exp: iat + 300,
    aud: AUDIENCE,
    sub: config.clientId,
  })));
  const key = await crypto.subtle.importKey(
    "pkcs8",
    pemToDer(config.privateKey),
    { name: "ECDSA", namedCurve: "P-256" },
    false,
    ["sign"],
  );
  // WebCrypto's ECDSA signature is r ‖ s, the form JWS wants.
  const signature = new Uint8Array(
    await crypto.subtle.sign(
      { name: "ECDSA", hash: "SHA-256" },
      key,
      enc.encode(`${header}.${payload}`),
    ),
  );
  return `${header}.${payload}.${base64url(signature)}`;
}

// Exchanges [code] and revokes what it gives (the refresh token, else the
// access token). Throws with Apple's error when either call fails.
export async function revokeAppleAuthorizationCode(
  code: string,
  config: AppleConfig,
  fetchFn: FetchFn = fetch,
  now: Date = new Date(),
): Promise<void> {
  const secret = await appleClientSecret(config, now);
  const form = (fields: Record<string, string>) => ({
    method: "POST",
    headers: { "content-type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams(fields).toString(),
  });
  const tokenRes = await fetchFn(
    TOKEN_URL,
    form({
      client_id: config.clientId,
      client_secret: secret,
      code,
      grant_type: "authorization_code",
    }),
  );
  const tokens = await tokenRes.json().catch(() => ({}));
  if (!tokenRes.ok) {
    throw new Error(`apple token: ${tokenRes.status} ${tokens?.error ?? ""}`);
  }
  const refresh = typeof tokens.refresh_token === "string"
    ? tokens.refresh_token
    : null;
  const access = typeof tokens.access_token === "string"
    ? tokens.access_token
    : null;
  const token = refresh ?? access;
  if (!token) throw new Error("apple token: no token returned");
  const revokeRes = await fetchFn(
    REVOKE_URL,
    form({
      client_id: config.clientId,
      client_secret: secret,
      token,
      token_type_hint: refresh ? "refresh_token" : "access_token",
    }),
  );
  if (!revokeRes.ok) {
    const error = await revokeRes.json().catch(() => ({}));
    throw new Error(`apple revoke: ${revokeRes.status} ${error?.error ?? ""}`);
  }
}

// The config from the function's secrets; null while any is missing.
export function appleConfigFrom(
  env: (name: string) => string | undefined,
): AppleConfig | null {
  const teamId = env("APPLE_TEAM_ID");
  const keyId = env("APPLE_SIGN_IN_KEY_ID");
  const privateKey = env("APPLE_SIGN_IN_PRIVATE_KEY");
  const clientId = env("APPLE_BUNDLE_ID") || "com.leo.storyni";
  if (!teamId || !keyId || !privateKey) return null;
  return {
    teamId,
    keyId,
    // A secret pasted on one line keeps its line breaks as "\n".
    privateKey: privateKey.replace(/\\n/g, "\n"),
    clientId,
  };
}
