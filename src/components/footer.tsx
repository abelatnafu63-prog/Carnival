export function Footer() {
  return (
    <footer className="border-t border-zinc-200">
      <div className="mx-auto flex max-w-6xl items-center justify-between px-4 py-10 text-sm text-zinc-600">
        <p>© {new Date().getFullYear()} Carnival Ticketing</p>
        <p className="hidden sm:block">
          Built with Next.js, Supabase, Tailwind, and shadcn/ui
        </p>
      </div>
    </footer>
  );
}

