begin;
alter table public.pricing_rules
 add column if not exists weekend_rate numeric(10,2) not null default 40 check (weekend_rate>=0),
 add column if not exists unit_minutes integer not null default 30 check (unit_minutes in (15,30,60)),
 add column if not exists free_minutes integer not null default 10 check (free_minutes between 0 and 1440),
 add column if not exists grace_minutes integer not null default 15 check (grace_minutes between 0 and 1440);
grant select,update on public.pricing_rules to authenticated;
create or replace function public.parking_fee_v2(p_entry timestamptz,p_end timestamptz)
returns numeric language plpgsql stable security invoker set search_path=public as $$
declare r public.pricing_rules%rowtype; mins numeric; units bigint; i bigint; block_fee numeric:=0; total numeric:=0; rate numeric; per_day integer;
begin
 if auth.uid() is null then raise exception '請先登入'; end if;
 select * into strict r from public.pricing_rules where is_active order by id limit 1;
 if r.hourly_rate<0 or r.daily_cap<0 then raise exception '費率不得為負數'; end if;
 mins:=greatest(0,extract(epoch from (p_end-p_entry))/60);
 if mins<=r.free_minutes then return 0; end if;
 units:=ceil(mins/r.unit_minutes); per_day:=1440/r.unit_minutes;
 for i in 0..units-1 loop
  if extract(isodow from ((p_entry+make_interval(mins=>(i*r.unit_minutes)::integer)) at time zone 'Asia/Taipei')) in (6,7) then rate:=r.weekend_rate; else rate:=r.hourly_rate; end if;
  block_fee:=block_fee+rate*r.unit_minutes/60;
  if mod(i+1,per_day)=0 or i=units-1 then total:=total+least(block_fee,r.daily_cap); block_fee:=0; end if;
 end loop;
 return round(total,2);
end; $$;
create or replace function public.parking_check_out_v2(p_record_id uuid,p_payment_method text default '現金')
returns numeric language plpgsql security invoker set search_path=public as $$
declare r public.parking_records%rowtype; fee_value numeric; t timestamptz:=now();
begin
 if auth.uid() is null then raise exception '請先登入'; end if;
 select * into r from public.parking_records where id=p_record_id and status='在場' for update;
 if not found then raise exception '找不到有效的在場紀錄'; end if;
 fee_value:=public.parking_fee_v2(r.entry_time,t);
 update public.parking_records set exit_time=t,fee=fee_value,status='已離場' where id=r.id;
 update public.parking_spaces set status='空位',updated_at=t where id=r.space_id;
 insert into public.payments(record_id,amount,payment_method) values(r.id,fee_value,p_payment_method);
 return fee_value;
end; $$;
revoke all on function public.parking_fee_v2(timestamptz,timestamptz),public.parking_check_out_v2(uuid,text) from public,anon;
grant execute on function public.parking_fee_v2(timestamptz,timestamptz),public.parking_check_out_v2(uuid,text) to authenticated;
commit;
