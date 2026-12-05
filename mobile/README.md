# Lapangan Mobile

## Menjalankan aplikasi dan API lokal

Jalankan backend di terminal pertama:

```powershell
cd ..\Server
npm run dev
```

Jalankan aplikasi pada Android Emulator di terminal kedua:

```powershell
cd mobile
flutter pub get
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000/api
```

`10.0.2.2` adalah alamat host komputer dari Android Emulator. Untuk perangkat
fisik, ganti dengan alamat IP komputer pada jaringan lokal. Untuk iOS Simulator,
gunakan URL HTTPS atau konfigurasi pengecualian ATS khusus lingkungan lokal.

Login dan registrasi menggunakan `/api/auth/login` dan `/api/auth/register`.
JWT dan data user disimpan di SharedPreferences, lalu dihapus saat logout.
SharedPreferences tidak mengenkripsi token; gunakan secure storage untuk
deployment produksi. Tombol Google dan X saat ini hanya tampilan; OAuth perlu
konfigurasi provider dan backend tersendiri.
