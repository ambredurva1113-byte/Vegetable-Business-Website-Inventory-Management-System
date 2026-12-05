-- KADAM VEGETABLES SUPPLIER — RESTRICTED TWO-OWNER SECURITY SETUP
-- Run this BEFORE seed-products.sql. Do not use the older setup SQL.
-- This script intentionally removes existing policies on these three app tables,
-- then installs a strict allow-list model.

create extension if not exists pgcrypto;

create table if not exists public.products (
 id uuid primary key default gen_random_uuid(),
 name_en text not null, name_mr text not null default '',
 category_index integer not null default 4 check(category_index between 0 and 4),
 aliases text not null default '', retail_price numeric(12,2), wholesale_price numeric(12,2),
 retail_price_display text, wholesale_price_display text,
 unit text not null default 'kg' check(unit in ('kg','bundle','piece','big')),
 image_url text, is_available boolean not null default true, sort_order integer not null default 100,
 created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create table if not exists public.orders (
 id uuid primary key default gen_random_uuid(), customer_name text, contact_number text,
 delivery_address text, order_details jsonb, status text not null default 'New',
 created_at timestamptz not null default now()
);
create table if not exists public.enquiries (
 id uuid primary key default gen_random_uuid(), enquiry_type text, customer_name text,
 business_name text, contact_number text, email text, required_items text, quantity text,
 delivery_location text, notes text, status text not null default 'New',
 created_at timestamptz not null default now()
);

-- Private allow-list: only the two user IDs explicitly inserted by the project owner.
create schema if not exists private;
revoke all on schema private from public, anon, authenticated;
create table if not exists private.owner_access (
 user_id uuid primary key references auth.users(id) on delete cascade,
 added_at timestamptz not null default now()
);
alter table private.owner_access enable row level security;
revoke all on table private.owner_access from public, anon, authenticated;

-- A safe boolean check. It reveals only whether the currently signed-in user is an owner.
create or replace function public.is_kadam_owner()
returns boolean
language sql
stable
security definer
set search_path = pg_catalog
as $$
  select exists (
    select 1 from private.owner_access oa
    where oa.user_id = auth.uid()
  );
$$;
revoke all on function public.is_kadam_owner() from public, anon;
grant execute on function public.is_kadam_owner() to authenticated;

alter table public.products enable row level security;
alter table public.orders enable row level security;
alter table public.enquiries enable row level security;

-- Remove every prior policy on these tables so no old permissive rule survives.
do $$
declare p record;
begin
  for p in select schemaname, tablename, policyname
           from pg_policies
           where schemaname='public' and tablename in ('products','orders','enquiries')
  loop
    execute format('drop policy if exists %I on %I.%I', p.policyname, p.schemaname, p.tablename);
  end loop;
end $$;

-- Products: everyone may READ the public catalogue. Only allow-listed owners may write.
create policy products_public_read on public.products
 for select to anon, authenticated using (true);
create policy products_owner_insert on public.products
 for insert to authenticated with check (public.is_kadam_owner());
create policy products_owner_update on public.products
 for update to authenticated using (public.is_kadam_owner()) with check (public.is_kadam_owner());
create policy products_owner_delete on public.products
 for delete to authenticated using (public.is_kadam_owner());

-- Orders/enquiries: visitors may submit only. Only the two owners may read or manage them.
create policy orders_public_submit on public.orders
 for insert to anon, authenticated with check (true);
create policy orders_owner_read on public.orders
 for select to authenticated using (public.is_kadam_owner());
create policy orders_owner_update on public.orders
 for update to authenticated using (public.is_kadam_owner()) with check (public.is_kadam_owner());
create policy orders_owner_delete on public.orders
 for delete to authenticated using (public.is_kadam_owner());

create policy enquiries_public_submit on public.enquiries
 for insert to anon, authenticated with check (true);
create policy enquiries_owner_read on public.enquiries
 for select to authenticated using (public.is_kadam_owner());
create policy enquiries_owner_update on public.enquiries
 for update to authenticated using (public.is_kadam_owner()) with check (public.is_kadam_owner());
create policy enquiries_owner_delete on public.enquiries
 for delete to authenticated using (public.is_kadam_owner());

-- Explicit API grants; RLS still decides which rows are accessible.
grant select on public.products to anon, authenticated;
grant insert, update, delete on public.products to authenticated;
grant insert on public.orders, public.enquiries to anon, authenticated;
grant select, update, delete on public.orders, public.enquiries to authenticated;

-- Enable live catalogue updates (safe to rerun).
do $$ begin
  alter publication supabase_realtime add table public.products;
exception when duplicate_object then null;
end $$;

-- IMPORTANT: after creating exactly TWO users in Authentication > Users,
-- run the two INSERT statements shown in README-SETUP.txt with their real UUIDs.
-- Do NOT add anyone else to private.owner_access.
