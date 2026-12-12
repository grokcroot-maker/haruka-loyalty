-- HARUKA TAKOYAKI DIGITAL LOYALTY — Supabase SQL
create extension if not exists pgcrypto;
create table if not exists public.loyalty_customers (
 id uuid primary key default gen_random_uuid(),
 name text not null check (char_length(name) between 1 and 80),
 phone text not null unique,
 card_code text not null unique,
 stamps integer not null default 0 check (stamps between 0 and 10),
 rewards_redeemed integer not null default 0,
 created_at timestamptz not null default now()
);
create table if not exists public.loyalty_activity (
 id bigint generated always as identity primary key,
 customer_id uuid not null references public.loyalty_customers(id),
 activity_type text not null check (activity_type in ('stamp','redeem')),
 detail text not null,
 created_at timestamptz not null default now()
);
create table if not exists public.loyalty_admins (
 user_id uuid primary key references auth.users(id) on delete cascade,
 created_at timestamptz not null default now()
);

alter table public.loyalty_customers enable row level security;
alter table public.loyalty_activity enable row level security;
alter table public.loyalty_admins enable row level security;
-- No direct table access from the browser. All operations go through controlled RPC functions.
revoke all on public.loyalty_customers, public.loyalty_activity, public.loyalty_admins from anon, authenticated;

create or replace function public.register_customer(p_name text,p_phone text)
returns jsonb language plpgsql security definer set search_path=public as $$
declare c public.loyalty_customers; normalized_phone text;
begin
 normalized_phone := regexp_replace(coalesce(p_phone,''),'[^0-9+]','','g');
 if length(regexp_replace(normalized_phone,'[^0-9]','','g')) < 9 then raise exception 'Nomor WhatsApp tidak valid'; end if;
 if length(trim(coalesce(p_name,'')))=0 then raise exception 'Nama wajib diisi'; end if;
 select * into c from public.loyalty_customers where phone=normalized_phone;
 if not found then
   insert into public.loyalty_customers(name,phone,card_code) values(trim(p_name),normalized_phone,'HRK-'||upper(substr(encode(gen_random_bytes(5),'hex'),1,8))) returning * into c;
 end if;
 return jsonb_build_object('name',c.name,'phone',c.phone,'card_code',c.card_code,'stamps',c.stamps,'rewards',c.rewards_redeemed);
end; $$;

create or replace function public.get_loyalty_card(p_card_code text)
returns jsonb language plpgsql security definer set search_path=public as $$
declare c public.loyalty_customers;
begin
 select * into c from public.loyalty_customers where card_code=upper(trim(p_card_code));
 if not found then raise exception 'Kartu tidak ditemukan'; end if;
 return jsonb_build_object('name',c.name,'phone',c.phone,'card_code',c.card_code,'stamps',c.stamps,'rewards',c.rewards_redeemed);
end; $$;

create or replace function public.add_loyalty_stamp(p_card_code text)
returns jsonb language plpgsql security definer set search_path=public as $$
declare c public.loyalty_customers;
begin
 if not exists(select 1 from public.loyalty_admins where user_id=auth.uid()) then raise exception 'Akses admin ditolak'; end if;
 select * into c from public.loyalty_customers where card_code=upper(trim(p_card_code)) for update;
 if not found then raise exception 'Kartu tidak ditemukan'; end if;
 if c.stamps>=10 then raise exception 'Stempel sudah penuh. Tukarkan hadiah terlebih dahulu.'; end if;
 update public.loyalty_customers set stamps=stamps+1 where id=c.id returning * into c;
 insert into public.loyalty_activity(customer_id,activity_type,detail) values(c.id,'stamp','Stempel menjadi '||c.stamps||'/10');
 return jsonb_build_object('message','Stempel berhasil ditambahkan','name',c.name,'stamps',c.stamps);
end; $$;

create or replace function public.redeem_loyalty_reward(p_card_code text)
returns jsonb language plpgsql security definer set search_path=public as $$
declare c public.loyalty_customers;
begin
 if not exists(select 1 from public.loyalty_admins where user_id=auth.uid()) then raise exception 'Akses admin ditolak'; end if;
 select * into c from public.loyalty_customers where card_code=upper(trim(p_card_code)) for update;
 if not found then raise exception 'Kartu tidak ditemukan'; end if;
 if c.stamps<10 then raise exception 'Pelanggan belum mencapai 10 stempel'; end if;
 update public.loyalty_customers set stamps=0,rewards_redeemed=rewards_redeemed+1 where id=c.id returning * into c;
 insert into public.loyalty_activity(customer_id,activity_type,detail) values(c.id,'redeem','Menukar 10 stempel dengan 1 porsi gratis');
 return jsonb_build_object('message','Hadiah berhasil ditukar','name',c.name,'stamps',c.stamps,'rewards',c.rewards_redeemed);
end; $$;

create or replace function public.admin_loyalty_summary()
returns jsonb language plpgsql security definer set search_path=public as $$
declare result jsonb;
begin
 if not exists(select 1 from public.loyalty_admins where user_id=auth.uid()) then raise exception 'Akses admin ditolak'; end if;
 select jsonb_build_object('customers',(select count(*) from public.loyalty_customers),'stamps',(select coalesce(sum(stamps),0) from public.loyalty_customers),'rewards',(select coalesce(sum(rewards_redeemed),0) from public.loyalty_customers)) into result;
 return result;
end; $$;

grant execute on function public.register_customer(text,text) to anon,authenticated;
grant execute on function public.get_loyalty_card(text) to anon,authenticated;
grant execute on function public.add_loyalty_stamp(text) to authenticated;
grant execute on function public.redeem_loyalty_reward(text) to authenticated;
grant execute on function public.admin_loyalty_summary() to authenticated;
