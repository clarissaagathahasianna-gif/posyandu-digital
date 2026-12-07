-- Jalankan sekali di Supabase -> SQL Editor -> New query
-- Tabel catatan kunjungan posyandu/lansia + Row Level Security per kader.
begin;

create table public.kunjungan_posyandu (
  user_id  uuid not null references auth.users(id) on delete cascade,
  id       uuid not null,
  judul    text not null check (char_length(btrim(judul)) between 1 and 20),   -- inisial warga
  isi      text not null check (char_length(btrim(isi)) between 1 and 500),    -- hasil pemeriksaan / tensi
  kategori text not null default 'Lansia'
           check (kategori in ('Ibu Hamil', 'Balita', 'Lansia')),
  tanggal  date not null,
  deleted  boolean not null default false,                                     -- soft delete
  primary key (user_id, id)
);

alter table public.kunjungan_posyandu enable row level security;

revoke all on public.kunjungan_posyandu from public, anon, authenticated;
grant select, insert, update on public.kunjungan_posyandu to authenticated;

create policy kader_baca_milik_sendiri on public.kunjungan_posyandu
  for select to authenticated
  using ((select auth.uid()) = user_id);

create policy kader_tambah_milik_sendiri on public.kunjungan_posyandu
  for insert to authenticated
  with check ((select auth.uid()) = user_id);

create policy kader_ubah_milik_sendiri on public.kunjungan_posyandu
  for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

commit;
