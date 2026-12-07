begin;
create table if not exists public.studio_notifications(id uuid primary key default gen_random_uuid(), recipient uuid references auth.users(id), order_id uuid references public.studio_orders(id) on delete cascade, title_en text not null,title_ar text not null,body_en text not null,body_ar text not null,created_at timestamptz not null default now());
alter table public.studio_notifications enable row level security;
revoke all on public.studio_notifications from anon,authenticated;
grant select on public.studio_notifications to authenticated;
grant insert(recipient,order_id,title_en,title_ar,body_en,body_ar) on public.studio_notifications to authenticated;
drop policy if exists notification_read on public.studio_notifications;
create policy notification_read on public.studio_notifications for select to authenticated using(recipient=auth.uid() or recipient is null or public.studio_is_admin());
drop policy if exists notification_admin_insert on public.studio_notifications;
create policy notification_admin_insert on public.studio_notifications for insert to authenticated with check(public.studio_is_admin());
create or replace function public.studio_notify_status91() returns trigger language plpgsql security definer set search_path='' as $$ begin
if new.status is distinct from old.status then insert into public.studio_notifications(recipient,order_id,title_en,title_ar,body_en,body_ar) values(new.owner,new.id,'Order updated','تحديث الطلب','Your order status has changed.','تم تحديث حالة طلبك.'); end if; return new; end $$;
drop trigger if exists studio_notify_status91 on public.studio_orders;
create trigger studio_notify_status91 after update on public.studio_orders for each row execute function public.studio_notify_status91();
create or replace function public.studio_notify_quote91() returns trigger language plpgsql security definer set search_path='' as $$ begin
if new.state='offered' then insert into public.studio_notifications(recipient,order_id,title_en,title_ar,body_en,body_ar) select owner,id,'Quotation ready','عرض السعر جاهز','Review your quotation.','راجع عرض السعر الخاص بك.' from public.studio_orders where id=new.order_id; end if; return new; end $$;
drop trigger if exists studio_notify_quote91 on public.studio_quotes;
create trigger studio_notify_quote91 after insert or update on public.studio_quotes for each row execute function public.studio_notify_quote91();
commit;
