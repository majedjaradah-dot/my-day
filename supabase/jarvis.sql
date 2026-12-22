-- Jarvis calls: run once in Supabase. Only the server can read these tables.
create extension if not exists pg_cron;
create extension if not exists pg_net;
create table if not exists public.jarvis_config(
  one boolean primary key default true check (one),
  owner uuid not null references auth.users(id) on delete cascade,
  secret text not null default replace(gen_random_uuid()::text||gen_random_uuid()::text,'-',''));
create table if not exists public.jarvis_calls(
  slot text primary key,
  kind text not null check (kind in ('wake','now','in')),
  call_id text unique,
  ok boolean not null default false,
  awake boolean not null default false,
  tries int not null default 0,
  created_at timestamptz not null default now());
alter table public.jarvis_config enable row level security;
alter table public.jarvis_calls enable row level security;
revoke all on public.jarvis_config, public.jarvis_calls from anon, authenticated;
grant all on public.jarvis_config, public.jarvis_calls to service_role;
grant select, insert, update on public.items to service_role;
-- Only one person owns Jarvis: the project's single user.
insert into public.jarvis_config(owner)
  select id from auth.users where (select count(*) from auth.users)=1
  on conflict (one) do nothing;
select cron.schedule('jarvis-every-minute','* * * * *',$$
  select net.http_post(
    url:='https://ylirrqdukrxawvihzvwq.supabase.co/functions/v1/jarvis?do=tick',
    headers:=jsonb_build_object('Content-Type','application/json','x-jarvis-secret',(select secret from public.jarvis_config)),
    body:='{}'::jsonb)
$$);
