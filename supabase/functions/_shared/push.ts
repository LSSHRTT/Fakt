// Transport réel APNs (connexion HTTP/2 négociée par fetch/Deno) et FCM HTTP v1.
// Aucun SDK fournisseur n'est requis dans les Edge Functions.

export interface PushMessage {
  alertId: string;
  title: string;
  body: string;
  deepLink: string;
  type: string;
  payload?: Record<string, unknown>;
  expiresAt?: string | null;
}

export interface PushResult {
  ok: boolean;
  status: number;
  messageId: string | null;
  errorCode: string | null;
  errorDetail: string | null;
  invalidToken: boolean;
}

type ServiceAccount = {
  project_id: string;
  client_email: string;
  private_key: string;
  token_uri?: string;
};

const REQUEST_TIMEOUT_MS = 10_000;

const DEFAULT_TTL_SECONDS: Record<string, number> = {
  price_increase: 6 * 60 * 60,
  savings_opportunity: 3 * 24 * 60 * 60,
  contract_deadline: 2 * 24 * 60 * 60,
  bill_expected: 2 * 24 * 60 * 60,
  monthly_digest: 3 * 24 * 60 * 60,
  letter_followup: 3 * 24 * 60 * 60,
  quota_reset: 24 * 60 * 60,
};

function pushTtlSeconds(message: PushMessage, now = Date.now()): number {
  const fallback = DEFAULT_TTL_SECONDS[message.type] ?? 24 * 60 * 60;
  if (!message.expiresAt) return fallback;
  const expiresAt = new Date(message.expiresAt).getTime();
  if (!Number.isFinite(expiresAt)) return fallback;
  return Math.max(0, Math.min(fallback, Math.floor((expiresAt - now) / 1000)));
}

function base64Url(bytes: Uint8Array): string {
  let binary = "";
  for (const byte of bytes) binary += String.fromCharCode(byte);
  return btoa(binary).replace(/=/g, "").replace(/\+/g, "-").replace(/\//g, "_");
}

function textBase64Url(value: string): string {
  return base64Url(new TextEncoder().encode(value));
}

function pemBytes(value: string): Uint8Array {
  const base64 = value
    .replace(/\\n/g, "\n")
    .replace(/-----BEGIN [^-]+-----/g, "")
    .replace(/-----END [^-]+-----/g, "")
    .replace(/\s/g, "");
  return Uint8Array.from(atob(base64), (character) => character.charCodeAt(0));
}

async function signedJwt(
  header: Record<string, unknown>,
  claims: Record<string, unknown>,
  privateKey: string,
  algorithm: "ES256" | "RS256",
): Promise<string> {
  const unsigned = `${textBase64Url(JSON.stringify(header))}.${textBase64Url(JSON.stringify(claims))}`;
  const key = await crypto.subtle.importKey(
    "pkcs8",
    pemBytes(privateKey),
    algorithm === "ES256"
      ? { name: "ECDSA", namedCurve: "P-256" }
      : { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const signature = await crypto.subtle.sign(
    algorithm === "ES256"
      ? { name: "ECDSA", hash: "SHA-256" }
      : "RSASSA-PKCS1-v1_5",
    key,
    new TextEncoder().encode(unsigned),
  );
  return `${unsigned}.${base64Url(new Uint8Array(signature))}`;
}

let apnsTokenCache: { token: string; expiresAt: number } | null = null;

async function apnsAuthorization(keyId: string, teamId: string, privateKey: string) {
  const now = Math.floor(Date.now() / 1000);
  if (apnsTokenCache && apnsTokenCache.expiresAt > now + 60) return apnsTokenCache.token;
  const token = await signedJwt(
    { alg: "ES256", kid: keyId },
    { iss: teamId, iat: now },
    privateKey,
    "ES256",
  );
  // APNs accepte un provider token pendant une heure au maximum.
  apnsTokenCache = { token, expiresAt: now + 3_000 };
  return token;
}

export function isInvalidApnsToken(status: number, reason: string | null): boolean {
  return status === 410 || [
    "BadDeviceToken",
    "DeviceTokenNotForTopic",
    "Unregistered",
  ].includes(reason ?? "");
}

export async function sendApns(token: string, message: PushMessage): Promise<PushResult> {
  const keyId = Deno.env.get("APNS_KEY_ID");
  const teamId = Deno.env.get("APNS_TEAM_ID");
  const privateKey = Deno.env.get("APNS_PRIVATE_KEY");
  const bundleId = Deno.env.get("APNS_BUNDLE_ID");
  if (!keyId || !teamId || !privateKey || !bundleId) {
    return {
      ok: false,
      status: 0,
      messageId: null,
      errorCode: "apns_not_configured",
      errorDetail: null,
      invalidToken: false,
    };
  }

  try {
    const now = Date.now();
    const ttlSeconds = pushTtlSeconds(message, now);
    const expiration = String(Math.floor(now / 1000) + ttlSeconds);
    const host = Deno.env.get("APNS_ENVIRONMENT") === "sandbox"
      ? "api.sandbox.push.apple.com"
      : "api.push.apple.com";
    const response = await fetch(
      `https://${host}/3/device/${encodeURIComponent(token)}`,
      {
        method: "POST",
        signal: AbortSignal.timeout(REQUEST_TIMEOUT_MS),
        headers: {
          authorization: `bearer ${await apnsAuthorization(keyId, teamId, privateKey)}`,
          "apns-topic": bundleId,
          "apns-push-type": "alert",
          "apns-priority": "10",
          "apns-collapse-id": message.alertId,
          "apns-expiration": expiration,
          "content-type": "application/json",
        },
        body: JSON.stringify({
          aps: { alert: { title: message.title, body: message.body }, sound: "default" },
          alert_id: message.alertId,
          alert_type: message.type,
          deep_link: message.deepLink,
        }),
      },
    );
    const body = await response.json().catch(() => ({})) as { reason?: string };
    return {
      ok: response.ok,
      status: response.status,
      messageId: response.headers.get("apns-id"),
      errorCode: response.ok ? null : body.reason ?? "apns_error",
      errorDetail: response.ok ? null : JSON.stringify(body).slice(0, 1000),
      invalidToken: isInvalidApnsToken(response.status, body.reason ?? null),
    };
  } catch (error) {
    return {
      ok: false,
      status: 0,
      messageId: null,
      errorCode: "apns_network_error",
      errorDetail: String(error),
      invalidToken: false,
    };
  }
}

let fcmTokenCache: { token: string; expiresAt: number; email: string } | null = null;

function firebaseServiceAccount(): ServiceAccount | null {
  try {
    const account = JSON.parse(
      Deno.env.get("FIREBASE_SERVICE_ACCOUNT_JSON") ?? "",
    ) as ServiceAccount;
    return account.project_id && account.client_email && account.private_key ? account : null;
  } catch {
    return null;
  }
}

async function firebaseAccessToken(account: ServiceAccount): Promise<string> {
  const now = Math.floor(Date.now() / 1000);
  if (
    fcmTokenCache && fcmTokenCache.email === account.client_email &&
    fcmTokenCache.expiresAt > now + 60
  ) return fcmTokenCache.token;

  const tokenUri = account.token_uri ?? "https://oauth2.googleapis.com/token";
  const assertion = await signedJwt(
    { alg: "RS256", typ: "JWT" },
    {
      iss: account.client_email,
      scope: "https://www.googleapis.com/auth/firebase.messaging",
      aud: tokenUri,
      iat: now,
      exp: now + 3_600,
    },
    account.private_key,
    "RS256",
  );
  const response = await fetch(tokenUri, {
    method: "POST",
    signal: AbortSignal.timeout(REQUEST_TIMEOUT_MS),
    headers: { "content-type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
      assertion,
    }),
  });
  const body = await response.json() as {
    access_token?: string;
    expires_in?: number;
    error_description?: string;
  };
  if (!response.ok || !body.access_token) {
    throw new Error(body.error_description ?? `OAuth FCM ${response.status}`);
  }
  fcmTokenCache = {
    token: body.access_token,
    expiresAt: now + (body.expires_in ?? 3_600),
    email: account.client_email,
  };
  return body.access_token;
}

export function isInvalidFcmToken(_status: number, body: unknown): boolean {
  const error = (body as {
    error?: { details?: Array<{ errorCode?: string }> };
  })?.error;
  return error?.details?.some((detail) => detail.errorCode === "UNREGISTERED") === true;
}

export async function sendFcm(token: string, message: PushMessage): Promise<PushResult> {
  const account = firebaseServiceAccount();
  if (!account) {
    return {
      ok: false,
      status: 0,
      messageId: null,
      errorCode: "fcm_not_configured",
      errorDetail: null,
      invalidToken: false,
    };
  }

  try {
    const now = Date.now();
    const ttlSeconds = pushTtlSeconds(message, now);
    const expiration = String(Math.floor(now / 1000) + ttlSeconds);
    const webTopic = message.alertId.replace(/[^A-Za-z0-9_-]/g, "").slice(0, 32);
    const response = await fetch(
      `https://fcm.googleapis.com/v1/projects/${encodeURIComponent(account.project_id)}/messages:send`,
      {
        method: "POST",
        signal: AbortSignal.timeout(REQUEST_TIMEOUT_MS),
        headers: {
          authorization: `Bearer ${await firebaseAccessToken(account)}`,
          "content-type": "application/json",
        },
        body: JSON.stringify({
          message: {
            token,
            notification: { title: message.title, body: message.body },
            // Les données financières restent côté serveur ; la push ne porte
            // que les identifiants nécessaires au deep-link.
            data: {
              alert_id: message.alertId,
              alert_type: message.type,
              deep_link: message.deepLink,
            },
            android: {
              priority: "HIGH",
              collapse_key: message.alertId,
              ttl: `${ttlSeconds}s`,
            },
            webpush: {
              headers: { TTL: String(ttlSeconds), Topic: webTopic },
            },
            apns: {
              headers: {
                "apns-collapse-id": message.alertId,
                "apns-expiration": expiration,
              },
              payload: { aps: { sound: "default" } },
            },
          },
        }),
      },
    );
    const body = await response.json().catch(() => ({})) as {
      name?: string;
      error?: { status?: string; message?: string };
    };
    return {
      ok: response.ok,
      status: response.status,
      messageId: response.ok ? body.name ?? null : null,
      errorCode: response.ok ? null : body.error?.status ?? "fcm_error",
      errorDetail: response.ok
        ? null
        : (body.error?.message ?? JSON.stringify(body)).slice(0, 1000),
      invalidToken: isInvalidFcmToken(response.status, body),
    };
  } catch (error) {
    return {
      ok: false,
      status: 0,
      messageId: null,
      errorCode: "fcm_network_error",
      errorDetail: String(error),
      invalidToken: false,
    };
  }
}
