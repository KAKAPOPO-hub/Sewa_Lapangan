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
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:5000/api
```

`10.0.2.2` adalah alamat host komputer dari Android Emulator. Untuk perangkat
fisik, ganti dengan alamat IP komputer pada jaringan lokal. Untuk iOS Simulator,
gunakan URL HTTPS atau konfigurasi pengecualian ATS khusus lingkungan lokal.

Login dan registrasi menggunakan `/api/auth/login` dan `/api/auth/register`.
JWT dan data user disimpan di SharedPreferences, lalu dihapus saat logout.
SharedPreferences tidak mengenkripsi token; gunakan secure storage untuk
deployment produksi. Tombol Google dan X saat ini hanya tampilan; OAuth perlu
konfigurasi provider dan backend tersendiri.

Untuk menggunakan Microsoft Dev Tunnel dari aplikasi, pastikan backend berjalan
di port 5000 lalu jalankan:

```powershell
devtunnel user login --github --use-device-code-auth
devtunnel host -p 5000 --allow-anonymous
```

Salin URL `https://<tunnel-id>-5000.asse.devtunnels.ms` yang ditampilkan lalu
jalankan aplikasi dengan:

```powershell
flutter run --dart-define=API_BASE_URL=https://<tunnel-id>-5000.asse.devtunnels.ms/api
```
