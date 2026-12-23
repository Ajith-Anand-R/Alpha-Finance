import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createSupabaseContext } from "npm:@supabase/server@1.10.0";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

function json(status: number, body: Record<string, unknown>) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }
  if (req.method !== "POST") {
    return json(405, { error: "Method not allowed", code: "METHOD_NOT_ALLOWED" });
  }

  try {
    const authHeader = req.headers.get("Authorization");
    if (!authHeader || !authHeader.startsWith("Bearer ")) {
      return json(401, { error: "Missing bearer token", code: "MISSING_TOKEN" });
    }

    const { data: context, error: authError } = await createSupabaseContext(
      req,
      { auth: "user" },
    );
    if (authError || !context) {
      return json(401, { error: "Invalid or expired session", code: "INVALID_SESSION" });
    }

    const token = authHeader.replace(/^Bearer\s+/i, "").trim();
    const { data: { user }, error: userError } = await context.supabase.auth.getUser(token);
    if (userError || !user) {
      return json(401, { error: "Invalid or expired session", code: "INVALID_SESSION" });
    }

    const body = await req.json().catch(() => ({})) as { confirm?: string } | null;
    if (body?.confirm !== "DELETE") {
      return json(400, {
        error: 'Confirmation required: pass {"confirm":"DELETE"}',
        code: "CONFIRMATION_REQUIRED",
      });
    }

    const adminClient = context.supabaseAdmin;

    // Guard against silently deleting a shared family workspace that still has other active members.
    const { data: ownedWorkspaces } = await adminClient
      .from("workspaces")
      .select("id, type")
      .eq("created_by", user.id)
      .eq("type", "FAMILY");

    if (ownedWorkspaces && ownedWorkspaces.length > 0) {
      const wsIds = ownedWorkspaces.map((w: { id: string }) => w.id);
      const { data: otherMembers } = await adminClient
        .from("workspace_members")
        .select("id, workspace_id")
        .in("workspace_id", wsIds)
        .eq("is_active", true)
        .neq("user_id", user.id)
        .not("user_id", "is", null)
        .limit(1);

      if (otherMembers && otherMembers.length > 0) {
        return json(409, {
          error: "Transfer ownership of shared family workspaces before deleting your account.",
          code: "OWNERSHIP_TRANSFER_REQUIRED",
          workspaceId: otherMembers[0].workspace_id,
        });
      }
    }

    // Revoke all refresh tokens across devices before deleting the auth user.
    await adminClient.auth.admin.signOut(token, "global").catch(() => undefined);

    const { error: delError } = await adminClient.auth.admin.deleteUser(user.id);
    if (delError) {
      return json(500, {
        error: "Account deletion failed",
        code: "DELETE_USER_FAILED",
      });
    }

    return json(200, {
      deleted: true,
      message: "Account and owned workspaces permanently deleted.",
    });
  } catch (_) {
    return json(500, {
      error: "Unexpected error during deletion",
      code: "INTERNAL_ERROR",
    });
  }
});
