# UNO Gacor

UNO Gacor adalah game kartu multiplayer Flutter dengan mode UNO Classic dan Unollele. Backend multiplayer memakai Node.js + Socket.IO. **Server dan tunnel dijalankan langsung dari laptop host**, bukan dari GitHub Actions.

## Menjalankan server di laptop Windows

### Persiapan pertama

1. Install **Node.js 22 atau lebih baru**: https://nodejs.org/
2. Pastikan laptop terhubung ke internet.
3. Ekstrak project ini.
4. Klik dua kali `START_SERVER.bat` dari folder utama project.

Script akan memasang dependency Node.js saat pertama kali dijalankan. Jika `cloudflared` belum ada, script mengunduh executable Windows 64-bit dari rilis resmi Cloudflare ke folder `tools/`.

Setelah server dan tunnel berjalan, terminal akan menampilkan URL seperti `https://....trycloudflare.com`. Masukkan URL tersebut ke kolom **ALAMAT SERVER** di aplikasi UNO Gacor. Bagikan URL yang sama ke semua pemain.

**Jangan tutup jendela START_SERVER.bat selama bermain.** Server, room, dan tunnel berjalan di laptop host. Ketika jendela dihentikan atau laptop mati/terputus internet, pemain lain tidak bisa tersambung. URL Quick Tunnel berubah saat tunnel dibuat ulang.

### Menjalankan server saja (tanpa tunnel)

Buka terminal pada folder project, lalu jalankan:

```powershell
cd server
npm install
npm start
```

Health check: `http://localhost:3000/health`. Untuk bermain melalui jaringan Wi-Fi lokal yang sama, pemain lain dapat memakai alamat IP LAN laptop host dengan port `3000` (pastikan Windows Firewall mengizinkannya). Untuk pemain dari jaringan berbeda, jalankan `START_SERVER.bat` agar tersedia URL tunnel.

### Menjalankan manual lewat terminal

Jika Node.js dan `cloudflared` sudah terpasang dan tersedia di `PATH`:

```powershell
cd server
npm install
npm run start:tunnel
```

Atau set `CLOUDFLARED_PATH` ke lokasi `cloudflared.exe` sebelum menjalankan perintah tersebut.

## GitHub Actions

GitHub Actions **tidak menjalankan server mabar**. Actions hanya digunakan untuk dua hal:

- `Server tests`: menjalankan hanya tes ESM aktif (`game-engine.test.js` dan `socket-server.integration.test.js`), sehingga file tes CommonJS lama yang mungkin tertinggal di repository tidak ikut dijalankan.
- `Build Android APK`: membuat APK Android dan menyediakannya di bagian Artifacts.

Upload isi folder project ini ke root repository GitHub, pastikan `.github/`, `mobile/`, dan `server/` berada langsung di root. Push ke branch `main` atau `master`, atau jalankan workflow secara manual dari tab **Actions**.

## Build Android APK

Buka tab **Actions** → **Build Android APK** → **Run workflow**. Setelah selesai, unduh artifact `uno-gacor-android-apk`. Workflow memakai Flutter 3.50.3, cache Gradle/pub, mirror Maven Central wilayah Asia, unduhan Gradle yang dibatasi paralel, dan retry untuk gangguan jaringan sementara (termasuk HTTP 429).

Aplikasi menyimpan alamat server yang dimasukkan pada layar awal. Semua pemain di room yang sama harus memakai URL server yang sama.

## Struktur project

- `mobile/` — aplikasi Flutter Android.
- `server/` — backend Node.js + Socket.IO dan engine permainan.
- `START_SERVER.bat` — menjalankan server lokal dan Cloudflare Quick Tunnel di laptop Windows.
- `.github/workflows/android-apk.yml` — build APK otomatis.
- `.github/workflows/server-tests.yml` — tes backend otomatis.

## Catatan backend

- Kapasitas room: maksimal 8 pemain.
- Minimal 2 pemain online untuk memulai permainan.
- Kode room acak 6 karakter.
- Pemain yang terputus dapat mencoba masuk kembali selama room masih tersimpan di server.
- Data room/game disimpan di memori; restart server akan menghapus room dan game aktif.
- Endpoint health check: `GET /health`; Socket.IO: `/socket.io`.
- Aplikasi menggunakan WebSocket dan kompatibel dengan Socket.IO 4.x.

## Aturan Unollele yang diterapkan

- Lima elemen: Fire, Water, Grass, Electric, dan Ground.
- Dua salinan kartu angka setiap elemen dari 0 sampai 9.
- Sepuluh kartu Colorless 10.
- Sepuluh efek Dragon: Skip All, Reverse, +2, Reroll 4, Switch Hand, +1 All, Discard, Reset All, Revive, dan Block.
- Pemain yang menghabiskan kartu menjadi spectator; pemain aktif terakhir kalah.
## UI redesign reference

The Flutter UI has been ported to follow the supplied **Redesign UNO Gacor - Final Arcade** HTML artboards.
The reference canvas is `390 x 844`; `ArcadeCanvas` scales that composition uniformly to the device viewport.

- `mobile/lib/arcade_screens.dart` contains the Home, Server Settings, Lobby, Game Table, Card Info, and game-state overlays.
- `mobile/lib/arcade_theme.dart` contains the shared arcade palette and Press Start 2P / VT323 typography.
- `mobile/lib/main.dart` routes the live app through these arcade screens.

The UI is interactive and wired to the existing `GameController`; it is not a static mockup.
