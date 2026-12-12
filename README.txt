HARUKA TAKOYAKI DIGITAL LOYALTY — SUPABASE CONNECTED MVP

FILE
- index.html: aplikasi web pelanggan + admin, sudah diisi Supabase Project URL dan Publishable Key.
- haruka-logo.png: logo resmi Haruka Takoyaki.
- schema.sql: skema awal database (sudah dijalankan di project Anda).
- migration-hardening.sql: pembaruan fungsi agar RPC publik tidak mengembalikan nomor WhatsApp.

SEBELUM DEPLOY
1. Di Supabase SQL Editor, jalankan isi migration-hardening.sql satu kali.
2. Pastikan akun admin dibuat di Authentication > Users.
3. Pastikan UID akun admin sudah ada di tabel public.loyalty_admins.
4. Jangan pernah memasukkan sb_secret_* atau service_role key ke file browser.

DEPLOY KE VERCEL (STATIC SITE)
1. Ekstrak ZIP ke folder di komputer.
2. Buka https://vercel.com/ dan login.
3. Pilih Add New > Project. Cara termudah: import folder melalui GitHub. Buat repository baru di GitHub, upload seluruh isi folder ini, lalu import repository itu di Vercel.
4. Framework Preset pilih Other. Build Command kosong, Output Directory gunakan . atau biarkan default static sesuai instruksi Vercel.
5. Deploy. Pastikan index.html dan haruka-logo.png berada di root folder yang sama.
6. Buka URL deployment HTTPS. Uji registrasi pelanggan dan login admin.

CARA UJI
- Daftarkan pelanggan dengan nama dan nomor WhatsApp.
- Simpan QR/kode kartu pelanggan.
- Login Admin memakai email/password Supabase.
- Scan QR atau masukkan kode, lalu berikan stempel.
- Kembali ke kartu pelanggan dan tekan Perbarui kartu untuk melihat jumlah terbaru.
- Uji penukaran setelah 10 stempel.

BATASAN MVP / KEAMANAN
- Pelanggan belum memakai OTP/login sendiri. Kartu dipulihkan pada browser yang sama; simpan QR dengan aman.
- Kode kartu berfungsi seperti token akses kartu. Jangan bagikan QR/kode kepada orang lain.
- Pendaftaran publik belum dilindungi CAPTCHA/rate limit. Untuk pemakaian luas, tambahkan verifikasi OTP WhatsApp/SMS dan perlindungan abuse.
- Kamera QR membutuhkan HTTPS dan izin kamera.
- Sistem belum terhubung ke POS, pembayaran, marketplace, atau WhatsApp API.
