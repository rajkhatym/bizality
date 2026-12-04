-- Bizality Ofisi: schema, ruhusa (RLS), storage na realtime.
-- Endesha faili hili lote kwenye Supabase Dashboard > SQL Editor (au `supabase db push`).

create extension if not exists pgcrypto;

-- =====================================================================
-- Profiles & roles
-- =====================================================================
create table public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  full_name text not null default '',
  phone text,
  role text not null default 'staff'
    check (role in ('admin', 'delivery', 'shipping', 'staff')),
  created_at timestamptz not null default now()
);

create or replace function public.current_role_name()
returns text
language sql stable security definer set search_path = public
as $$ select role from public.profiles where id = auth.uid() $$;

create or replace function public.is_admin()
returns boolean
language sql stable security definer set search_path = public
as $$ select coalesce(public.current_role_name() = 'admin', false) $$;

-- Kila mtumiaji mpya anapata profile. Mtumiaji wa kwanza kabisa anakuwa admin.
create or replace function public.handle_new_user()
returns trigger
language plpgsql security definer set search_path = public
as $$
begin
  insert into public.profiles (id, full_name, phone, role)
  values (
    new.id,
    coalesce(new.raw_user_meta_data ->> 'full_name', ''),
    new.raw_user_meta_data ->> 'phone',
    case when exists (select 1 from public.profiles) then 'staff' else 'admin' end
  );
  return new;
end;
$$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- Mtu hawezi kujibadilishia role; admin tu ndiye anaweza.
create or replace function public.protect_role()
returns trigger
language plpgsql security definer set search_path = public
as $$
begin
  if new.role is distinct from old.role and auth.uid() is not null and not public.is_admin() then
    raise exception 'Admin tu ndiye anaweza kubadilisha role';
  end if;
  return new;
end;
$$;

create trigger profiles_protect_role
  before update on public.profiles
  for each row execute function public.protect_role();

alter table public.profiles enable row level security;
create policy "profiles: wote walioingia wanaona" on public.profiles
  for select to authenticated using (true);
create policy "profiles: unajihariri mwenyewe" on public.profiles
  for update to authenticated using (id = auth.uid()) with check (id = auth.uid());
create policy "profiles: admin anahariri wote" on public.profiles
  for update to authenticated using (public.is_admin()) with check (public.is_admin());

-- =====================================================================
-- Chat: channels & messages
-- =====================================================================
create table public.channels (
  id bigint generated always as identity primary key,
  name text not null unique check (name ~ '^[a-z0-9][a-z0-9_-]{0,39}$'),
  description text not null default '',
  created_by uuid references public.profiles (id) on delete set null,
  created_at timestamptz not null default now()
);

create table public.messages (
  id bigint generated always as identity primary key,
  channel_id bigint not null references public.channels (id) on delete cascade,
  user_id uuid not null default auth.uid() references public.profiles (id) on delete cascade,
  body text not null default '',
  attachment_path text,
  order_id bigint, -- ujumbe unaweza kutaja order (#123)
  created_at timestamptz not null default now(),
  check (length(body) > 0 or attachment_path is not null)
);
create index messages_channel_created on public.messages (channel_id, created_at desc);

alter table public.channels enable row level security;
create policy "channels: wote wanaona" on public.channels
  for select to authenticated using (true);
create policy "channels: admin anaunda" on public.channels
  for insert to authenticated with check (public.is_admin());
create policy "channels: admin anahariri" on public.channels
  for update to authenticated using (public.is_admin());
create policy "channels: admin anafuta" on public.channels
  for delete to authenticated using (public.is_admin());

alter table public.messages enable row level security;
create policy "messages: wote wanaona" on public.messages
  for select to authenticated using (true);
create policy "messages: unatuma kwa jina lako" on public.messages
  for insert to authenticated with check (user_id = auth.uid());
create policy "messages: unafuta zako au admin" on public.messages
  for delete to authenticated using (user_id = auth.uid() or public.is_admin());

insert into public.channels (name, description) values
  ('general', 'Mazungumzo ya ofisi nzima'),
  ('delivery', 'Delivery za mjini'),
  ('mikoani', 'Mizigo ya mikoani');

-- =====================================================================
-- Orders
-- =====================================================================
create table public.orders (
  id bigint generated always as identity primary key,
  customer_name text not null,
  customer_phone text not null,
  items text not null,
  amount numeric(12, 2) not null default 0,
  delivery_type text not null check (delivery_type in ('mjini', 'mkoani')),
  region text,             -- mkoa (kwa mkoani)
  address text not null default '',
  notes text not null default '',
  status text not null default 'new'
    check (status in ('new', 'accepted', 'on_the_way', 'delivered', 'shipped', 'cancelled')),
  assigned_to uuid references public.profiles (id) on delete set null,
  created_by uuid not null default auth.uid() references public.profiles (id),
  transporter text,        -- basi / kampuni ya usafirishaji
  tracking_no text,
  receipt_path text,       -- picha ya risiti kwenye storage bucket 'receipts'
  receipt_token text unique,
  sms_status text check (sms_status in ('pending', 'sent', 'failed')),
  sms_error text,
  sms_sent_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  delivered_at timestamptz,
  shipped_at timestamptz,
  check (delivery_type = 'mjini' or region is not null)
);
create index orders_status on public.orders (status, created_at desc);

alter table public.messages
  add constraint messages_order_fk foreign key (order_id) references public.orders (id) on delete set null;

create table public.order_events (
  id bigint generated always as identity primary key,
  order_id bigint not null references public.orders (id) on delete cascade,
  user_id uuid references public.profiles (id) on delete set null,
  kind text not null,
  note text not null default '',
  created_at timestamptz not null default now()
);
create index order_events_order on public.order_events (order_id, created_at);

create table public.order_comments (
  id bigint generated always as identity primary key,
  order_id bigint not null references public.orders (id) on delete cascade,
  user_id uuid not null default auth.uid() references public.profiles (id) on delete cascade,
  body text not null check (length(body) > 0),
  created_at timestamptz not null default now()
);
create index order_comments_order on public.order_comments (order_id, created_at);

-- Je, mtumiaji huyu anaweza kuona order ya aina hii?
create or replace function public.can_see_order(p_delivery_type text)
returns boolean
language sql stable security definer set search_path = public
as $$
  select case public.current_role_name()
    when 'admin' then true
    when 'staff' then true
    when 'delivery' then p_delivery_type = 'mjini'
    when 'shipping' then p_delivery_type = 'mkoani'
    else false
  end
$$;

create or replace function public.touch_order()
returns trigger
language plpgsql
as $$
begin
  new.updated_at := now();
  return new;
end;
$$;
create trigger orders_touch before update on public.orders
  for each row execute function public.touch_order();

create or replace function public.log_order_created()
returns trigger
language plpgsql security definer set search_path = public
as $$
begin
  insert into public.order_events (order_id, user_id, kind, note)
  values (new.id, new.created_by, 'created', 'Order imepostiwa');
  return new;
end;
$$;
create trigger orders_log_created after insert on public.orders
  for each row execute function public.log_order_created();

alter table public.orders enable row level security;
create policy "orders: kuona kwa role" on public.orders
  for select to authenticated using (public.can_see_order(delivery_type));
create policy "orders: admin anapost" on public.orders
  for insert to authenticated with check (public.is_admin() and created_by = auth.uid());
create policy "orders: admin anahariri" on public.orders
  for update to authenticated using (public.is_admin()) with check (public.is_admin());
create policy "orders: admin anafuta" on public.orders
  for delete to authenticated using (public.is_admin());
-- Delivery/shipping wanabadilisha hali kupitia functions zilizo hapa chini tu.

alter table public.order_events enable row level security;
create policy "order_events: kuona kama order" on public.order_events
  for select to authenticated using (
    exists (select 1 from public.orders o where o.id = order_id and public.can_see_order(o.delivery_type)));

alter table public.order_comments enable row level security;
create policy "order_comments: kuona kama order" on public.order_comments
  for select to authenticated using (
    exists (select 1 from public.orders o where o.id = order_id and public.can_see_order(o.delivery_type)));
create policy "order_comments: kuandika kama unaona order" on public.order_comments
  for insert to authenticated with check (
    user_id = auth.uid()
    and exists (select 1 from public.orders o where o.id = order_id and public.can_see_order(o.delivery_type)));

-- ---------------------------------------------------------------------
-- Hatua za order (zinatumika na app)
-- ---------------------------------------------------------------------
create or replace function public._order_for_worker(p_order_id bigint)
returns public.orders
language plpgsql security definer set search_path = public
as $$
declare
  o public.orders;
  r text := public.current_role_name();
begin
  select * into o from public.orders where id = p_order_id for update;
  if not found then
    raise exception 'Order haipo';
  end if;
  if not (r = 'admin'
          or (r = 'delivery' and o.delivery_type = 'mjini')
          or (r = 'shipping' and o.delivery_type = 'mkoani')) then
    raise exception 'Huna ruhusa ya kushughulikia order hii';
  end if;
  if o.status in ('delivered', 'shipped', 'cancelled') then
    raise exception 'Order hii imeshakamilika';
  end if;
  return o;
end;
$$;

create or replace function public.accept_order(p_order_id bigint)
returns void
language plpgsql security definer set search_path = public
as $$
declare
  o public.orders := public._order_for_worker(p_order_id);
begin
  if o.status <> 'new' then
    raise exception 'Order imeshachukuliwa';
  end if;
  update public.orders set status = 'accepted', assigned_to = auth.uid() where id = o.id;
  insert into public.order_events (order_id, user_id, kind, note)
  values (o.id, auth.uid(), 'accepted', 'Order imechukuliwa');
end;
$$;

create or replace function public.start_delivery(p_order_id bigint)
returns void
language plpgsql security definer set search_path = public
as $$
declare
  o public.orders := public._order_for_worker(p_order_id);
begin
  if o.delivery_type <> 'mjini' or o.status <> 'accepted' then
    raise exception 'Order lazima iwe ya mjini na imechukuliwa';
  end if;
  update public.orders set status = 'on_the_way' where id = o.id;
  insert into public.order_events (order_id, user_id, kind, note)
  values (o.id, auth.uid(), 'on_the_way', 'Mzigo uko njiani');
end;
$$;

create or replace function public.mark_delivered(p_order_id bigint, p_note text default '')
returns void
language plpgsql security definer set search_path = public
as $$
declare
  o public.orders := public._order_for_worker(p_order_id);
begin
  if o.delivery_type <> 'mjini' or o.status not in ('accepted', 'on_the_way') then
    raise exception 'Order lazima iwe ya mjini na imechukuliwa';
  end if;
  update public.orders
     set status = 'delivered', delivered_at = now(), assigned_to = coalesce(assigned_to, auth.uid())
   where id = o.id;
  insert into public.order_events (order_id, user_id, kind, note)
  values (o.id, auth.uid(), 'delivered', coalesce(nullif(p_note, ''), 'Mzigo umefika kwa mteja'));
end;
$$;

-- Inarudisha receipt_token; app kisha inaita Edge Function 'send-receipt-sms'.
create or replace function public.mark_shipped(
  p_order_id bigint,
  p_transporter text,
  p_tracking_no text,
  p_receipt_path text
)
returns text
language plpgsql security definer set search_path = public
as $$
declare
  o public.orders := public._order_for_worker(p_order_id);
  v_token text := encode(gen_random_bytes(9), 'hex');
begin
  if o.delivery_type <> 'mkoani' then
    raise exception 'Order hii si ya mikoani';
  end if;
  if coalesce(p_receipt_path, '') = '' then
    raise exception 'Ambatisha risiti ya mzigo';
  end if;
  if p_receipt_path not like o.id || '/%' then
    raise exception 'Risiti si ya order hii';
  end if;
  update public.orders
     set status = 'shipped', shipped_at = now(),
         transporter = p_transporter, tracking_no = p_tracking_no,
         receipt_path = p_receipt_path, receipt_token = v_token,
         sms_status = 'pending', sms_error = null,
         assigned_to = coalesce(assigned_to, auth.uid())
   where id = o.id;
  insert into public.order_events (order_id, user_id, kind, note)
  values (o.id, auth.uid(), 'shipped',
          'Mzigo umetumwa kupitia ' || coalesce(p_transporter, '-') ||
          coalesce(' (namba ' || nullif(p_tracking_no, '') || ')', ''));
  return v_token;
end;
$$;

create or replace function public.cancel_order(p_order_id bigint, p_reason text default '')
returns void
language plpgsql security definer set search_path = public
as $$
begin
  if not public.is_admin() then
    raise exception 'Admin tu ndiye anaweza kufuta order';
  end if;
  update public.orders set status = 'cancelled' where id = p_order_id and status not in ('delivered', 'shipped');
  if not found then
    raise exception 'Order haiwezi kufutwa';
  end if;
  insert into public.order_events (order_id, user_id, kind, note)
  values (p_order_id, auth.uid(), 'cancelled', coalesce(nullif(p_reason, ''), 'Order imefutwa'));
end;
$$;

revoke execute on function public._order_for_worker(bigint) from public, anon, authenticated;
revoke execute on function public.accept_order(bigint) from public, anon;
revoke execute on function public.start_delivery(bigint) from public, anon;
revoke execute on function public.mark_delivered(bigint, text) from public, anon;
revoke execute on function public.mark_shipped(bigint, text, text, text) from public, anon;
revoke execute on function public.cancel_order(bigint, text) from public, anon;
grant execute on function public.accept_order(bigint) to authenticated;
grant execute on function public.start_delivery(bigint) to authenticated;
grant execute on function public.mark_delivered(bigint, text) to authenticated;
grant execute on function public.mark_shipped(bigint, text, text, text) to authenticated;
grant execute on function public.cancel_order(bigint, text) to authenticated;

-- =====================================================================
-- Storage: risiti na viambatisho vya chat (buckets binafsi)
-- =====================================================================
insert into storage.buckets (id, name, public) values
  ('receipts', 'receipts', false),
  ('attachments', 'attachments', false)
on conflict (id) do nothing;

create policy "receipts: wanaoona order wanasoma" on storage.objects
  for select to authenticated using (
    bucket_id = 'receipts' and exists (
      select 1 from public.orders o
       where o.id::text = (storage.foldername(name))[1]
         and public.can_see_order(o.delivery_type)));
create policy "receipts: shipping/admin wanapakia" on storage.objects
  for insert to authenticated with check (
    bucket_id = 'receipts' and public.current_role_name() in ('admin', 'shipping'));

create policy "attachments: wote wanasoma" on storage.objects
  for select to authenticated using (bucket_id = 'attachments');
create policy "attachments: unapakia kwenye folda yako" on storage.objects
  for insert to authenticated with check (
    bucket_id = 'attachments' and (storage.foldername(name))[1] = auth.uid()::text);

-- =====================================================================
-- Realtime
-- =====================================================================
alter publication supabase_realtime add table
  public.messages, public.orders, public.order_events, public.order_comments, public.channels;
