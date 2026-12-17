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
  created_at timestamptz default now()
);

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
