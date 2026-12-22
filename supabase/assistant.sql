-- My Day assistant: who may use it, and a daily limit. Only the server can read these.
create table if not exists public.assistant_config(
  one boolean primary key default true check (one),
  owner uuid not null references auth.users(id) on delete cascade);
create table if not exists public.assistant_usage(day date primary key, n int not null default 0);
alter table public.assistant_config enable row level security;
alter table public.assistant_usage enable row level security;
revoke all on public.assistant_config, public.assistant_usage from anon, authenticated;
grant all on public.assistant_config, public.assistant_usage to service_role;
grant select, insert, update on public.items to service_role;
insert into public.assistant_config(owner)
  select id from auth.users where (select count(*) from auth.users)=1
  on conflict (one) do nothing;
create or replace function public.assistant_use() returns int language sql set search_path='' as $$
  insert into public.assistant_usage(day,n) values ((now() at time zone 'Asia/Riyadh')::date,1)
  on conflict (day) do update set n=public.assistant_usage.n+1 returning n $$;
revoke all on function public.assistant_use() from public, anon, authenticated;
grant execute on function public.assistant_use() to service_role;
