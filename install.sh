#!/usr/bin/env bash
# Jalankan sebagai root di mesin Debian/Ubuntu/Proxmox yang tersambung speaker.
# Opsi (semua boleh kosong), contoh: DEVICE=plughw:1,0 VOLUME=80% ./install.sh
#   DEVICE  output ALSA, lihat `aplay -l` (default: "default")
#   VOLUME  volume tiap adzan, mis. 80% (default: tidak diubah)
#   DMIX    mis. hw:0,0: tulis /etc/asound.conf supaya kartu suara bisa dipakai bersama
#   ADZAN_URL, ADZAN_SUBUH_URL  ganti audio dengan MP3 lain
set -euo pipefail
cd "$(dirname "$0")"
[ "$(id -u)" = 0 ] || { echo "Jalankan sebagai root (sudo)."; exit 1; }

DIR=/opt/adzan
KEY=/root/adzan_n8n_key
ADZAN_URL="${ADZAN_URL:-https://archive.org/download/AdzanMisyariRasyid/Adzan-Misyari-Rasyid.mp3}"
ADZAN_SUBUH_URL="${ADZAN_SUBUH_URL:-https://archive.org/download/azan-maghrib/ADZAN%20SUBUH%20MERDU%20%20Syaikh%20Mishari%20Rasyid%20AlAfasy%20%281%29.mp3}"

echo "== 1. Paket dan kartu suara =="
apt-get update -qq
apt-get install -y -qq mpg123 alsa-utils curl util-linux procps tzdata openssh-server >/dev/null
if ! aplay -l 2>/dev/null | grep '^card'; then
  echo "Tidak ada kartu suara di mesin ini. Kalau di-passthrough ke VM, install di VM itu."
  exit 1
fi

if [ -n "${DMIX:-}" ]; then
  [[ "$DMIX" =~ ^hw:([0-9]+),[0-9]+$ ]] || { echo "DMIX harus seperti hw:0,0"; exit 1; }
  [ -f /etc/asound.conf ] && cp /etc/asound.conf "/etc/asound.conf.bak.$(date +%s)"
  cat > /etc/asound.conf <<ASOUND
# adzan-dmix
pcm.dmixed {
  type dmix
  ipc_key 5978
  ipc_key_add_uid false
  ipc_perm 0666
  slave {
    pcm "$DMIX"
    rate 48000
    period_size 1024
    buffer_size 8192
  }
}
pcm.!default {
  type plug
  slave.pcm "dmixed"
}
ctl.!default {
  type hw
  card ${BASH_REMATCH[1]}
}
ASOUND
fi

echo "== 2. User dan audio =="
id adzan >/dev/null 2>&1 || useradd -m -s /bin/bash adzan
usermod -aG audio adzan
mkdir -p "$DIR"
get(){ # nama url; MP3 dikonversi ke WAV karena mpg123 langsung ke ALSA bisa senyap
  [ -s "$DIR/$1.wav" ] && return
  curl -fL --retry 3 -o "$DIR/$1.mp3" "$2"
  mpg123 -q -r 48000 -w "$DIR/$1.tmp" "$DIR/$1.mp3"
  mv "$DIR/$1.tmp" "$DIR/$1.wav"; rm "$DIR/$1.mp3"
}
get adzan "$ADZAN_URL"
get adzan_subuh "$ADZAN_SUBUH_URL"
[ -z "${VOLUME:-}" ] || echo "$VOLUME" > "$DIR/volume"
[ -z "${DEVICE:-}" ] || echo "$DEVICE" > "$DIR/device"
touch "$DIR/adzan.log" "$DIR/jadwal.txt"
chown -R adzan:adzan "$DIR"

echo "== 3. Program dan timer =="
install -m 755 bin/adzan bin/adzan-tick /usr/local/bin/
install -m 644 systemd/adzan-tick.service systemd/adzan-tick.timer /etc/systemd/system/
systemctl daemon-reload
systemctl enable --now adzan-tick.timer

echo "== 4. SSH key untuk n8n (hanya bisa menjalankan perintah adzan) =="
[ -f "$KEY" ] || ssh-keygen -q -t rsa -b 4096 -m PEM -N '' -C n8n-adzan -f "$KEY"
install -d -m 700 -o adzan -g adzan /home/adzan/.ssh
echo "restrict,command=\"/usr/local/bin/adzan\" $(cat "$KEY.pub")" > /home/adzan/.ssh/authorized_keys
chown adzan:adzan /home/adzan/.ssh/authorized_keys
chmod 600 /home/adzan/.ssh/authorized_keys

echo "== 5. Tes suara 15 detik =="
su - adzan -c '/usr/local/bin/adzan test'
sleep 16
tail -5 "$DIR/adzan.log"

echo
echo "SELESAI. Isi credential SSH di n8n:"
echo "  Host: $(hostname -I | awk '{print $1}')   Port: 22   Username: adzan"
echo "  Private key: jalankan  cat $KEY"
echo "Tidak ada suara? Lihat aplay -l, lalu ulangi, mis.: DEVICE=plughw:1,0 ./install.sh"
