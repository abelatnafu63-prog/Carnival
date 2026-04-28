import { requireAdmin } from "@/lib/auth/guards";
import { createSupabaseServerClient } from "@/lib/supabase/server";

export default async function AdminPage() {
  await requireAdmin();
  const supabase = await createSupabaseServerClient();

  const [{ count: eventsCount }, { count: bookingsCount }] = await Promise.all([
    supabase.from("events").select("*", { count: "exact", head: true }),
    supabase.from("bookings").select("*", { count: "exact", head: true })
  ]);

  return (
    <div className="space-y-6">
      <div className="space-y-1">
        <h1 className="text-2xl font-semibold tracking-tight">Admin</h1>
        <p className="text-sm text-zinc-600">
          Analytics and event management will be expanded in Phases 2–3.
        </p>
      </div>

      <div className="grid gap-4 sm:grid-cols-2">
        <div className="rounded-xl border border-zinc-200 bg-white p-4">
          <p className="text-sm text-zinc-600">Upcoming events (total)</p>
          <p className="mt-2 text-3xl font-semibold">{eventsCount ?? 0}</p>
        </div>
        <div className="rounded-xl border border-zinc-200 bg-white p-4">
          <p className="text-sm text-zinc-600">Bookings (total)</p>
          <p className="mt-2 text-3xl font-semibold">{bookingsCount ?? 0}</p>
        </div>
      </div>
    </div>
  );
}

