import { requireUser } from "@/lib/auth/guards";
import { createSupabaseServerClient } from "@/lib/supabase/server";

export default async function AccountPage() {
  const user = await requireUser();
  const supabase = await createSupabaseServerClient();

  const { data: bookings } = await supabase
    .from("bookings")
    .select("id, status, total_amount_cents, created_at")
    .eq("user_id", user.id)
    .order("created_at", { ascending: false })
    .limit(20);

  return (
    <div className="space-y-6">
      <div className="space-y-1">
        <h1 className="text-2xl font-semibold tracking-tight">My Tickets</h1>
        <p className="text-sm text-zinc-600">
          Signed in as <span className="font-medium">{user.email}</span>
        </p>
      </div>

      <div className="rounded-xl border border-zinc-200 bg-white p-4">
        <h2 className="text-sm font-semibold text-zinc-900">Recent bookings</h2>
        <div className="mt-3 space-y-2 text-sm text-zinc-700">
          {bookings?.length ? (
            bookings.map((b) => (
              <div
                key={b.id}
                className="flex items-center justify-between rounded-lg border border-zinc-100 px-3 py-2"
              >
                <span className="font-mono">{b.id}</span>
                <span className="text-zinc-600">{b.status}</span>
              </div>
            ))
          ) : (
            <p className="text-zinc-600">
              No bookings yet. (Checkout flow comes in Phase 4.)
            </p>
          )}
        </div>
      </div>
    </div>
  );
}

