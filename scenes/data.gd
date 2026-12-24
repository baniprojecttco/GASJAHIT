extends Node
# Semua data statis: bahan, pekerjaan, pelanggan, upgrade, pegawai.

const DIFF = {
	"Mudah": {"capital": 750000, "patience": 1.5, "tolerance": 1.5, "cost": 0.7, "ship": 0.6, "penalty": 0.5, "hints": true},
	"Normal": {"capital": 500000, "patience": 1.0, "tolerance": 1.0, "cost": 1.0, "ship": 1.0, "penalty": 1.0, "hints": true},
	"Hard": {"capital": 300000, "patience": 0.7, "tolerance": 0.75, "cost": 1.35, "ship": 1.25, "penalty": 1.75, "hints": false},
}

# id: [nama, kategori, harga dasar, deskripsi]
const ITEMS = {
	"benang_hitam": ["Benang Hitam", "Benang", 5000, "Benang polyester serbaguna."],
	"benang_putih": ["Benang Putih", "Benang", 5000, "Untuk kemeja dan seragam."],
	"benang_merah": ["Benang Merah", "Benang", 5500, "Warna cerah tidak mudah pudar."],
	"benang_biru": ["Benang Biru", "Benang", 5500, "Cocok untuk denim."],
	"benang_warna": ["Set Benang Warna", "Benang", 18000, "Aneka warna untuk bordir."],
	"benang_khusus": ["Benang Khusus Jeans", "Benang", 12000, "Tebal dan kuat."],
	"katun": ["Kain Katun 1m", "Kain", 28000, "Adem, mudah dijahit."],
	"denim": ["Kain Denim 1m", "Kain", 40000, "Denim tebal."],
	"satin": ["Kain Satin 1m", "Kain", 38000, "Halus mengilap."],
	"wol": ["Kain Wol 1m", "Kain", 65000, "Hangat, untuk jas."],
	"polyester": ["Kain Polyester 1m", "Kain", 24000, "Tidak mudah kusut."],
	"linen": ["Kain Linen 1m", "Kain", 45000, "Serat alami."],
	"jarum": ["Jarum Jahit", "Perlengkapan", 2000, "Satu jarum; bisa patah."],
	"kancing": ["Kancing", "Perlengkapan", 1500, "Kancing 4 lubang."],
	"resleting": ["Resleting", "Perlengkapan", 7000, "Resleting 20 cm."],
	"kapur": ["Kapur Kain", "Perlengkapan", 3000, "Penanda pola."],
	"peniti": ["Peniti", "Perlengkapan", 2500, "Penahan kain."],
	"pola": ["Kertas Pola", "Perlengkapan", 6000, "Untuk pakaian baru."],
	"gunting": ["Gunting Kain Tajam", "Perlengkapan", 65000, "Alat permanen: potong lebih mudah."],
	"meteran": ["Meteran Presisi", "Perlengkapan", 35000, "Alat permanen: ukur lebih mudah."],
	"mesin_listrik": ["Mesin Jahit Listrik", "Mesin", 850000, "Jahit lebih stabil."],
	"mesin_obras": ["Mesin Obras", "Mesin", 950000, "Wajib untuk obras. Level 3."],
	"mesin_bordir": ["Mesin Bordir", "Mesin", 1800000, "Untuk seragam. Level 4."],
	"mesin_manual": ["Mesin Jahit Manual", "Mesin", 350000, "Tetap jalan saat listrik padam."],
	"meja_jahit": ["Meja Jahit", "Perlengkapan Workshop", 220000, "Waktu kerja pegawai -5%."],
	"kursi": ["Kursi Tunggu", "Perlengkapan Workshop", 90000, "Kesabaran pelanggan +5%."],
	"lemari": ["Lemari Kain", "Perlengkapan Workshop", 300000, "Menambah kenyamanan toko."],
	"rak": ["Rak Penyimpanan", "Perlengkapan Workshop", 180000, "Menambah kenyamanan toko."],
	"lampu": ["Lampu Kerja", "Perlengkapan Workshop", 75000, "Toleransi mini-game +5%."],
}
const DURABLE = ["gunting", "meteran", "mesin_listrik", "mesin_obras", "mesin_bordir", "mesin_manual", "meja_jahit", "kursi", "lemari", "rak", "lampu"]

# nama, pengali harga, rating, pengali waktu kirim
const SELLERS = [["Toko Sinar Benang", 1.0, 4.8, 1.0], ["Grosir Tanah Abang", 0.88, 4.3, 1.4], ["Premium Tekstil", 1.18, 4.9, 0.8]]
const REVIEWS = ["Barang sesuai deskripsi.", "Pengiriman aman, penjual ramah.", "Kualitas bagus untuk harganya.", "Kemasan agak penyok, isinya oke."]
const SHIPPING = {"Reguler": [8000, 360], "Express": [18000, 150], "Instant": [35000, 30]}

const LEVELS = ["Penjahit Rumahan", "Toko Jahit Kecil", "Toko Jahit Berkembang", "Tailor Profesional", "Workshop Fashion", "Perusahaan Konveksi"]
# syarat naik ke level 2..6: [pesanan selesai, reputasi, biaya]
const LEVEL_REQ = [[5, 3.0, 300000], [15, 3.5, 900000], [30, 3.8, 2000000], [55, 4.0, 5000000], [90, 4.3, 12000000]]

# id: [nama barang, keluhan, level, upah dasar, kesulitan 1-5, langkah, bahan]
# langkah: periksa, ukur, pola, potong, benang, jahit, kancing, resleting, obras
const JOBS = {
	"tambal_jeans": ["Celana Jeans", "Celana saya robek di bagian lutut, bisa diperbaiki?", 1, 25000, 2, ["periksa", "potong", "benang", "jahit", "periksa"], {"denim": 1, "benang_biru": 1}],
	"pendek": ["Celana Panjang", "Celananya kepanjangan, tolong dipendekkan.", 1, 20000, 1, ["ukur", "potong", "benang", "jahit", "periksa"], {"benang_hitam": 1}],
	"resleting": ["Jaket", "Resletingnya rusak, tidak bisa ditutup.", 1, 25000, 2, ["periksa", "benang", "resleting", "periksa"], {"resleting": 1, "benang_hitam": 1}],
	"kancing": ["Kemeja", "Kancing kemeja saya lepas.", 1, 12000, 1, ["periksa", "benang", "kancing", "periksa"], {"kancing": 3, "benang_putih": 1}],
	"jahitan": ["Rok Sekolah", "Jahitannya lepas di samping.", 1, 15000, 1, ["periksa", "benang", "jahit", "periksa"], {"benang_hitam": 1}],
	"tambal": ["Tas Kain", "Ada lubang, bisa ditambal?", 1, 18000, 1, ["periksa", "potong", "benang", "jahit"], {"katun": 1, "benang_merah": 1}],
	"lengan": ["Baju Batik", "Lengannya sobek dan kepanjangan.", 2, 30000, 2, ["ukur", "potong", "benang", "jahit", "periksa"], {"katun": 1, "benang_hitam": 1}],
	"kecil": ["Gaun", "Gaun ini kebesaran, tolong dikecilkan.", 2, 40000, 3, ["ukur", "potong", "benang", "jahit", "periksa"], {"benang_merah": 1}],
	"besar": ["Celana Kantor", "Sudah sempit, bisa dilonggarkan?", 2, 40000, 3, ["ukur", "potong", "benang", "jahit", "periksa"], {"polyester": 1, "benang_hitam": 1}],
	"kerah": ["Kemeja Kerja", "Kerahnya sudah rusak.", 2, 32000, 3, ["periksa", "potong", "benang", "jahit", "periksa"], {"katun": 1, "benang_putih": 1}],
	"baju_baru": ["Baju Baru", "Tolong buatkan baju dari kain.", 3, 90000, 4, ["ukur", "pola", "potong", "benang", "jahit", "obras", "kancing", "periksa"], {"katun": 2, "pola": 1, "kancing": 5, "benang_putih": 1}],
	"celana_baru": ["Celana Baru", "Saya mau pesan celana baru.", 3, 95000, 4, ["ukur", "pola", "potong", "benang", "jahit", "obras", "resleting", "periksa"], {"denim": 2, "pola": 1, "resleting": 1, "benang_khusus": 1}],
	"custom": ["Gaun Pesanan Khusus", "Saya ingin gaun untuk acara spesial.", 4, 250000, 5, ["ukur", "pola", "potong", "benang", "jahit", "obras", "resleting", "periksa"], {"satin": 3, "pola": 1, "resleting": 1, "benang_merah": 2}],
	"seragam_sekolah": ["Seragam Sekolah (6)", "Pesan enam seragam untuk les kami.", 5, 480000, 4, ["ukur", "pola", "potong", "benang", "jahit", "obras", "kancing", "periksa"], {"katun": 8, "pola": 2, "kancing": 30, "benang_putih": 3}],
	"seragam_kantor": ["Seragam Kantor (8)", "Kontrak seragam karyawan berlogo.", 5, 900000, 5, ["ukur", "pola", "potong", "benang", "jahit", "obras", "kancing", "periksa"], {"polyester": 12, "pola": 2, "kancing": 40, "benang_warna": 2}],
	"grosir": ["Pakaian Grosir (30)", "Produksi 30 kaus seragam perusahaan.", 6, 2200000, 5, ["pola", "potong", "benang", "jahit", "obras", "periksa"], {"katun": 30, "pola": 3, "benang_hitam": 8}],
}
const STEP_NAMES = {"periksa": "Pemeriksaan kain", "ukur": "Pengukuran", "pola": "Membuat pola", "potong": "Pemotongan kain", "benang": "Memasang benang", "jahit": "Proses menjahit", "kancing": "Memasang kancing", "resleting": "Memasang resleting", "obras": "Obras tepi"}

# tipe: pengali budget, pengali kesabaran
const CUSTOMERS = {"Pelajar": [0.85, 1.1], "Pekerja Kantoran": [1.1, 1.0], "Ibu Rumah Tangga": [0.95, 1.2], "Mahasiswa": [0.9, 1.0], "Pengusaha": [1.35, 0.85], "Pelanggan Kaya": [1.7, 0.9], "Pelanggan Biasa": [1.0, 1.0], "Pelanggan Terburu-buru": [1.4, 0.55]}
const NAMES = ["Sari", "Budi", "Dewi", "Agus", "Rina", "Joko", "Putri", "Andi", "Maya", "Rizki", "Lina", "Bayu", "Wati", "Fajar"]

const UPGRADES = {
	"ruang": ["Perbesar Ruangan", 750000, "Ruang lebih luas, +2 kapasitas tunggu.", 2],
	"lantai": ["Ganti Lantai Kayu", 250000, "Kepuasan pelanggan +3.", 1],
	"dinding": ["Cat Dinding Baru", 200000, "Kepuasan pelanggan +3.", 1],
	"interior": ["Dekorasi Interior", 350000, "Kesabaran +10%.", 2],
	"gudang": ["Ruang Gudang", 600000, "Diskon 5% di GASS MART.", 3],
	"ruang_pegawai": ["Ruang Pegawai", 800000, "Pegawai bekerja 15% lebih cepat.", 3],
}

# Level mesin jahit utama: [nama, biaya naik ke level ini, bonus toleransi]
const MACHINE_LV = [["Standar", 0, 0.0], ["Servis Besar", 250000, 0.08], ["Motor Dinamo", 550000, 0.16], ["Presisi Pro", 1000000, 0.25]]

const ROLES = {"Penjahit": 60000, "Kasir": 40000, "Pemotong Kain": 45000, "Petugas Toko": 35000}

# warna kain di mini-game
const FABRIC_COL = {"denim": "3d5a8c", "katun": "efe6d2", "satin": "b0405a", "wol": "6b5a4a", "polyester": "5a6a7a", "linen": "d8c9a3"}
