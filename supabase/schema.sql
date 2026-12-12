-- DonOrg CMS v1 — запускать в Supabase SQL Editor от владельца проекта.
create extension if not exists pgcrypto;

create table if not exists public.profiles (
  user_id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null default '',
  role text not null default 'editor' check (role in ('admin','editor','viewer')),
  created_at timestamptz not null default now()
);

create table if not exists public.posts (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  category text not null default 'Новости',
  excerpt text not null default '',
  body text not null default '',
  image_path text,
  status text not null default 'draft' check (status in ('draft','published')),
  published_at timestamptz,
  created_by uuid references auth.users(id),
  updated_by uuid references auth.users(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.site_content (
  key text primary key,
  label text not null,
  value text not null default '',
  updated_by uuid references auth.users(id),
  updated_at timestamptz not null default now()
);

create or replace function public.current_user_role()
returns text language sql stable security definer set search_path = public
as $$ select role from public.profiles where user_id = auth.uid() $$;

create or replace function public.is_editor()
returns boolean language sql stable security definer set search_path = public
as $$ select coalesce(public.current_user_role() in ('admin','editor'), false) $$;

create or replace function public.is_admin()
returns boolean language sql stable security definer set search_path = public
as $$ select coalesce(public.current_user_role() = 'admin', false) $$;

alter table public.profiles enable row level security;
alter table public.posts enable row level security;
alter table public.site_content enable row level security;

-- Профили: каждый видит свой профиль; администратор видит и меняет все роли.
drop policy if exists "profiles read self or admin" on public.profiles;
create policy "profiles read self or admin" on public.profiles for select to authenticated using (user_id = auth.uid() or public.is_admin());
drop policy if exists "profiles admin manage" on public.profiles;
create policy "profiles admin manage" on public.profiles for all to authenticated using (public.is_admin()) with check (public.is_admin());

-- Публикации: опубликованные доступны всем; редакторы управляют контентом.
drop policy if exists "published posts public read" on public.posts;
create policy "published posts public read" on public.posts for select to anon, authenticated using (status = 'published' or public.is_editor());
drop policy if exists "editors manage posts" on public.posts;
create policy "editors manage posts" on public.posts for all to authenticated using (public.is_editor()) with check (public.is_editor());

-- Тексты страниц: публичное чтение, редактирование редакторами.
drop policy if exists "site content public read" on public.site_content;
create policy "site content public read" on public.site_content for select to anon, authenticated using (true);
drop policy if exists "editors manage site content" on public.site_content;
create policy "editors manage site content" on public.site_content for all to authenticated using (public.is_editor()) with check (public.is_editor());

-- Storage bucket for public images used in posts.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('donorg-media','donorg-media',true,5242880,array['image/jpeg','image/png','image/webp'])
on conflict (id) do nothing;
drop policy if exists "public read DonOrg media" on storage.objects;
create policy "public read DonOrg media" on storage.objects for select to anon, authenticated using (bucket_id = 'donorg-media');
drop policy if exists "editors upload DonOrg media" on storage.objects;
create policy "editors upload DonOrg media" on storage.objects for insert to authenticated with check (bucket_id = 'donorg-media' and public.is_editor());
drop policy if exists "editors update DonOrg media" on storage.objects;
create policy "editors update DonOrg media" on storage.objects for update to authenticated using (bucket_id = 'donorg-media' and public.is_editor()) with check (bucket_id = 'donorg-media' and public.is_editor());
drop policy if exists "admins delete DonOrg media" on storage.objects;
create policy "admins delete DonOrg media" on storage.objects for delete to authenticated using (bucket_id = 'donorg-media' and public.is_admin());

-- Начальные редактируемые тексты сайта.
insert into public.site_content(key,label,value) values
('about_heading','Заголовок блока «О нас»','Организация начинается с дела.'),
('about_text','Текст блока «О нас»','Мы общественная организация, объединяющая людей, готовых развиваться и приносить практическую пользу обществу.'),
('activity_intro','Вступление к публичной деятельности','В этом разделе размещаются сведения о публичных инициативах DonOrg, проведённых мероприятиях и достигнутых результатах.'),
('hero_subtitle','Подзаголовок главного экрана','DonOrg — рабочее название общественной инициативы, объединяющей людей для взаимопомощи, полезных дел и развития местных сообществ.')
on conflict (key) do nothing;
