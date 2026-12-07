begin;
-- Preserve existing accounts and orders. Restrict admin membership to the confirmed owner.
delete from public.studio_admins where id <> '3dcab710-94ea-496d-8dbc-fc364ced1aea';
insert into public.studio_admins(id) values ('3dcab710-94ea-496d-8dbc-fc364ced1aea') on conflict do nothing;
revoke all on public.studio_admins from anon, authenticated;
create table if not exists public.studio_quotes(order_id uuid primary key references public.studio_orders(id), amount numeric not null check(amount>0), days integer not null check(days>0), note text not null, state text not null default 'offered' check(state in ('offered','accepted','declined')));
create table if not exists public.studio_messages(id uuid primary key default gen_random_uuid(),order_id uuid not null references public.studio_orders(id),sender uuid not null references auth.users(id),body text not null check(length(body) between 1 and 3000),created_at timestamptz not null default now());
alter table public.studio_quotes enable row level security;
alter table public.studio_messages enable row level security;
revoke all on public.studio_quotes,public.studio_messages from anon,authenticated;
grant select on public.studio_quotes,public.studio_messages to authenticated;
grant insert(order_id,sender,body) on public.studio_messages to authenticated;
drop policy if exists quote_read on public.studio_quotes;
create policy quote_read on public.studio_quotes for select to authenticated using(exists(select 1 from public.studio_orders o where o.id=order_id and (o.owner=auth.uid() or public.studio_is_admin())));
drop policy if exists message_read on public.studio_messages;
create policy message_read on public.studio_messages for select to authenticated using(exists(select 1 from public.studio_orders o where o.id=order_id and (o.owner=auth.uid() or public.studio_is_admin())));
drop policy if exists message_send on public.studio_messages;
create policy message_send on public.studio_messages for insert to authenticated with check(sender=auth.uid() and exists(select 1 from public.studio_orders o where o.id=order_id and (o.owner=auth.uid() or public.studio_is_admin())));
revoke update on public.studio_orders from authenticated;
create or replace function public.studio_offer(oid uuid,price numeric,duration integer,message text) returns void language plpgsql security definer set search_path='' as $$ begin
if not public.studio_is_admin() then raise exception 'Access denied'; end if;
perform 1 from public.studio_orders where id=oid and status='accepted' for update; if not found then raise exception 'Accept order first'; end if;
insert into public.studio_quotes(order_id,amount,days,note) values(oid,price,duration,message) on conflict(order_id) do update set amount=excluded.amount,days=excluded.days,note=excluded.note,state='offered' where studio_quotes.state<>'accepted'; if not found then raise exception 'Already accepted'; end if;
end $$;
create or replace function public.studio_answer(oid uuid,answer text) returns void language plpgsql security definer set search_path='' as $$ begin
if answer not in ('accepted','declined') then raise exception 'Invalid answer'; end if;
perform 1 from public.studio_orders where id=oid and owner=auth.uid() and status='accepted' for update; if not found then raise exception 'Access denied'; end if;
update public.studio_quotes set state=answer where order_id=oid and state='offered'; if not found then raise exception 'No pending quote'; end if;
end $$;
create or replace function public.studio_status(oid uuid,new_status text) returns void language plpgsql security definer set search_path='' as $$ begin
if not public.studio_is_admin() then raise exception 'Access denied'; end if;
perform 1 from public.studio_orders where id=oid for update; if not found then raise exception 'Order not found'; end if;
if new_status in ('in progress','completed') and not exists(select 1 from public.studio_quotes where order_id=oid and state='accepted') then raise exception 'Customer must accept quotation first'; end if;
update public.studio_orders set status=new_status where id=oid;
end $$;
revoke all on function public.studio_offer(uuid,numeric,integer,text),public.studio_answer(uuid,text),public.studio_status(uuid,text) from public,anon;
grant execute on function public.studio_offer(uuid,numeric,integer,text),public.studio_answer(uuid,text),public.studio_status(uuid,text) to authenticated;
-- Prevent direct customer insertion of arbitrary quote/status data; V5 insert policy remains in force.
commit;
