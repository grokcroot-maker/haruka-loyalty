-- Jalankan sekali di Supabase SQL Editor setelah aplikasi terhubung.
-- Menghindari pengembalian nomor WhatsApp melalui RPC publik.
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
 return jsonb_build_object('name',c.name,'card_code',c.card_code,'stamps',c.stamps,'rewards',c.rewards_redeemed);
end; $$;

create or replace function public.get_loyalty_card(p_card_code text)
returns jsonb language plpgsql security definer set search_path=public as $$
declare c public.loyalty_customers;
begin
 select * into c from public.loyalty_customers where card_code=upper(trim(p_card_code));
 if not found then raise exception 'Kartu tidak ditemukan'; end if;
 return jsonb_build_object('name',c.name,'card_code',c.card_code,'stamps',c.stamps,'rewards',c.rewards_redeemed);
end; $$;

grant execute on function public.register_customer(text,text) to anon,authenticated;
grant execute on function public.get_loyalty_card(text) to anon,authenticated;
