-- =====================================================================
-- Maboresho ya UX:
--  1. Idempotency: client_id (UUID inayotengenezwa na app) kwenye kila kitu
--     kinachoundwa. Kubonyeza mara mbili au kujaribu tena mtandao ukikatika
--     hakuundi order/ujumbe/maoni mara mbili.
--  2. Picha ndogo (base64, upana 24px) za kuonyesha kwa blur picha ikipakia.
--  3. SMS: hali "sending" ili SMS ya risiti isitumwe (na kulipiwa) mara mbili.
-- =====================================================================

alter table public.orders         add column if not exists client_id uuid unique;
alter table public.messages       add column if not exists client_id uuid unique;
alter table public.order_comments add column if not exists client_id uuid unique;

alter table public.messages add column if not exists attachment_thumb text
  check (attachment_thumb is null or length(attachment_thumb) <= 8000);
alter table public.orders add column if not exists receipt_thumb text
  check (receipt_thumb is null or length(receipt_thumb) <= 8000);

alter table public.orders drop constraint if exists orders_sms_status_check;
alter table public.orders add constraint orders_sms_status_check
  check (sms_status in ('pending', 'sending', 'sent', 'failed'));

-- mark_shipped sasa inapokea picha ndogo ya risiti (hiari).
drop function if exists public.mark_shipped(bigint, text, text, text);

create or replace function public.mark_shipped(
  p_order_id bigint,
  p_transporter text,
  p_tracking_no text,
  p_receipt_path text,
  p_receipt_thumb text default null
)
returns text
language plpgsql security definer set search_path = public
as $$
declare
  o public.orders;
  v_token text := encode(gen_random_bytes(9), 'hex');
begin
  -- Ombi lilelile likirudiwa (double tap / retry) baada ya kufanikiwa,
  -- rudisha token iliyopo badala ya kosa.
  select * into o from public.orders where id = p_order_id;
  if found and o.status = 'shipped' and o.receipt_path = p_receipt_path then
    return o.receipt_token;
  end if;

  o := public._order_for_worker(p_order_id);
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
         receipt_thumb = left(p_receipt_thumb, 8000),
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

revoke execute on function public.mark_shipped(bigint, text, text, text, text) from public, anon;
grant execute on function public.mark_shipped(bigint, text, text, text, text) to authenticated;

-- Order "inasitishwa", haifutwi: inabaki kwenye historia. Maneno sasa yanasema hivyo
-- (neno "futa" linabaki kwa kufuta ujumbe tu).
create or replace function public.cancel_order(p_order_id bigint, p_reason text default '')
returns void
language plpgsql security definer set search_path = public
as $$
begin
  if not public.is_admin() then
    raise exception 'Admin tu ndiye anaweza kusitisha order';
  end if;
  update public.orders set status = 'cancelled' where id = p_order_id and status not in ('delivered', 'shipped');
  if not found then
    raise exception 'Order hii haiwezi kusitishwa';
  end if;
  insert into public.order_events (order_id, user_id, kind, note)
  values (p_order_id, auth.uid(), 'cancelled', coalesce(nullif(p_reason, ''), 'Order imesitishwa'));
end;
$$;
