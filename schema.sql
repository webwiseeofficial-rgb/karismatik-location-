-- Karismatik Location : à coller dans Supabase > SQL Editor > Run
create extension if not exists pgcrypto;

create table if not exists public.cars(
  id uuid primary key default gen_random_uuid(),
  name text not null, year text, meta text,
  price_1 int not null, price_2 int not null, price_3 int not null,
  colors jsonb not null default '[]',
  active boolean not null default true,
  sort int not null default 0,
  created_at timestamptz not null default now());

create table if not exists public.events(
  id bigint generated always as identity primary key,
  type text not null check (type in ('visit','whatsapp','call')),
  session_id text, device text, referrer text, car_name text, color text, source text,
  created_at timestamptz not null default now());
create index if not exists events_created_idx on public.events(created_at desc);

alter table public.cars enable row level security;
alter table public.events enable row level security;

create policy "cars_public_read" on public.cars for select to anon using (active);
create policy "cars_admin_all" on public.cars for all to authenticated using (true) with check (true);
create policy "events_insert" on public.events for insert to anon, authenticated
  with check (type in ('visit','whatsapp','call') and length(coalesce(car_name,''))<100 and length(coalesce(source,''))<60 and length(coalesce(referrer,''))<100);
create policy "events_admin_read" on public.events for select to authenticated using (true);

-- Photos des voitures (lecture publique, écriture réservée à l'admin)
insert into storage.buckets (id,name,public) values ('car-images','car-images',true) on conflict (id) do nothing;
create policy "car_images_read" on storage.objects for select using (bucket_id='car-images');
create policy "car_images_ins" on storage.objects for insert to authenticated with check (bucket_id='car-images');
create policy "car_images_upd" on storage.objects for update to authenticated using (bucket_id='car-images');
create policy "car_images_del" on storage.objects for delete to authenticated using (bucket_id='car-images');

-- Statistiques du tableau de bord (réservé aux utilisateurs connectés)
create or replace function public.dashboard_stats(p_days int default 30)
returns jsonb language plpgsql security definer set search_path=public as $$
declare since timestamptz := now() - make_interval(days => p_days);
begin
  if auth.uid() is null then raise exception 'Non autorisé'; end if;
  return jsonb_build_object(
    'visitors',(select count(distinct session_id) from events where type='visit' and created_at>=since),
    'pageviews',(select count(*) from events where type='visit' and created_at>=since),
    'whatsapp',(select count(*) from events where type='whatsapp' and created_at>=since),
    'calls',(select count(*) from events where type='call' and created_at>=since),
    'by_day',(select coalesce(jsonb_agg(x order by x.day),'[]') from (select to_char(created_at at time zone 'Africa/Algiers','YYYY-MM-DD') as day,
        count(distinct session_id) filter (where type='visit') as visitors, count(*) filter (where type='whatsapp') as whatsapp
        from events where created_at>=since group by 1) x),
    'by_car',(select coalesce(jsonb_agg(x order by x.n desc),'[]') from (select coalesce(car_name,'Sans voiture précise') as label, count(*) as n from events where type='whatsapp' and created_at>=since group by 1) x),
    'by_source',(select coalesce(jsonb_agg(x order by x.n desc),'[]') from (select coalesce(source,'Autre') as label, count(*) as n from events where type='whatsapp' and created_at>=since group by 1) x),
    'by_device',(select coalesce(jsonb_agg(x order by x.n desc),'[]') from (select coalesce(device,'?') as label, count(distinct session_id) as n from events where type='visit' and created_at>=since group by 1) x),
    'by_referrer',(select coalesce(jsonb_agg(x order by x.n desc),'[]') from (select coalesce(referrer,'Direct') as label, count(distinct session_id) as n from events where type='visit' and created_at>=since group by 1) x));
end $$;
revoke all on function public.dashboard_stats(int) from public, anon;
grant execute on function public.dashboard_stats(int) to authenticated;

-- Vos 4 voitures actuelles
insert into public.cars(name,year,meta,price_1,price_2,price_3,colors,sort) values
('ROEWE i5','2026','2026',11000,10000,9000,'[{"name":"Gris","hex":"#8b8f96","image_url":"assets/roewe-i5-gris.jpg"},{"name":"Blanc","hex":"#f2f2f2","image_url":"assets/roewe-i5-blanc.jpg"}]',10),
('LIVAN','2026','2026',11000,10000,9000,'[{"name":"Gris","hex":"#8b8f96","image_url":"assets/livan-gris.jpg"},{"name":"Noir","hex":"#101010","image_url":"assets/livan-noir.jpg"}]',20),
('FIAT TIPO','2025','2025',11000,10000,9000,'[{"name":"Gris","hex":"#8b8f96","image_url":"assets/tipo-gris.jpg"},{"name":"Noir","hex":"#101010","image_url":"assets/tipo-noir.jpg"}]',30),
('RENAULT SYMBOL','2017','2017, 1.6 essence',7500,6500,5500,'[{"name":"Marron","hex":"#6b4f3a","image_url":"assets/symbol-marron.jpg"}]',40);
