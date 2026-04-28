import Link from "next/link";

import { Card, CardContent, CardDescription, CardHeader, CardTitle } from "@/components/ui/card";
import { Button } from "@/components/ui/button";

type MockEvent = {
  id: string;
  title: string;
  category: string;
  startDate: string;
  city: string;
};

const mockEvents: MockEvent[] = [
  {
    id: "demo-1",
    title: "Spring Carnival Night",
    category: "Music",
    startDate: "2026-05-10",
    city: "San Diego"
  },
  {
    id: "demo-2",
    title: "Family Fun Fair",
    category: "Family",
    startDate: "2026-05-18",
    city: "Los Angeles"
  },
  {
    id: "demo-3",
    title: "Street Food & Games",
    category: "Food",
    startDate: "2026-06-02",
    city: "San Jose"
  }
];

export default function HomePage() {
  return (
    <div className="space-y-8">
      <section className="space-y-3">
        <h1 className="text-3xl font-semibold tracking-tight">
          Find your next carnival experience
        </h1>
        <p className="max-w-2xl text-zinc-600">
          Browse upcoming events, choose tickets, and check out in minutes. (Phase
          1 uses mock data—Phase 2 will fetch from Supabase.)
        </p>
      </section>

      <section className="grid gap-4 sm:grid-cols-2 lg:grid-cols-3">
        {mockEvents.map((e) => (
          <Card key={e.id} className="flex flex-col">
            <CardHeader>
              <CardTitle>{e.title}</CardTitle>
              <CardDescription>
                {e.category} • {e.city} • {e.startDate}
              </CardDescription>
            </CardHeader>
            <CardContent className="mt-auto flex items-center justify-between gap-3">
              <Link href={`/events/${e.id}`}>
                <Button size="sm">View details</Button>
              </Link>
              <span className="text-sm text-zinc-600">From $25</span>
            </CardContent>
          </Card>
        ))}
      </section>
    </div>
  );
}

