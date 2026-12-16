# Muse Multi — iPad

Aplikasi iPad multi-akun muse.ai: tiap akun punya sesi login sendiri yang
awet, pindah akun tanpa logout. Tema gelap, sidebar akun di kiri.

## Fitur

- Daftar akun: tambah, hapus, ganti nama (tekan lama akun di sidebar).
- Tiap akun memakai `WKWebsiteDataStore(forIdentifier:)` persisten terpisah
  (iOS 17+), jadi cookie/sesi tidak saling mengganggu.
- Indikator akun aktif, tombol muat ulang, tombol buka muse.ai.
- **Proxy per akun** (Pengaturan Akun → Proxy / VPN Per Akun): HTTP CONNECT
  atau SOCKS5, host + port sendiri per akun, diterapkan lewat
  `WKWebsiteDataStore.proxyConfigurations` (iOS 17+).
- **Proxy Server Negara** (v1.1.0): tombol Jepang 🇯🇵 / Kanada 🇨🇦 / USA 🇺🇸 /
  Singapore 🇸🇬 di Pengaturan Akun. Aplikasi mengambil daftar proxy terbaru
  dari Geonode lalu mengetesnya satu per satu dari iPad (preset statis cepat
  mati); ketuk proxy hijau yang hidup untuk memakainya. Daftar cadangan
  tertanam dipakai bila Geonode tidak terjangkau.
- **App icon** (v1.1.0): logo MuseMulti yang sama dengan Android/Desktop.

## Soal VPN

VPN sistem penuh (NetworkExtension) butuh entitlement akun Apple Developer
berbayar, jadi tidak bisa di IPA sideload gratis. Yang ada di aplikasi ini
adalah **proxy per akun di dalam app** — efeknya seperti VPN untuk akun itu
saja (mis. akun A lewat proxy Kanada, akun B langsung). Untuk VPN seluruh
iPad, pakai aplikasi VPN terpisah seperti Proton VPN atau Windscribe.

## Build IPA

IPA dibangun unsigned lewat GitHub Actions (macOS runner):

1. Push folder ini ke repo GitHub.
2. Tab **Actions** → **Build IPA (unsigned)** → **Run workflow**
   (atau push ke `main`).
3. Unduh artifact **MuseMulti-iPad-ipa**, isinya `MuseMulti-iPad.ipa`.

Build lokal (butuh Mac + Xcode): `brew install xcodegen`, lalu
`xcodegen generate` dan buka `MuseMulti.xcodeproj`.

## Pasang di iPad (AltStore / SideStore)

1. Pasang AltStore atau SideStore di iPad (butuh komputer untuk pemasangan
   awal AltServer, atau SideStore dengan pairing file).
2. Buka AltStore/SideStore → **My Apps** → **+** → pilih
   `MuseMulti-iPad.ipa`.
3. Login dengan Apple ID gratis saat diminta; aplikasi terpasang 7 hari.
4. **Refresh tiap 7 hari**: buka AltStore/SideStore sebelum masa berlaku
   habis dan ketuk Refresh (AltStore butuh komputer di Wi-Fi yang sama
   menyalakan AltServer; SideStore bisa refresh di perangkat dengan VPN
   lokalnya). Data akun/sesi tidak hilang saat refresh.
5. Kalau aplikasi kedaluwarsa, pasang ulang IPA yang sama — sesi login
   tetap ada selama aplikasi tidak dihapus.

Syarat: iPadOS 17 atau lebih baru.
