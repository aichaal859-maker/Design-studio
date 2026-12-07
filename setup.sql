-- Run once in Supabase SQL Editor. Separate V5 tables; old data is not migrated.
create table public.studio_admins (id uuid primary key references auth.users(id));
alter table public.studio_admins enable row level security;
create function public.studio_is_admin() returns boolean language sql stable security definer set search_path = '' as $$ select exists(select 1 from public.studio_admins where id=auth.uid()) $$;
revoke all on function public.studio_is_admin() from public;
grant execute on function public.studio_is_admin() to authenticated;
create table public.studio_orders(id uuid primary key default gen_random_uuid(),owner uuid not null references auth.users(id),service int not null check(service between 0 and 11),details text not null check(length(details)<=3000),colors text,budget numeric check(budget>=0),deadline date,attachment text,status text not null default 'pending' check(status in ('pending','accepted','in progress','completed','cancelled')),created_at timestamptz default now());
alter table public.studio_orders enable row level security;
grant select,insert,update on public.studio_orders to authenticated;
create policy orders_read on public.studio_orders for select to authenticated using(owner=auth.uid() or public.studio_is_admin());
create policy orders_create on public.studio_orders for insert to authenticated with check(owner=auth.uid() and status='pending' and (attachment is null or split_part(attachment,'/',1)=auth.uid()::text));
create policy orders_update on public.studio_orders for update to authenticated using(public.studio_is_admin()) with check(public.studio_is_admin());
create table public.studio_reviews(id uuid primary key default gen_random_uuid(),owner uuid not null references auth.users(id),service int not null check(service between 0 and 11),rating int not null check(rating between 1 and 5),comment text not null check(length(comment)<=1000),reply text,unique(owner,service));
alter table public.studio_reviews enable row level security;
grant select on public.studio_reviews to anon,authenticated;
grant insert,update on public.studio_reviews to authenticated;
create policy reviews_read on public.studio_reviews for select to anon,authenticated using(true);
create policy reviews_create on public.studio_reviews for insert to authenticated with check(owner=auth.uid() and reply is null and exists(select 1 from public.studio_orders o where o.owner=auth.uid() and o.service=studio_reviews.service and o.status='completed'));
create policy reviews_update on public.studio_reviews for update to authenticated using(public.studio_is_admin()) with check(public.studio_is_admin());
insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types) values('studio-references','studio-references',false,5242880,array['image/jpeg','image/png','image/webp','application/pdf']);
create policy studio_file_read on storage.objects for select to authenticated using(bucket_id='studio-references' and ((storage.foldername(name))[1]=auth.uid()::text or public.studio_is_admin()));
create policy studio_file_insert on storage.objects for insert to authenticated with check(bucket_id='studio-references' and (storage.foldername(name))[1]=auth.uid()::text);
create policy studio_file_delete on storage.objects for delete to authenticated using(bucket_id='studio-references' and (storage.foldername(name))[1]=auth.uid()::text);
-- After registering your own account, replace YOUR_USER_UUID with your actual Auth user ID and run separately:
-- insert into public.studio_admins(id) values ('YOUR_USER_UUID');
