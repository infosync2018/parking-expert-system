begin;
create table if not exists public.account_refunds(
 id uuid primary key default gen_random_uuid(), payment_id uuid not null references public.payments(id),
 amount numeric(10,2) not null check(amount>0), reason text not null check(length(trim(reason))>0),
 created_by uuid not null, created_at timestamptz not null default now()
);
alter table public.account_refunds enable row level security;
drop policy if exists refund_read on public.account_refunds;
create policy refund_read on public.account_refunds for select to authenticated using(true);
revoke all on public.account_refunds from anon,authenticated;
grant select on public.account_refunds to authenticated;
create or replace function public.account_guard_date(p_date date) returns void language plpgsql security definer set search_path=public as $$
begin
 perform pg_advisory_xact_lock(7213, p_date-date '2000-01-01');
 if exists(select 1 from public.account_closings where business_date=p_date) then raise exception '此日期已結帳鎖定'; end if;
end; $$;
create or replace function public.account_guard_write() returns trigger language plpgsql security definer set search_path=public as $$
declare d date;
begin
 if TG_OP<>'INSERT' then raise exception '帳務原始紀錄不可修改或刪除'; end if;
 if TG_TABLE_NAME='payments' then d:=(new.paid_at at time zone 'Asia/Taipei')::date;
 elsif TG_TABLE_NAME='account_expenses' then d:=new.expense_date;
 else d:=(new.created_at at time zone 'Asia/Taipei')::date; end if;
 perform public.account_guard_date(d); return new;
end; $$;
drop trigger if exists account_payment_guard on public.payments;
create trigger account_payment_guard before insert or update or delete on public.payments for each row execute function public.account_guard_write();
drop trigger if exists account_expense_guard on public.account_expenses;
create trigger account_expense_guard before insert or update or delete on public.account_expenses for each row execute function public.account_guard_write();
drop trigger if exists account_refund_guard on public.account_refunds;
create trigger account_refund_guard before insert or update or delete on public.account_refunds for each row execute function public.account_guard_write();
create or replace function public.account_refund(p_payment uuid,p_amount numeric,p_reason text) returns uuid language plpgsql security definer set search_path=public as $$
declare p public.payments%rowtype; remaining numeric; result uuid;
begin
 if auth.uid() is null then raise exception '請先登入'; end if;
 if p_amount is null or p_amount<=0 or p_amount<>round(p_amount,2) or nullif(trim(p_reason),'') is null then raise exception '退款金額或原因不正確'; end if;
 select * into strict p from public.payments where id=p_payment for update;
 select p.amount-coalesce(sum(amount),0) into remaining from public.account_refunds where payment_id=p.id;
 if p_amount>remaining then raise exception '超過可退款金額'; end if;
 insert into public.account_refunds(payment_id,amount,reason,created_by) values(p.id,p_amount,trim(p_reason),auth.uid()) returning id into result;
 return result;
end; $$;
create or replace function public.account_close_day(p_date date,p_actual numeric,p_note text)
returns void language plpgsql security definer set search_path=public as $$
declare expected numeric;
begin
 if auth.uid() is null then raise exception '請先登入'; end if;
 if p_date >= (now() at time zone 'Asia/Taipei')::date then raise exception '只能結算已結束的日期'; end if;
 perform public.account_guard_date(p_date);
 select coalesce(sum(amount),0) into expected from public.payments where payment_method='現金' and (paid_at at time zone 'Asia/Taipei')::date=p_date;
 select expected-coalesce(sum(amount),0) into expected from public.account_expenses where method='現金' and expense_date=p_date;
 select expected-coalesce(sum(r.amount),0) into expected from public.account_refunds r join public.payments p on p.id=r.payment_id where p.payment_method='現金' and (r.created_at at time zone 'Asia/Taipei')::date=p_date;
 insert into public.account_closings(business_date,expected_cash,actual_cash,note,created_by) values(p_date,expected,p_actual,coalesce(p_note,''),auth.uid());
end; $$;
revoke all on function public.account_guard_date(date),public.account_guard_write(),public.account_refund(uuid,numeric,text) from public,anon,authenticated;
grant execute on function public.account_refund(uuid,numeric,text) to authenticated;
commit;