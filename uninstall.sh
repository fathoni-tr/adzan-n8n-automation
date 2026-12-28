#!/usr/bin/env bash
# Hapus semua yang dipasang install.sh. /etc/asound.conf (opsi DMIX) tidak disentuh.
[ "$(id -u)" = 0 ] || { echo "Jalankan sebagai root (sudo)."; exit 1; }
systemctl disable --now adzan-tick.timer
pkill -u adzan
rm -f /etc/systemd/system/adzan-tick.service /etc/systemd/system/adzan-tick.timer
rm -f /usr/local/bin/adzan /usr/local/bin/adzan-tick /root/adzan_n8n_key /root/adzan_n8n_key.pub
systemctl daemon-reload
userdel -r adzan
rm -rf /opt/adzan
echo "Selesai."
