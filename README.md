# GASS JAHIT - Tailor Shop Simulator

Simulator usaha jahit untuk Godot 4.3+ (GDScript). Semua model, UI, dan suara dibuat lewat kode.

> Status v0.3: diuji headless di Godot 4.3 (uji otomatis lolos) dan dirender sungguhan untuk screenshot. Belum diuji di Android/Web asli.

## Menjalankan
1. Pasang Godot 4.3 atau lebih baru (versi standar).
2. Clone repo, lalu di Godot pilih Import dan buka `project.godot`.
3. Tekan F5.

Uji otomatis (menimpa data simpanan lokal):

    godot --headless --path . --import
    godot --headless --path . res://tests/smoke.tscn

## Cara main
Buka Toko, pilih pesanan di panel kiri, Terima, Kerjakan tiap langkah, lihat laporan, pilih harga.
Belanja bahan di GASS MART. Peralatan toko bisa diklik.

## Struktur
- `scripts/data.gd` data bahan, pekerjaan, pelanggan, upgrade
- `scripts/game.gd` waktu, tiket, ekonomi, stok, pengiriman, pegawai, simpan/muat
- `scripts/fp_minigame.gd` mini-game 3D first-person
- `scripts/shop.gd` toko 3D
- `scripts/main.gd` HUD dan panel

## Upload ke GitHub
Buat repository kosong di GitHub, lalu di folder proyek:

    git init -b main
    git add .
    git commit -m "GASS JAHIT v0.1"
    git remote add origin https://github.com/USERNAME/NAMA-REPO.git
    git push -u origin main

Pastikan folder tersembunyi `.github` ikut terupload.

## GitHub Pages
1. Di repo: Settings > Pages > Source: **GitHub Actions**.
2. Buka tab Actions, jalankan "Uji dan deploy Web" (atau push lagi).
3. Setelah hijau, buka `https://USERNAME.github.io/NAMA-REPO/` dan coba mainkan.

Export Web memakai path relatif, jadi nama repo tidak perlu diatur. Thread dimatikan agar berjalan di Pages.
Export manual: Project > Export > Web, simpan ke `export/web/index.html`.

## Android (APK / AAB)
1. Pasang OpenJDK 17 dan Android SDK (lewat Android Studio).
2. Godot: Editor > Manage Export Templates > Download.
3. Editor Settings > Export > Android: isi path Java SDK dan Android SDK.
4. Ganti `com.example.gassjahit` dengan package name milikmu di preset Android.
5. APK uji: Project > Export > Android > Export Project (debug).
6. Untuk Play Store: Project > Install Android Build Template, aktifkan Use Gradle Build,
   pilih Export Format AAB, buat keystore rilis:

       keytool -genkeypair -v -keystore rilis.keystore -alias gassjahit -keyalg RSA -keysize 2048 -validity 10000

   Isi keystore rilis di preset, lalu export tanpa debug. Jangan commit keystore atau password.
7. Ikon: ganti di Project Settings dan preset (launcher icon 192 px).

## Kontrol
- Klik lantai atau peralatan untuk berjalan; WASD/panah juga bisa. Klik peralatan membuka panelnya.
- Mini-game first-person 3D: mouse/sentuh. Mesin jahit: atur pedal di kanan, geser kain; keyboard A/D, W/Spasi, S.

## Aset
Tekstur, ikon, logo, musik, dan efek suara dibuat lewat `tools/gen_assets.py` (hasilnya sudah ada di `assets/`). Font: Poppins (SIL OFL).
UI memakai `scripts/ui_kit.gd` (tema, tombol, panel kertas).

## Catatan jujur
- Semua model dibuat dari bentuk dasar low-poly lewat kode (bukan model Blender), tiap karakter, mesin, perabot, dan produk punya desain sendiri.
- Foto produk GASS MART dirender dari model 3D saat game mulai.
- Variasi warna/ukuran produk hanya kosmetik.
- Keseimbangan harga dan waktu belum diuji lewat permainan panjang.
- Belum diuji di Android dan Web (CI Web ada di .github/workflows).
- Suara disintesis, belum ada musik.


## Catatan v0.4
- Karakter (pelanggan, pegawai, pemain) memakai pathfinding grid (AStarGrid2D) dan tidak menembus meja/lemari/kasir; WASD meluncur di sisi benda.
- Mesin jahit manual (dan listrik di Mudah/Normal) ada dari awal. Mesin hanya bisa rusak setelah hari ke-2 dan saat uang cukup untuk servis. Mesin utama bisa di-upgrade (Menu Upgrade, 4 level). Mesin obras/bordir jadi hadiah naik level 3/4.
- Pesanan baru: "Kerjakan Sekarang", "Kerjakan Besok" (pelanggan pulang dan kembali besok pagi), atau tunda pesanan yang sudah diterima.
- Mini-game first-person otomatis fullscreen; setelah selesai muncul hasil (persen, grade, +reputasi) lalu kembali ke toko isometrik.
- Grafis dibuat lebih hangat dan redup (tekstur, lampu, palet UI).
- Belum diuji: export Android/Web, performa di perangkat asli, keseimbangan ekonomi jangka panjang. Ukuran aset sekitar 4 MB (bukan 100 MB).
