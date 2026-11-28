begin;
create table if not exists public.account_expenses (
 id uuid primary key default gen_random_uuid(), expense_date date not null,
 category text not null, amount numeric(12,2) not null check(amount>0),
 method text not null, note text not null default '', created_by uuid not null default auth.uid(), created_at timestamptz not null default now()
);
create table if not exists public.account_closings (
 id uuid primary key default gen_random_uuid(), business_date date not null unique,
 expected_cash numeric(14,2) not null, actual_cash numeric(14,2) not null check(actual_cash>=0),
 note text not null default '', created_by uuid not null default auth.uid(), created_at timestamptz not null default now()
);
alter table public.account_expenses enable row level security;
alter table public.account_closings enable row level security;
drop policy if exists expense_read on public.account_expenses;
create policy expense_read on public.account_expenses for select to authenticated using(true);
drop policy if exists expense_add on public.account_expenses;
create policy expense_add on public.account_expenses for insert to authenticated with check(created_by=auth.uid());
drop policy if exists closing_read on public.account_closings;
create policy closing_read on public.account_closings for select to authenticated using(true);
revoke all on public.account_expenses,public.account_closings from anon,authenticated;
grant select,insert on public.account_expenses to authenticated;
grant select on public.account_closings to authenticated;
create or replace function public.account_close_day(p_date date,p_actual numeric,p_note text)
returns void language plpgsql security definer set search_path=public as $$
declare expected numeric;
begin
 if auth.uid() is null then raise exception '請先登入'; end if;
 if p_date >= (now() at time zone 'Asia/Taipei')::date then raise exception '只能結算已結束的日期'; end if;
 select coalesce(sum(amount),0) into expected from public.payments where payment_method='現金' and (paid_at at time zone 'Asia/Taipei')::date=p_date;
 select expected-coalesce(sum(amount),0) into expected from public.account_expenses where method='現金' and expense_date=p_date;
 insert into public.account_closings(business_date,expected_cash,actual_cash,note,created_by) values(p_date,expected,p_actual,coalesce(p_note,''),auth.uid());
end; $$;
revoke all on function public.account_close_day(date,numeric,text) from public,anon;
grant execute on function public.account_close_day(date,numeric,text) to authenticated;
create index if not exists payments_paid_at_idx on public.payments(paid_at);
commit;