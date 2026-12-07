DESIGN.md — COURT Mobile App
Dokumen ini menjadi pedoman visual dan tata letak untuk pengembangan UI aplikasi COURT menggunakan Flutter. Gunakan dua gambar referensi yang diberikan:
- Referensi 1 — Grid Guidelines for iOS and Android: acuan margin, gutter, area sistem, dan pembagian ruang layar.
- Referensi 2 — Aplikasi fashion: referensi utama gaya visual, komposisi halaman, kartu, pencarian, kategori, detail, dan navigasi bawah.
Desain harus mengadaptasi pola visual referensi ke konteks pemesanan lapangan olahraga. Jangan menyalin konten fashion seperti produk, hoodie, diskon, atau keranjang belanja.
1. Arah desain
Karakter visual
- Clean, modern, minimalis, dan mudah dipahami.
- Latar utama putih atau off-white.
- Warna aksen utama merah untuk tombol utama, elemen aktif, harga penting, dan status yang perlu diperhatikan.
- Teks berwarna hitam atau abu-abu gelap.
- Gunakan kartu dengan sudut membulat, border tipis, dan bayangan yang sangat halus bila diperlukan.
- Foto lapangan/venue menjadi elemen visual utama pada daftar dan detail.
- Hindari tampilan terlalu ramai, dekorasi berlebihan, gradient yang tidak diperlukan, dan terlalu banyak warna aksen.
Palet warna awal
Token	Warna	Penggunaan
Primary	#E51D35	Tombol utama, tab aktif, aksen
Primary Soft	#FCEBED	Latar chip/tab aktif
Background	#FFFFFF	Latar halaman
Surface	#F7F7F8	Latar input dan section
Text Primary	#171717	Judul dan teks utama
Text Secondary	#777777	Deskripsi dan metadata
Border	#E8E8E8	Garis pembatas
Success	#239B62	Status berhasil/tersedia
Warning	#E49A22	Status menunggu
Error	#D93636	Status gagal/tidak tersedia


Warna dapat disesuaikan saat implementasi, tetapi penggunaannya harus konsisten. Jangan membuat warna baru untuk setiap halaman.
Tipografi
Gunakan satu keluarga font sans-serif yang mudah dibaca. Jika project sudah memiliki font, pertahankan font tersebut.

Skala awal:
- Heading halaman: 22–26 px, semibold/bold.
- Heading section: 16–18 px, semibold.
- Judul kartu: 14–16 px, semibold.
- Body: 14 px, regular.
- Caption/metadata: 12 px, regular.
- Tombol: 14–16 px, semibold.
2. Grid, margin, dan area layar
Gunakan Referensi 1 sebagai pedoman layout. Nilai berikut adalah acuan desain, bukan ukuran layar yang harus dikunci.
Aturan grid
- Layout menggunakan pola stretch.
- Margin horizontal default: 16 px.
- Gutter antar kolom/kartu: 16 px.
- Jaga jarak antarsection secara konsisten, umumnya 20–24 px.
- Konten tidak boleh menempel ke tepi layar.
- Gunakan SafeArea agar konten tidak tertutup status bar, notch, atau system navigation.
- Untuk layar lebar/tablet, gunakan batas lebar konten yang wajar dan jangan sekadar memperbesar semua elemen.
Acuan area sistem dari referensi
Area	iOS	Android
Status bar	54 px	24 px
Area navigasi/header atas pada diagram	96 px	App bar 56 px
Bottom tab/navigation bar	56 px	56 px
Home indicator / system navigation	34 px	48 px
Margin horizontal	16 px	16 px
Gutter	16 px	16 px


Angka pada tabel merupakan acuan dari gambar referensi. Implementasi Flutter harus tetap mengikuti ukuran aktual perangkat dan SafeArea, bukan memaksakan tinggi status bar atau system navigation secara manual.
Grid daftar lapangan
- Pada ponsel, gunakan dua kolom kartu jika lebar konten memungkinkan.
- Setiap kartu memiliki jarak horizontal dan vertikal yang konsisten.
- Foto kartu menggunakan rasio yang seragam, disarankan sekitar 4:3.
- Pada tablet, jumlah kolom dapat bertambah sesuai lebar layar.
- Hindari tinggi kartu yang berbeda-beda akibat teks yang tidak dibatasi.
3. Komponen visual utama
App bar
- Gunakan header sederhana dengan judul atau sapaan.
- Ikon notifikasi boleh digunakan jika fitur tersebut memang tersedia.
- Halaman sekunder seperti Court Detail, Invoice, dan Profile menggunakan tombol kembali.
- Hindari membuat header terlalu tinggi.
Search bar
Mengikuti referensi utama:
- Bentuk kapsul atau rounded rectangle.
- Latar putih atau surface dengan border tipis.
- Ikon pencarian di sisi kiri.
- Placeholder singkat, misalnya “Cari lapangan atau venue...”.
- Tombol filter dapat diletakkan di sisi kanan jika fitur filter tersedia.
- Search harus benar-benar terhubung ke fungsi pencarian, bukan dekorasi.
Chip kategori/filter
Adaptasi kategori fashion menjadi kategori olahraga atau filter lapangan, misalnya:
- Semua
- Futsal
- Badminton
- Basket
- Tenis
Ketentuan:
- Chip aktif memakai Primary Soft dengan teks Primary.
- Chip tidak aktif memakai Surface dengan teks utama.
- Gunakan bentuk rounded/pill.
- Jika kategori berasal dari backend, tampilkan data backend dan jangan hardcode daftar yang tidak tersedia.
Court card
Setiap kartu lapangan dapat menampilkan:
1. Foto lapangan.
2. Nama Court.
3. Nama Venue atau lokasi singkat.
4. Jenis olahraga.
5. Harga per jam.
6. Status ketersediaan jika datanya tersedia.
Aturan:
- Foto menjadi elemen paling dominan.
- Nama Court harus mudah dibaca.
- Harga ditampilkan jelas, misalnya Rp100.000/jam.
- Jangan menampilkan rating, diskon, atau badge promosi jika datanya tidak tersedia.
- Seluruh kartu dapat ditekan untuk membuka Court Detail.
- Gunakan placeholder gambar yang rapi ketika image gagal dimuat.
Tombol
- Tombol utama: latar Primary, teks putih, rounded.
- Tombol sekunder: latar putih/surface dengan border.
- Tombol teks: tanpa latar, digunakan untuk aksi tambahan.
- Tinggi tombol sentuh disarankan minimal 44–48 px.
- Berikan state loading dan disabled ketika proses API berlangsung.
- Aksi penting seperti Confirm Booking harus memiliki label yang jelas.
Bottom navigation
Gunakan navigasi bawah yang sederhana seperti referensi utama. Sesuaikan menu berdasarkan role dan fitur yang benar-benar tersedia.

User
- Home
- Booking/Riwayat
- Profil
Jika project sudah memiliki struktur bottom navigation lain, pertahankan alur dan integrasikan visualnya tanpa membuat tab duplikat.

Owner
- Dashboard
- Venue/Court
- Booking
- Pembayaran
- Profil
Bottom navigation harus:
- Memiliki indikator tab aktif dengan warna Primary atau Primary Soft.
- Menggunakan ikon yang konsisten.
- Memperhitungkan SafeArea bagian bawah.
- Tidak menutupi konten atau tombol penting.
4. Panduan halaman User
4.1 Home
Susunan konten yang disarankan:
1. Header sapaan dan ikon notifikasi (jika tersedia).
2. Search bar dan tombol filter.
3. Banner informasi/promosi hanya jika ada konten yang benar-benar tersedia.
4. Kategori olahraga.
5. Section daftar Court populer/tersedia.
6. Grid Court card.
7. Bottom navigation.
Adaptasi dari referensi:
- Banner fashion diganti banner olahraga atau informasi booking.
- Kategori fashion diganti kategori olahraga.
- Kartu produk diganti Court card.
- Harga produk diganti harga sewa per jam.
Jangan membuat banner promosi palsu atau mengarang data popularitas.
4.2 Court Detail
Susunan:
1. App bar dengan tombol kembali.
2. Foto utama lapangan dengan ukuran dominan.
3. Nama Court dan jenis olahraga.
4. Informasi Venue dan lokasi.
5. Harga per jam.
6. Deskripsi dan fasilitas yang tersedia.
7. Informasi jam operasional/ketersediaan jika tersedia.
8. Tombol Booking Sekarang pada bagian bawah.
Gunakan pola detail dari referensi kedua: gambar besar di bagian atas, informasi inti setelah gambar, dan CTA yang mudah dijangkau di bagian bawah.
4.3 Booking Schedule
- Tampilkan nama Court yang sedang dipesan.
- Pilih tanggal.
- Tampilkan slot jam dalam bentuk chip/grid.
- Bedakan slot tersedia, dipilih, dan sudah dipesan.
- Slot yang sudah dipesan harus disabled dan tidak bisa dipilih.
- Perubahan tanggal harus memuat ulang ketersediaan untuk tanggal tersebut.
- Tampilkan durasi dan ringkasan harga.
- Tombol Confirm Booking berada di area bawah dan tidak menutupi konten.
Gunakan warna status secara konsisten:
- Tersedia: netral atau success soft.
- Dipilih: Primary.
- Sudah dipesan: abu-abu dan disabled.
4.4 Payment Method dan Invoice
Jika alur pembayaran aktif menggunakan pilihan metode pembayaran:
- Tampilkan metode yang memang didukung backend.
- Gunakan pilihan berbentuk list/card dengan ikon dan radio indicator.
- Invoice menampilkan nomor transaksi, Court, Venue, tanggal, jam, durasi, metode, nominal, dan status.
- Nominal harus berasal dari data backend.
- Informasi pembayaran harus jelas dan tidak dipenuhi dekorasi.
Jika alur pembayaran berubah menjadi dummy payment atau metode lain, sesuaikan halaman dengan implementasi aktual. Jangan menampilkan fitur pembayaran yang belum tersedia.
4.5 Payment Status
- Tampilkan status dengan label dan ikon yang mudah dipahami.
- Berikan ringkasan transaksi.
- Sediakan tombol kembali ke Home atau melihat Booking sesuai alur aplikasi.
- Jangan mengubah status pembayaran hanya dari tampilan Flutter; status harus mengikuti respons backend.
4.6 Booking History
- Gunakan list/card sederhana.
- Setiap item menampilkan Court, tanggal, jam, total, dan status.
- Gunakan badge status yang konsisten.
- Item dapat ditekan untuk membuka Booking Detail.
- Sediakan empty state ketika belum ada riwayat.
4.7 Profile dan Edit Profile
- Tampilkan informasi akun dengan hierarki jelas.
- Gunakan form sederhana dengan label yang jelas.
- Tombol Simpan berada di posisi yang mudah ditemukan.
- Tampilkan feedback ketika perubahan berhasil atau gagal.
- Logout ditempatkan terpisah dari aksi edit profil.
5. Panduan halaman Owner
5.1 Owner Dashboard
- Tampilkan sapaan dan identitas Venue.
- Gunakan ringkasan dalam beberapa kartu sederhana.
- Contoh informasi: jumlah Court, booking masuk, dan pembayaran menunggu, hanya jika data tersedia.
- Gunakan daftar booking terbaru jika didukung backend.
- Hindari grafik atau angka dummy yang seolah-olah data asli.
5.2 Manage Venue
- Tampilkan informasi Venue dalam section/card.
- Form edit memiliki label, validasi, dan feedback.
- Foto Venue menggunakan rasio konsisten.
- Jam buka dan tutup ditampilkan dengan format yang mudah dibaca.
5.3 Manage Court
- Gunakan Court card/list dengan foto, nama, jenis olahraga, harga, dan status.
- Sediakan aksi Tambah Court.
- Aksi Edit dan perubahan status harus jelas.
- Jangan menampilkan data milik Owner lain.
5.4 Create Court dan Edit Court
- Form dibagi ke kelompok informasi dasar, harga, deskripsi, dan foto.
- Beri petunjuk format input.
- Validasi tampil dekat dengan field terkait.
- Tampilkan preview gambar jika tersedia.
- Tombol Simpan memiliki loading state.
- Jangan mengubah kontrak API hanya untuk menyesuaikan UI.
5.5 Booking Management
- Tampilkan booking yang masuk dalam list.
- Informasi utama: Court, User, tanggal, jam, durasi, total, dan status.
- Sediakan filter status jika endpoint mendukung.
- Booking Detail menampilkan informasi lengkap.
5.6 Payment Verification
Jika verifikasi manual masih menjadi alur aktif:
- Tampilkan informasi booking dan bukti pembayaran.
- Gambar bukti dapat dibuka lebih besar.
- Tombol Terima dan Tolak harus memiliki konfirmasi yang jelas.
- Tampilkan alasan penolakan jika fitur tersebut tersedia.
- Jangan mengubah pembayaran menjadi berhasil hanya karena halaman dibuka.
Jika implementasi pembayaran berubah menjadi dummy payment, sesuaikan halaman Owner dan hapus tampilan verifikasi manual yang tidak lagi digunakan.
6. Responsivitas ponsel dan tablet
Ponsel
- Gunakan margin horizontal 16 px.
- Gunakan dua kolom Court card bila cukup.
- Pertahankan ukuran teks agar tetap terbaca.
- Tombol utama mudah dijangkau.
- Hindari konten horizontal yang terpotong.
Tablet
- Gunakan ruang tambahan untuk memperluas grid menjadi 3 kolom atau lebih sesuai lebar.
- Form dapat menggunakan lebar terbatas agar tidak terlalu melebar.
- Dashboard Owner dapat menggunakan layout beberapa kolom.
- Pertahankan hierarki dan komponen yang sama dengan versi ponsel.
- Jangan membuat desain tablet sekadar memperbesar seluruh elemen ponsel.
Gunakan layout responsif Flutter seperti LayoutBuilder, MediaQuery, dan constraints seperlunya. Hindari menetapkan ukuran seluruh halaman berdasarkan satu ukuran screenshot.
7. State dan feedback UI
Setiap halaman yang mengambil data dari API harus menangani:
- Loading: tampilkan indikator atau skeleton sederhana.
- Success: tampilkan data dari backend.
- Empty: tampilkan pesan dan arahan yang sesuai.
- Error: tampilkan pesan yang mudah dimengerti dan opsi mencoba lagi jika relevan.
- Disabled: tombol/slot tidak dapat digunakan ketika syarat belum terpenuhi.
- Submitting: cegah pengguna mengirim aksi yang sama berulang kali.
Jangan menampilkan data contoh sebagai data asli. Jika dummy data memang diperlukan untuk pengembangan, tandai dengan jelas dan jangan mencampurnya dengan data produksi.
8. Prinsip implementasi Flutter
1. Periksa struktur project dan widget yang sudah ada sebelum mengubah UI.
2. Pertahankan API, model, autentikasi, role, dan alur bisnis yang sudah berjalan.
3. Jangan membuat halaman duplikat jika halaman dengan fungsi sama sudah tersedia.
4. Gunakan reusable widget untuk Court card, search bar, chip, status badge, dan tombol.
5. Pisahkan komponen visual dari logika komunikasi API.
6. Gunakan satu sumber warna, ukuran teks, radius, dan spacing agar konsisten.
7. Jangan mengubah backend atau database hanya untuk kebutuhan visual.
8. Jangan menghapus file atau dependency tanpa memeriksa penggunaannya.
9. Jangan menambahkan package baru jika Flutter bawaan sudah cukup.
10. Jangan melakukan commit, push, merge, atau pindah branch.
9. Batasan dan prioritas
Prioritas 1 — Fondasi visual
- Terapkan warna, tipografi, spacing, radius, dan SafeArea.
- Pastikan layout mengikuti margin 16 px dan gutter 16 px.
- Pastikan tampilan konsisten pada ponsel.
Prioritas 2 — Halaman inti User
- Home.
- Court Detail.
- Booking Schedule.
- Invoice/Payment.
- Booking History.
- Profile.
Prioritas 3 — Halaman Owner
- Dashboard.
- Manage Venue/Court.
- Booking Management.
- Payment Verification atau halaman pembayaran sesuai alur aktif.
- Owner Profile.
Prioritas 4 — Responsivitas dan penyempurnaan
- Tablet layout.
- Loading, empty, error, dan success state.
- Pemeriksaan overflow.
- Konsistensi navigasi dan interaksi.
10. Kriteria penerimaan desain
Desain dianggap sesuai apabila:
- [ ] Tampilan mengadopsi karakter visual referensi utama: clean, putih, aksen merah, rounded card, dan navigasi bawah.
- [ ] Referensi grid diterapkan dengan margin horizontal 16 px dan gutter 16 px sebagai acuan.
- [ ] Area status bar dan system navigation tidak tertutup konten.
- [ ] Home menampilkan pencarian, kategori/filter, dan daftar Court dengan hierarki yang jelas.
- [ ] Court Detail menampilkan foto, informasi lapangan, harga, dan CTA booking.
- [ ] Slot booking membedakan pilihan, ketersediaan, dan slot yang sudah dipesan.
- [ ] Halaman User dan Owner memiliki navigasi sesuai role.
- [ ] Seluruh halaman memiliki loading, error, dan empty state jika mengambil data.
- [ ] Tampilan tidak overflow pada ukuran ponsel yang berbeda.
- [ ] Layout tablet memanfaatkan ruang lebih luas tanpa merusak hierarki visual.
- [ ] Tidak ada perubahan backend/database yang dilakukan hanya untuk mempercantik UI.
- [ ] Tidak ada fitur atau data palsu yang ditampilkan seolah-olah sudah tersedia.
Hasil yang diharapkan: aplikasi COURT memiliki tampilan mobile yang konsisten dan modern dengan pola visual dari referensi utama, menggunakan aturan grid dari referensi pertama, serta tetap mempertahankan alur bisnis booking yang sudah berjalan.