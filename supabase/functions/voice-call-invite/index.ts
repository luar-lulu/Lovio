import { createClient } from "npm:@supabase/supabase-js@2.57.4";
import { SignJWT, importPKCS8 } from "npm:jose@5.9.6";

type InviteBody = {
  callId?: string;
  relationshipId?: string;
  toProfileId?: string;
  fromProfileId?: string;
  fromNickname?: string;
};

type PushTokenRow = {
  platform: string;
  push_token: string;
  device_name: string | null;
};

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

const supabaseUrl = Deno.env.get("SUPABASE_URL") ?? "";
const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";

const fcmProjectId = Deno.env.get("FCM_PROJECT_ID") ?? "";
const fcmClientEmail = Deno.env.get("FCM_CLIENT_EMAIL") ?? "";
const fcmPrivateKeyRaw = Deno.env.get("FCM_PRIVATE_KEY") ?? "";

const apnsKeyId = Deno.env.get("APNS_KEY_ID") ?? "";
const apnsTeamId = Deno.env.get("APNS_TEAM_ID") ?? "";
const apnsBundleIdIos = Deno.env.get("APNS_BUNDLE_ID_IOS") ?? "";
const apnsBundleIdMacos = Deno.env.get("APNS_BUNDLE_ID_MACOS") ?? "";
const apnsPrivateKeyRaw = Deno.env.get("APNS_PRIVATE_KEY") ?? "";
const apnsUseSandbox = (Deno.env.get("APNS_USE_SANDBOX") ?? "true").trim()
  .toLowerCase() === "true";

if (!supabaseUrl || !serviceRoleKey) {
  console.warn("SUPABASE_URL or SUPABASE_SERVICE_ROLE_KEY is missing");
}

const admin = createClient(supabaseUrl, serviceRoleKey);

let fcmAccessTokenCache: { token: string; expiresAtMs: number } | null = null;
let apnsJwtCache: { token: string; expiresAtMs: number } | null = null;

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }
  if (req.method !== "POST") {
    return json(405, { error: "Method not allowed" });
  }

  try {
    const bearer = readBearerToken(req.headers.get("authorization"));
    if (!bearer) {
      return json(401, { error: "Missing Authorization bearer token" });
    }

    const {
      data: { user },
      error: authError,
    } = await admin.auth.getUser(bearer);
    if (authError || !user) {
      return json(401, { error: "Invalid user token", detail: authError?.message });
    }

    const payload = (await req.json()) as InviteBody;
    const callId = payload.callId?.trim();
    const relationshipId = payload.relationshipId?.trim();
    const toProfileId = payload.toProfileId?.trim();
    if (!callId || !relationshipId || !toProfileId) {
      return json(400, {
        error: "callId, relationshipId, toProfileId are required",
      });
    }

    const { data: fromProfile, error: fromProfileError } = await admin
      .from("user_profiles")
      .select("id, nickname")
      .eq("auth_user_id", user.id)
      .maybeSingle();
    if (fromProfileError || !fromProfile) {
      return json(403, { error: "No user profile found for this account" });
    }

    const fromProfileId = fromProfile.id as string;
    const fromNickname = payload.fromNickname?.trim() || (fromProfile.nickname as string);

    // 防伪造：忽略客户端传的 fromProfileId，以登录态为准。
    if (payload.fromProfileId && payload.fromProfileId !== fromProfileId) {
      return json(403, { error: "fromProfileId does not match current user" });
    }

    const { data: members, error: membersError } = await admin
      .from("relationship_members")
      .select("user_profile_id")
      .eq("relationship_id", relationshipId)
      .in("user_profile_id", [fromProfileId, toProfileId]);
    if (membersError) {
      return json(500, { error: "Failed to validate relationship membership" });
    }
    const memberIds = new Set((members ?? []).map((m) => m.user_profile_id as string));
    if (!memberIds.has(fromProfileId) || !memberIds.has(toProfileId)) {
      return json(403, { error: "Both profiles must belong to this relationship" });
    }

    const { data: tokenRows, error: tokenError } = await admin
      .from("push_device_tokens")
      .select("platform, push_token, device_name")
      .eq("user_profile_id", toProfileId);
    if (tokenError) {
      return json(500, {
        error: "Failed to load target push tokens",
        detail: tokenError.message,
      });
    }

    const tokens = (tokenRows ?? []) as PushTokenRow[];
    if (tokens.length === 0) {
      return json(200, {
        ok: true,
        callId,
        sent: 0,
        skipped: 0,
        message: "Target user has no registered push token",
      });
    }

    const pushPayload = {
      type: "voice_call_invite",
      callId,
      relationshipId,
      fromProfileId,
      fromNickname,
      deeplink:
        `sweet://voice-call?autoAnswer=1&callId=${encodeURIComponent(callId)}`,
    };

    const results = await Promise.allSettled(
      tokens.map((row) => sendByPlatform(row, pushPayload)),
    );

    let sent = 0;
    const failures: Array<{ platform: string; tokenSuffix: string; error: string }> = [];
    for (let i = 0; i < results.length; i += 1) {
      const row = tokens[i];
      const result = results[i];
      if (result.status === "fulfilled") {
        sent += 1;
      } else {
        failures.push({
          platform: row.platform,
          tokenSuffix: row.push_token.slice(-6),
          error: String(result.reason),
        });
      }
    }

    return json(200, {
      ok: true,
      callId,
      sent,
      failed: failures.length,
      failures,
    });
  } catch (error) {
    return json(500, {
      error: "Unexpected error while sending voice invite push",
      detail: String(error),
    });
  }
});

async function sendByPlatform(
  row: PushTokenRow,
  payload: {
    type: string;
    callId: string;
    relationshipId: string;
    fromProfileId: string;
    fromNickname: string;
    deeplink: string;
  },
) {
  const platform = row.platform.trim().toLowerCase();
  if (platform === "ios" || platform === "macos") {
    await sendApns({
      token: row.push_token,
      platform,
      callerName: payload.fromNickname,
      data: payload,
    });
    return;
  }
  await sendFcm({
    token: row.push_token,
    callerName: payload.fromNickname,
    data: payload,
  });
}

async function sendFcm(input: {
  token: string;
  callerName: string;
  data: {
    type: string;
    callId: string;
    relationshipId: string;
    fromProfileId: string;
    fromNickname: string;
    deeplink: string;
  };
}) {
  if (!fcmProjectId || !fcmClientEmail || !fcmPrivateKeyRaw) {
    throw new Error("FCM secrets are missing");
  }
  const accessToken = await getFcmAccessToken();
  const body = {
    message: {
      token: input.token,
      notification: {
        title: "语音来电",
        body: `${input.callerName} 正在呼叫你，点我快速接听～`,
      },
      data: {
        type: input.data.type,
        call_id: input.data.callId,
        relationship_id: input.data.relationshipId,
        from_profile_id: input.data.fromProfileId,
        from_nickname: input.data.fromNickname,
        deeplink: input.data.deeplink,
        local_payload: `voice_call_accept:${input.data.callId}`,
      },
      android: {
        priority: "high",
        notification: {
          channel_id: "voice_call_invites",
          sound: "default",
        },
      },
      apns: {
        headers: {
          "apns-priority": "10",
          "apns-push-type": "alert",
        },
        payload: {
          aps: {
            sound: "default",
            category: "VOICE_CALL",
          },
        },
      },
    },
  };

  const res = await fetch(
    `https://fcm.googleapis.com/v1/projects/${encodeURIComponent(fcmProjectId)}/messages:send`,
    {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        Authorization: `Bearer ${accessToken}`,
      },
      body: JSON.stringify(body),
    },
  );
  if (!res.ok) {
    const text = await res.text();
    throw new Error(`FCM send failed: ${res.status} ${text}`);
  }
}

async function sendApns(input: {
  token: string;
  platform: string;
  callerName: string;
  data: {
    type: string;
    callId: string;
    relationshipId: string;
    fromProfileId: string;
    fromNickname: string;
    deeplink: string;
  };
}) {
  if (!apnsKeyId || !apnsTeamId || !apnsPrivateKeyRaw || !apnsBundleIdIos) {
    throw new Error("APNs secrets are missing");
  }
  const topic = input.platform === "macos"
    ? (apnsBundleIdMacos || apnsBundleIdIos)
    : apnsBundleIdIos;
  const jwt = await getApnsJwt();
  const host = apnsUseSandbox
    ? "https://api.sandbox.push.apple.com"
    : "https://api.push.apple.com";

  const body = {
    aps: {
      alert: {
        title: "语音来电",
        body: `${input.callerName} 正在呼叫你，点我快速接听～`,
      },
      sound: "default",
      category: "VOICE_CALL",
    },
    type: input.data.type,
    call_id: input.data.callId,
    relationship_id: input.data.relationshipId,
    from_profile_id: input.data.fromProfileId,
    from_nickname: input.data.fromNickname,
    deeplink: input.data.deeplink,
    local_payload: `voice_call_accept:${input.data.callId}`,
  };

  const res = await fetch(`${host}/3/device/${input.token}`, {
    method: "POST",
    headers: {
      authorization: `bearer ${jwt}`,
      "apns-topic": topic,
      "apns-push-type": "alert",
      "apns-priority": "10",
      "content-type": "application/json",
    },
    body: JSON.stringify(body),
  });

  if (!res.ok) {
    const text = await res.text();
    throw new Error(`APNs send failed: ${res.status} ${text}`);
  }
}

async function getFcmAccessToken() {
  const now = Date.now();
  if (fcmAccessTokenCache && fcmAccessTokenCache.expiresAtMs - 30_000 > now) {
    return fcmAccessTokenCache.token;
  }

  const privateKey = normalizePrivateKey(fcmPrivateKeyRaw);
  const key = await importPKCS8(privateKey, "RS256");
  const iat = Math.floor(now / 1000);
  const exp = iat + 3600;
  const assertion = await new SignJWT({
    scope: "https://www.googleapis.com/auth/firebase.messaging",
  })
    .setProtectedHeader({ alg: "RS256", typ: "JWT" })
    .setIssuer(fcmClientEmail)
    .setAudience("https://oauth2.googleapis.com/token")
    .setIssuedAt(iat)
    .setExpirationTime(exp)
    .sign(key);

  const tokenRes = await fetch("https://oauth2.googleapis.com/token", {
    method: "POST",
    headers: { "content-type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
      assertion,
    }),
  });
  if (!tokenRes.ok) {
    const text = await tokenRes.text();
    throw new Error(`FCM OAuth failed: ${tokenRes.status} ${text}`);
  }
  const tokenJson = await tokenRes.json() as { access_token: string; expires_in: number };
  fcmAccessTokenCache = {
    token: tokenJson.access_token,
    expiresAtMs: now + tokenJson.expires_in * 1000,
  };
  return tokenJson.access_token;
}

async function getApnsJwt() {
  const now = Date.now();
  if (apnsJwtCache && apnsJwtCache.expiresAtMs - 30_000 > now) {
    return apnsJwtCache.token;
  }

  const privateKey = normalizePrivateKey(apnsPrivateKeyRaw);
  const key = await importPKCS8(privateKey, "ES256");
  const iat = Math.floor(now / 1000);
  const token = await new SignJWT({})
    .setProtectedHeader({ alg: "ES256", kid: apnsKeyId })
    .setIssuer(apnsTeamId)
    .setIssuedAt(iat)
    .sign(key);

  apnsJwtCache = {
    token,
    expiresAtMs: now + 50 * 60 * 1000,
  };
  return token;
}

function normalizePrivateKey(value: string) {
  return value.replace(/\\n/g, "\n").trim();
}

function readBearerToken(authHeader: string | null) {
  if (!authHeader) return null;
  const matched = authHeader.match(/^Bearer\s+(.+)$/i);
  return matched?.[1] ?? null;
}

function json(status: number, payload: unknown) {
  return new Response(JSON.stringify(payload), {
    status,
    headers: {
      ...corsHeaders,
      "content-type": "application/json; charset=utf-8",
    },
  });
}
