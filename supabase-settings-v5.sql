begin;
create table if not exists public.parking_settings(id integer primary key check(id=1), space_mode text not null default 'assigned' check(space_mode in ('assigned','unassigned')));
insert into public.parking_settings(id) values(1) on conflict do nothing;
alter table public.parking_settings enable row level security;
drop policy if exists settings_read on public.parking_settings;
create policy settings_read on public.parking_settings for select to authenticated using(true);
revoke all on public.parking_settings from anon,authenticated;
grant select on public.parking_settings to authenticated;
alter table public.parking_records alter column space_id drop not null;
create or replace function public.parking_set_mode(p_mode text) returns void language plpgsql security definer set search_path=public as $$
declare old_mode text;
begin
 if auth.uid() is null then raise exception '請先登入'; end if;
 if p_mode is null or p_mode not in ('assigned','unassigned') then raise exception '模式錯誤'; end if;
 select space_mode into old_mode from public.parking_settings where id=1 for update;
 if old_mode<>p_mode and exists(select 1 from public.parking_records where status='在場') then raise exception '請先完成所有在場車輛離場，再切換模式'; end if;
 update public.parking_settings set space_mode=p_mode where id=1;
end; $$;
create or replace function public.parking_check_in(p_plate text,p_space_id text,p_vehicle_type text default '汽車') returns uuid language plpgsql security definer set search_path=public as $$
declare mode text; rid uuid; plate_value text:=upper(trim(p_plate)); chosen text;
begin
 if auth.uid() is null then raise exception '請先登入'; end if;
 if coalesce(plate_value,'')='' then raise exception '請輸入車牌'; end if;
 select space_mode into strict mode from public.parking_settings where id=1 for update;
 if exists(select 1 from public.parking_records where plate=plate_value and status='在場') then raise exception '此車牌已在場'; end if;
 if (select count(*) from public.parking_records where status='在場') >= (select count(*) from public.parking_spaces where status<>'維護中') then raise exception '停車場已滿'; end if;
 if mode='assigned' then
  update public.parking_spaces set status='使用中',updated_at=now() where id=p_space_id and status='空位';
  if not found then raise exception '請選擇可用車格'; end if;
  chosen:=p_space_id;
 else chosen:=null; end if;
 insert into public.vehicles(plate,vehicle_type) values(plate_value,coalesce(nullif(trim(p_vehicle_type),''),'汽車')) on conflict(plate) do update set vehicle_type=excluded.vehicle_type;
 insert into public.parking_records(plate,space_id) values(plate_value,chosen) returning id into rid;
 return rid;
end; $$;
revoke all on function public.parking_set_mode(text),public.parking_check_in(text,text,text) from public,anon;
grant execute on function public.parking_set_mode(text),public.parking_check_in(text,text,text) to authenticated;
commit;