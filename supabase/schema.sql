-- ==========================================
-- PRELOVE.ID - SCHEMA DATABASE & RLS SUPABASE
-- ==========================================

-- 1. Tabel Profil Pengguna (terhubung ke Supabase Auth)
create table if not exists public.profiles (
  id uuid references auth.users on delete cascade primary key,
  full_name text not null,
  username text unique,
  phone text,
  address text,
  city text,
  avatar_url text,
  role text default 'user' check (role in ('user', 'seller', 'admin')),
  is_verified boolean default false,
  is_blocked boolean default false,
  seller_verification_status text default 'none' check (seller_verification_status in ('none', 'pending', 'approved', 'rejected')),
  seller_store_name text,
  seller_npwp_nik text,
  seller_ktp_url text,
  seller_selfie_url text,
  created_at timestamptz default now()
);

alter table public.profiles add column if not exists is_blocked boolean default false;
alter table public.profiles add column if not exists seller_verification_status text default 'none';
alter table public.profiles add column if not exists seller_store_name text;
alter table public.profiles add column if not exists seller_npwp_nik text;
alter table public.profiles add column if not exists seller_ktp_url text;
alter table public.profiles add column if not exists seller_selfie_url text;

-- 2. Tabel Produk Preloved
create table if not exists public.products (
  id uuid default gen_random_uuid() primary key,
  seller_id uuid references public.profiles(id) on delete cascade not null,
  title text not null,
  description text,
  category text not null,
  condition text not null, -- mis. 'Baru', 'Like New', 'Baik'
  price integer not null check (price > 0),
  is_negotiable boolean default false,
  city text not null,
  image_url text,
  stock integer default 1 check (stock >= 0),
  status text default 'active' check (status in ('active', 'sold', 'inactive')),
  created_at timestamptz default now()
);

-- 3. Tabel Keranjang Belanja
create table if not exists public.cart_items (
  id uuid default gen_random_uuid() primary key,
  user_id uuid references public.profiles(id) on delete cascade not null,
  product_id uuid references public.products(id) on delete cascade not null,
  quantity integer default 1 check (quantity > 0),
  agreed_price integer, -- diisi jika hasil nego disetujui
  created_at timestamptz default now(),
  unique(user_id, product_id)
);

-- 4. Tabel Pesanan
create table if not exists public.orders (
  id uuid default gen_random_uuid() primary key,
  invoice_code text unique not null,
  buyer_id uuid references public.profiles(id) not null,
  seller_id uuid references public.profiles(id) not null,
  product_id uuid references public.products(id) not null,
  subtotal integer not null,
  shipping_cost integer default 0,
  service_fee integer default 0,
  tax_amount integer default 0,
  total_amount integer not null,
  courier text,
  shipping_address text not null,
  tracking_number text,
  status text default 'pending' check (status in ('pending', 'packed', 'shipped', 'completed', 'cancelled')),
  created_at timestamptz default now()
);

-- 5. Tabel Chat & Tawaran Nego
create table if not exists public.chats (
  id uuid default gen_random_uuid() primary key,
  product_id uuid references public.products(id) on delete cascade not null,
  sender_id uuid references public.profiles(id) on delete cascade not null,
  receiver_id uuid references public.profiles(id) on delete cascade not null,
  message text not null,
  offer_price integer, -- diisi jika pesan berupa tawaran nego
  offer_status text check (offer_status in ('pending', 'accepted', 'rejected')),
  created_at timestamptz default now()
);

-- ==========================================
-- HAK AKSES ROLE (GRANT) UNTUK API SUPABASE
-- ==========================================
grant usage on schema public to anon, authenticated;
grant select on public.profiles, public.products to anon;
grant select, insert, update, delete on public.profiles, public.products, public.cart_items, public.orders, public.chats to authenticated;

-- ==========================================
-- AKTIFKAN ROW LEVEL SECURITY (RLS)
-- ==========================================
alter table public.profiles enable row level security;
alter table public.products enable row level security;
alter table public.cart_items enable row level security;
alter table public.orders enable row level security;
alter table public.chats enable row level security;

-- Policy PROFILES
drop policy if exists "Profil bisa dilihat publik" on public.profiles;
create policy "Profil bisa dilihat publik" on public.profiles
  for select using (true);

drop policy if exists "User buat profil sendiri" on public.profiles;
create policy "User buat profil sendiri" on public.profiles
  for insert with check (auth.uid() = id);

drop policy if exists "User ubah profil sendiri" on public.profiles;
create policy "User ubah profil sendiri" on public.profiles
  for update using (auth.uid() = id);

-- Policy PRODUCTS (hanya pemilik produk yang bisa edit/hapus)
drop policy if exists "Produk aktif bisa dilihat semua orang" on public.products;
create policy "Produk aktif bisa dilihat semua orang" on public.products
  for select using (true);

drop policy if exists "User login bisa tambah produk" on public.products;
create policy "User login bisa tambah produk" on public.products
  for insert with check (auth.uid() = seller_id);

drop policy if exists "Penjual edit produk sendiri" on public.products;
create policy "Penjual edit produk sendiri" on public.products
  for update using (auth.uid() = seller_id);

drop policy if exists "Penjual hapus produk sendiri" on public.products;
create policy "Penjual hapus produk sendiri" on public.products
  for delete using (auth.uid() = seller_id);

-- Policy CART_ITEMS (hanya pemilik keranjang)
drop policy if exists "Kelola keranjang sendiri" on public.cart_items;
create policy "Kelola keranjang sendiri" on public.cart_items
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

-- Policy ORDERS (hanya pembeli atau penjual terkait)
drop policy if exists "Lihat pesanan terkait" on public.orders;
create policy "Lihat pesanan terkait" on public.orders
  for select using (auth.uid() = buyer_id or auth.uid() = seller_id);

drop policy if exists "Pembeli buat pesanan" on public.orders;
create policy "Pembeli buat pesanan" on public.orders
  for insert with check (auth.uid() = buyer_id);

drop policy if exists "Pembeli atau penjual update status" on public.orders;
create policy "Pembeli atau penjual update status" on public.orders
  for update using (auth.uid() = buyer_id or auth.uid() = seller_id);

-- Policy CHATS (hanya pengirim atau penerima)
drop policy if exists "Lihat chat sendiri" on public.chats;
create policy "Lihat chat sendiri" on public.chats
  for select using (auth.uid() = sender_id or auth.uid() = receiver_id);

drop policy if exists "Kirim chat sebagai diri sendiri" on public.chats;
create policy "Kirim chat sebagai diri sendiri" on public.chats
  for insert with check (auth.uid() = sender_id);

drop policy if exists "Update status nego oleh penerima" on public.chats;
create policy "Update status nego oleh penerima" on public.chats
  for update using (auth.uid() = sender_id or auth.uid() = receiver_id);

-- ==========================================
-- STORAGE BUCKET & POLICY (product-images)
-- ==========================================
insert into storage.buckets (id, name, public)
values ('product-images', 'product-images', true)
on conflict (id) do nothing;

drop policy if exists "Upload foto oleh user login" on storage.objects;
create policy "Upload foto oleh user login"
on storage.objects for insert to authenticated
with check (bucket_id = 'product-images');

drop policy if exists "Update foto oleh user login" on storage.objects;
create policy "Update foto oleh user login"
on storage.objects for update to authenticated
using (bucket_id = 'product-images');

drop policy if exists "Foto produk bisa dilihat publik" on storage.objects;
create policy "Foto produk bisa dilihat publik"
on storage.objects for select to public
using (bucket_id = 'product-images');

-- ==========================================
-- FUNGSI & POLICY KHUSUS ADMIN
-- ==========================================
create or replace function public.is_admin()
returns boolean
language sql
security definer
stable
as $$
  select exists (
    select 1 from public.profiles
    where id = auth.uid() and role = 'admin'
  );
$$;

drop policy if exists "Admin ubah semua profil" on public.profiles;
create policy "Admin ubah semua profil" on public.profiles
  for update using (public.is_admin());

drop policy if exists "Admin ubah semua produk" on public.products;
create policy "Admin ubah semua produk" on public.products
  for update using (public.is_admin());

drop policy if exists "Admin hapus semua produk" on public.products;
create policy "Admin hapus semua produk" on public.products
  for delete using (public.is_admin());

drop policy if exists "Admin lihat semua pesanan" on public.orders;
create policy "Admin lihat semua pesanan" on public.orders
  for select using (public.is_admin());

-- ==========================================
-- OTOMATISASI STOK & STATUS PRODUK SAAT CHECKOUT
-- ==========================================
create or replace function public.handle_order_product_stock()
returns trigger
language plpgsql
security definer
as $$
begin
  if (tg_op = 'INSERT' and coalesce(new.status, 'pending') <> 'cancelled') then
    update public.products
    set
      stock = greatest(stock - 1, 0),
      status = case when stock - 1 <= 0 then 'sold' else status end
    where id = new.product_id;
  elsif (
    tg_op = 'UPDATE'
    and coalesce(old.status, 'pending') <> 'cancelled'
    and new.status = 'cancelled'
  ) then
    update public.products
    set
      stock = stock + 1,
      status = case when status = 'sold' then 'active' else status end
    where id = new.product_id;
  end if;
  return new;
end;
$$;

drop trigger if exists trg_orders_sync_product_stock on public.orders;
create trigger trg_orders_sync_product_stock
  after insert or update of status on public.orders
  for each row execute function public.handle_order_product_stock();

-- Sinkronisasi satu kali untuk produk yang stoknya sudah 0 atau sudah terjual
update public.products p
set
  stock = 0,
  status = 'sold'
where p.stock <= 0
   or exists (
     select 1 from public.orders o
     where o.product_id = p.id and coalesce(o.status, 'pending') <> 'cancelled'
   );

-- ==========================================
-- TABEL ULASAN & RATING (REVIEWS)
-- ==========================================
create table if not exists public.reviews (
  id uuid default gen_random_uuid() primary key,
  order_id uuid references public.orders(id) on delete cascade unique not null,
  product_id uuid references public.products(id) on delete cascade not null,
  buyer_id uuid references public.profiles(id) on delete cascade not null,
  seller_id uuid references public.profiles(id) on delete cascade not null,
  rating integer not null check (rating >= 1 and rating <= 5),
  comment text,
  created_at timestamptz default now()
);

alter table public.reviews enable row level security;

drop policy if exists "Ulasan bisa dilihat publik" on public.reviews;
create policy "Ulasan bisa dilihat publik" on public.reviews
  for select using (true);

drop policy if exists "Pembeli buat ulasan sendiri" on public.reviews;
create policy "Pembeli buat ulasan sendiri" on public.reviews
  for insert with check (auth.uid() = buyer_id);

drop policy if exists "Pembeli ubah ulasan sendiri" on public.reviews;
create policy "Pembeli ubah ulasan sendiri" on public.reviews
  for update using (auth.uid() = buyer_id);

-- ==========================================
-- TABEL NOTIFIKASI IN-APP
-- ==========================================
create table if not exists public.notifications (
  id uuid default gen_random_uuid() primary key,
  user_id uuid references public.profiles(id) on delete cascade not null,
  title text not null,
  body text not null,
  type text default 'info', -- 'order', 'nego', 'verification', 'wallet', 'info'
  reference_id text,
  is_read boolean default false,
  created_at timestamptz default now()
);

alter table public.notifications enable row level security;

drop policy if exists "Lihat notifikasi sendiri" on public.notifications;
create policy "Lihat notifikasi sendiri" on public.notifications
  for select using (auth.uid() = user_id);

drop policy if exists "Kirim notifikasi oleh user login" on public.notifications;
create policy "Kirim notifikasi oleh user login" on public.notifications
  for insert to authenticated with check (true);

drop policy if exists "Update notifikasi sendiri" on public.notifications;
create policy "Update notifikasi sendiri" on public.notifications
  for update using (auth.uid() = user_id);

drop policy if exists "Hapus notifikasi sendiri" on public.notifications;
create policy "Hapus notifikasi sendiri" on public.notifications
  for delete using (auth.uid() = user_id);

-- ==========================================
-- TABEL REFUND / MUTASI DOMPET CLOUD
-- ==========================================
create table if not exists public.wallet_mutations (
  id uuid default gen_random_uuid() primary key,
  user_id uuid references public.profiles(id) on delete cascade not null,
  title text not null,
  subtitle text not null,
  reference_code text not null,
  amount integer not null check (amount > 0),
  type text not null check (type in ('credit', 'debit')),
  category text not null,
  status_label text not null default 'Berhasil',
  scope text not null default 'user' check (scope in ('user', 'seller')),
  created_at timestamptz default now()
);

alter table public.wallet_mutations enable row level security;

drop policy if exists "Lihat mutasi dompet sendiri" on public.wallet_mutations;
create policy "Lihat mutasi dompet sendiri" on public.wallet_mutations
  for select using (auth.uid() = user_id);

drop policy if exists "Catat mutasi atau refund dompet" on public.wallet_mutations;
create policy "Catat mutasi atau refund dompet" on public.wallet_mutations
  for insert to authenticated with check (true);

-- ==========================================
-- HAPUS AKUN PERMANEN (SELF-SERVICE)
-- ==========================================
create or replace function public.delete_own_account()
returns void
language plpgsql
security definer
as $$
declare
  v_uid uuid := auth.uid();
begin
  if v_uid is null then
    raise exception 'Sesi pengguna tidak ditemukan.';
  end if;
  delete from auth.users where id = v_uid;
end;
$$;
