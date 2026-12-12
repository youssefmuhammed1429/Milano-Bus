-- Milano Bus: شغّله مرة واحدة فقط في Supabase > SQL Editor
create table if not exists admins(uid uuid primary key references auth.users on delete cascade);
create table if not exists docs(col text not null,id text not null,data jsonb not null default '{}'::jsonb,updated_at timestamptz not null default now(),primary key(col,id));
alter table admins enable row level security;
alter table docs enable row level security;

create or replace function is_admin() returns boolean language sql stable security definer set search_path=public as $$select exists(select 1 from admins where uid=auth.uid())$$;

create policy own_admin on admins for select to authenticated using(uid=auth.uid());
create policy r on docs for select to authenticated using(col in('sched','assign','meta','news') or is_admin() or (col in('students','bookings') and id=auth.uid()::text));
create policy w on docs for all to authenticated using(is_admin() or (col in('students','bookings') and id=auth.uid()::text)) with check(is_admin() or (col in('students','bookings') and id=auth.uid()::text));

create or replace function docs_guard() returns trigger language plpgsql security definer set search_path=public as $$
declare k text; t text; o jsonb; n jsonb; c timestamp := now() at time zone 'Africa/Cairo';
begin
  -- قاعدة العودة: ممنوع تثبيت موعد أبكر من الموعد الذي اختاره الطالب (حتى للمالك)
  if new.col='assign' then
    for k in select jsonb_object_keys(new.data) loop
      if new.data->>k < coalesce((select d.data->'days'->new.id->>'ret' from docs d where d.col='bookings' and d.id=k),'') then
        raise exception 'لا يمكن تثبيت موعد أبكر من موعد الطالب';
      end if;
    end loop;
  end if;
  if is_admin() then return new; end if;
  if new.col='students' then
    -- الطالب لا يستطيع تفعيل حسابه بنفسه
    new.data := new.data || jsonb_build_object('active', case when tg_op='UPDATE' then old.data->'active' else 'true'::jsonb end);
  elsif new.col='bookings' then
    if exists(select 1 from docs d where d.col='students' and d.id=auth.uid()::text and d.data->>'active'='false') then raise exception 'الحساب موقوف'; end if;
    o := case when tg_op='UPDATE' then coalesce(old.data->'days','{}'::jsonb) else '{}'::jsonb end;
    n := coalesce(new.data->'days','{}'::jsonb);
    for k in select jsonb_object_keys(o||n) loop
      if (o->k) is distinct from (n->k) then
        -- الحجز يقفل تلقائيا الساعة 12 ظهرا بتوقيت القاهرة في يوم الرحلة، ولا يتجاوز اليوم التالي
        if k::date + time '12:00' <= c or k::date > c::date + 1 then raise exception 'closed'; end if;
        if n->k is not null then
          foreach t in array array['dep','ret'] loop
            if coalesce(n->k->>t,'')<>'' and coalesce((select d.data->t->>(n->k->>t) from docs d where d.col='sched' and d.id=k),'0')<>'1' then raise exception 'unavailable'; end if;
          end loop;
        end if;
      end if;
    end loop;
  else
    raise exception 'forbidden';
  end if;
  return new;
end $$;

create trigger docs_guard before insert or update on docs for each row execute function docs_guard();
alter publication supabase_realtime add table docs;
