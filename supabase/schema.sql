-- Carnival Ticketing System (MVP) schema
-- Apply in Supabase SQL editor.

create extension if not exists pgcrypto;

-- Enums
do $$ begin
  create type public.user_role as enum ('user', 'admin');
exception
  when duplicate_object then null;
end $$;

do $$ begin
  create type public.booking_status as enum ('pending', 'paid', 'cancelled', 'refunded');
exception
  when duplicate_object then null;
end $$;

do $$ begin
  create type public.ticket_status as enum ('issued', 'validated', 'void');
exception
  when duplicate_object then null;
end $$;

-- Profiles (1:1 with auth.users)
create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  role public.user_role not null default 'user',
  full_name text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- Events
create table if not exists public.events (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  description text,
  category text not null,
  city text,
  venue text,
  hero_image_url text,
  is_published boolean not null default false,
  starts_at timestamptz not null,
  ends_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- Ticket types / pricing / inventory per event
create table if not exists public.event_ticket_types (
  id uuid primary key default gen_random_uuid(),
  event_id uuid not null references public.events(id) on delete cascade,
  name text not null, -- e.g. General Admission, VIP
  price_cents integer not null check (price_cents >= 0),
  currency text not null default 'USD',
  inventory_total integer not null check (inventory_total >= 0),
  inventory_remaining integer not null check (inventory_remaining >= 0),
  sales_starts_at timestamptz,
  sales_ends_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint event_ticket_types_inventory_chk check (inventory_remaining <= inventory_total)
);

create index if not exists event_ticket_types_event_id_idx on public.event_ticket_types(event_id);

-- Bookings (checkout result)
create table if not exists public.bookings (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete restrict,
  status public.booking_status not null default 'pending',
  total_amount_cents integer not null default 0 check (total_amount_cents >= 0),
  currency text not null default 'USD',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists bookings_user_id_idx on public.bookings(user_id);

-- Booking line items (ticket type + quantity + price snapshot)
create table if not exists public.booking_items (
  id uuid primary key default gen_random_uuid(),
  booking_id uuid not null references public.bookings(id) on delete cascade,
  ticket_type_id uuid not null references public.event_ticket_types(id) on delete restrict,
  quantity integer not null check (quantity > 0),
  unit_price_cents integer not null check (unit_price_cents >= 0),
  created_at timestamptz not null default now()
);

create index if not exists booking_items_booking_id_idx on public.booking_items(booking_id);

-- Tickets issued per booking item quantity
create table if not exists public.tickets (
  id uuid primary key default gen_random_uuid(),
  booking_id uuid not null references public.bookings(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete restrict,
  event_id uuid not null references public.events(id) on delete restrict,
  ticket_type_id uuid not null references public.event_ticket_types(id) on delete restrict,
  status public.ticket_status not null default 'issued',
  -- Simple "QR payload" token. You can encode this as a QR in the UI.
  qr_token text not null unique default encode(gen_random_bytes(16), 'hex'),
  validated_at timestamptz,
  created_at timestamptz not null default now()
);

create index if not exists tickets_user_id_idx on public.tickets(user_id);
create index if not exists tickets_event_id_idx on public.tickets(event_id);
create index if not exists tickets_qr_token_idx on public.tickets(qr_token);

-- updated_at helper
create or replace function public.set_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists trg_profiles_updated_at on public.profiles;
create trigger trg_profiles_updated_at before update on public.profiles
for each row execute function public.set_updated_at();

drop trigger if exists trg_events_updated_at on public.events;
create trigger trg_events_updated_at before update on public.events
for each row execute function public.set_updated_at();

drop trigger if exists trg_event_ticket_types_updated_at on public.event_ticket_types;
create trigger trg_event_ticket_types_updated_at before update on public.event_ticket_types
for each row execute function public.set_updated_at();

drop trigger if exists trg_bookings_updated_at on public.bookings;
create trigger trg_bookings_updated_at before update on public.bookings
for each row execute function public.set_updated_at();

-- Create profile row on signup
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profiles (id, role, full_name)
  values (new.id, 'user', coalesce(new.raw_user_meta_data ->> 'full_name', null))
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
after insert on auth.users
for each row execute procedure public.handle_new_user();

-- RLS
alter table public.profiles enable row level security;
alter table public.events enable row level security;
alter table public.event_ticket_types enable row level security;
alter table public.bookings enable row level security;
alter table public.booking_items enable row level security;
alter table public.tickets enable row level security;

-- profiles policies
drop policy if exists "profiles_select_own" on public.profiles;
create policy "profiles_select_own"
on public.profiles for select
to authenticated
using (id = auth.uid());

drop policy if exists "profiles_update_own" on public.profiles;
create policy "profiles_update_own"
on public.profiles for update
to authenticated
using (id = auth.uid())
with check (id = auth.uid());

-- helper: admin check
create or replace function public.is_admin()
returns boolean
language sql
stable
as $$
  select exists (
    select 1 from public.profiles p
    where p.id = auth.uid() and p.role = 'admin'
  );
$$;

-- public read of published events and ticket types
drop policy if exists "events_public_read_published" on public.events;
create policy "events_public_read_published"
on public.events for select
to anon, authenticated
using (is_published = true);

drop policy if exists "ticket_types_public_read_for_published_events" on public.event_ticket_types;
create policy "ticket_types_public_read_for_published_events"
on public.event_ticket_types for select
to anon, authenticated
using (
  exists (
    select 1 from public.events e
    where e.id = event_ticket_types.event_id and e.is_published = true
  )
);

-- admin manage events/ticket types
drop policy if exists "events_admin_all" on public.events;
create policy "events_admin_all"
on public.events for all
to authenticated
using (public.is_admin())
with check (public.is_admin());

drop policy if exists "ticket_types_admin_all" on public.event_ticket_types;
create policy "ticket_types_admin_all"
on public.event_ticket_types for all
to authenticated
using (public.is_admin())
with check (public.is_admin());

-- bookings: users can access their own
drop policy if exists "bookings_select_own" on public.bookings;
create policy "bookings_select_own"
on public.bookings for select
to authenticated
using (user_id = auth.uid());

drop policy if exists "bookings_insert_own" on public.bookings;
create policy "bookings_insert_own"
on public.bookings for insert
to authenticated
with check (user_id = auth.uid());

drop policy if exists "bookings_update_own" on public.bookings;
create policy "bookings_update_own"
on public.bookings for update
to authenticated
using (user_id = auth.uid())
with check (user_id = auth.uid());

-- booking_items: via booking ownership
drop policy if exists "booking_items_select_own" on public.booking_items;
create policy "booking_items_select_own"
on public.booking_items for select
to authenticated
using (
  exists (select 1 from public.bookings b where b.id = booking_items.booking_id and b.user_id = auth.uid())
);

drop policy if exists "booking_items_insert_own" on public.booking_items;
create policy "booking_items_insert_own"
on public.booking_items for insert
to authenticated
with check (
  exists (select 1 from public.bookings b where b.id = booking_items.booking_id and b.user_id = auth.uid())
);

-- tickets: users can view their own; admins can view all
drop policy if exists "tickets_select_own_or_admin" on public.tickets;
create policy "tickets_select_own_or_admin"
on public.tickets for select
to authenticated
using (user_id = auth.uid() or public.is_admin());

-- ticket validation (admin update)
drop policy if exists "tickets_admin_update" on public.tickets;
create policy "tickets_admin_update"
on public.tickets for update
to authenticated
using (public.is_admin())
with check (public.is_admin());

