-- Supabase > SQL Editor এ পুরোটা পেস্ট করে Run দিন

create table profiles(id uuid primary key references auth.users on delete cascade, email text, approved boolean not null default false, is_owner boolean not null default false, created_at timestamptz default now());
create table committee(id uuid primary key default gen_random_uuid(), sort int default 0, role text not null, name text default '', photo text default '');
create table publications(id uuid primary key default gen_random_uuid(), title text not null, category text default '', description text default '', url text default '', created_at timestamptz default now());

-- নতুন অ্যাকাউন্ট খুললে অটো প্রোফাইল তৈরি হয় (approved = false)
create function handle_new_user() returns trigger language plpgsql security definer set search_path=public as $$
begin insert into profiles(id,email) values(new.id,new.email); return new; end $$;
create trigger on_auth_user_created after insert on auth.users for each row execute function handle_new_user();

create function am_approved() returns boolean language sql security definer stable set search_path=public as $$
select coalesce((select approved from profiles where id=auth.uid()),false) $$;
create function am_owner() returns boolean language sql security definer stable set search_path=public as $$
select coalesce((select approved and is_owner from profiles where id=auth.uid()),false) $$;

alter table profiles enable row level security;
alter table committee enable row level security;
alter table publications enable row level security;

-- প্রোফাইল: নিজেরটা দেখা যায়, মালিক সবগুলো দেখতে ও অনুমোদন দিতে পারেন
create policy "profiles read" on profiles for select using (id=auth.uid() or am_owner());
create policy "profiles owner update" on profiles for update using (am_owner()) with check (am_owner());

-- কমিটি ও প্রকাশনা: সবাই দেখতে পারে, শুধু অনুমোদিতরা বদলাতে পারে
create policy "committee read" on committee for select using (true);
create policy "committee write" on committee for all using (am_approved()) with check (am_approved());
create policy "pubs read" on publications for select using (true);
create policy "pubs write" on publications for all using (am_approved()) with check (am_approved());
