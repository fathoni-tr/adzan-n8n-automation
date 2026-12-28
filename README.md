# Adzan otomatis dengan n8n

<img width="1466" height="593" alt="image" src="https://github.com/user-attachments/assets/c083aeef-6944-46da-a606-aae872485456" />


Putar adzan 5 waktu lewat speaker di homelab Anda. n8n mengambil jadwal sholat sekali sehari dan mengirimnya lewat SSH ke mesin yang tersambung speaker. Mesin itu yang memutar adzan, jadi adzan tetap berbunyi walau n8n mati berhari-hari.

```
n8n (00:05) -> API AlAdhan -> SSH -> mesin speaker -> cek jam tiap menit -> adzan
```

## Yang dibutuhkan

- n8n yang bisa menjangkau mesin speaker lewat SSH
- Mesin Debian, Ubuntu, atau Proxmox dengan systemd, kartu suara, dan speaker

## 1. Pasang di mesin speaker

```bash
sudo apt install -y git
git clone https://github.com/fathoni-tr/adzan-n8n-automation.git
cd adzan-n8n-automation
sudo ./install.sh
```

Di Proxmox, login sebagai root dan jalankan tanpa `sudo`. Suara tes 15 detik akan terdengar di akhir. Kalau tidak ada suara, cari nomor kartu dengan `aplay -l`, lalu ulangi, misalnya:

```bash
sudo DEVICE=plughw:1,0 ./install.sh
```

| Opsi | Contoh | Fungsi |
|---|---|---|
| `DEVICE` | `plughw:1,0` | Memilih output suara |
| `VOLUME` | `80%` | Mengatur volume setiap adzan |
| `DMIX` | `hw:0,0` | Berbagi kartu suara dengan program lain. Menimpa `/etc/asound.conf`, file lama dicadangkan |
| `ADZAN_URL`, `ADZAN_SUBUH_URL` | URL MP3 | Memakai audio sendiri. Kalau audio sudah terpasang, hapus dulu `/opt/adzan/*.wav` |

## 2. Tempel workflow ke n8n

1. Buka [workflow/adzan-speaker.json](workflow/adzan-speaker.json) dan salin seluruh isinya.
2. Di n8n, buat workflow baru, klik kanvas kosong, lalu tekan **Ctrl+V**.
3. Buka node **Kirim ke Speaker** dan buat credential **SSH Private Key**:
   - Host: IP mesin speaker, Port: `22`, Username: `adzan`
   - Private Key: hasil `sudo cat /root/adzan_n8n_key` di mesin speaker

Key ini hanya bisa menjalankan perintah adzan, tidak bisa membuka shell. Tetap jangan dibagikan.

## 3. Isi lokasi

Buka node **Lokasi**. Bawaannya Jakarta. Zona waktu mengikuti koordinat secara otomatis.

| Kolom | Isi |
|---|---|
| `latitude`, `longitude` | Koordinat kota, misalnya dari Google Maps |
| `method` | [Metode hitung](https://aladhan.com/calculation-methods). `20` = Kemenag RI. Kosongkan untuk memilih otomatis sesuai lokasi |
| `school` | Ashar: `0` = Syafi'i, Maliki, Hanbali. `1` = Hanafi |
| `tune` | Koreksi menit, urutannya: Imsak, Subuh, Terbit, Dzuhur, Ashar, Maghrib, Terbenam, Isya, Tengah malam |

**Di Indonesia**, biarkan `tune` bawaan. Tanpa koreksi, hasil API sekitar 2-4 menit lebih awal dari jadwal Kemenag. Dengan koreksi, selisihnya 0-1 menit lebih lambat pada perbandingan untuk Jakarta, Surabaya, dan Makassar (Juni dan Desember 2026).

**Di luar Indonesia**, ganti `method` dan isi `tune` dengan `0,0,0,0,0,0,0,0,0`, lalu cocokkan dengan jadwal masjid setempat.

## 4. Nyalakan

1. Jalankan **Test Bunyi**. Adzan terdengar 15 detik.
2. Jalankan **Setiap 00:05** sekali supaya jadwal langsung terkirim.
3. Aktifkan workflow.

Cek hasilnya di mesin speaker:

```bash
sudo -u adzan adzan status
```

## Perintah lain

```bash
sudo -u adzan adzan stop     # hentikan adzan yang sedang berbunyi
sudo tail /opt/adzan/adzan.log
sudo ./uninstall.sh          # hapus semuanya
```

## Kalau bermasalah

- **Adzan tidak berbunyi:** jalankan `status`. "hari ini" harus berisi jadwal, dan "timer" harus `active`.
- **Jam meleset:** pastikan jam mesin tersinkron dengan `timedatectl`.
- **`Device or resource busy` di log:** kartu suara dipakai program lain. Coba opsi `DMIX`.
- **Mesin mati saat waktu sholat:** adzan itu dilewati, tidak diputar terlambat.
- **n8n mati lama:** jadwal yang tersimpan cukup untuk sekitar 1-2 bulan.

## Sumber

Jadwal dari [AlAdhan API](https://aladhan.com/prayer-times-api). Audio bawaan (Mishary Rashid Alafasy) diunduh dari archive.org saat instalasi dan tidak disertakan di repo ini.

## Lisensi

Kode di repo ini memakai lisensi [MIT](LICENSE). Audio adzan tidak termasuk dalam lisensi ini.
