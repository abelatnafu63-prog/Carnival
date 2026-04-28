## Carnival Ticketing System (MVP)

Tech: Next.js 15 (App Router) + TypeScript + Tailwind + shadcn/ui + Supabase.

### Setup

1) Create a Supabase project and copy:
- Project URL
- Anon key

2) Create `.env.local`:

```bash
NEXT_PUBLIC_SUPABASE_URL="https://YOUR_PROJECT.supabase.co"
NEXT_PUBLIC_SUPABASE_ANON_KEY="YOUR_ANON_KEY"
```

3) Apply DB schema

- In Supabase SQL Editor, run `supabase/schema.sql`.

4) Install deps and run (once npm/pnpm is available on PATH)

```bash
# from ./carnival-ticketing
npm install
npm run dev
```

### Routes (Phase 1)

- `/` landing
- `/login` sign in
- `/account` protected user dashboard (stub)
- `/admin` protected admin dashboard (stub)
