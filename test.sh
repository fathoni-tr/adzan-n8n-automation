#!/usr/bin/env bash
# Tes logika jadwal tanpa speaker: bash test.sh
set -euo pipefail
cd "$(dirname "$0")"
export ADZAN_DIR="$(mktemp -d)" ADZAN_ZONEINFO="$(mktemp -d)" ADZAN_PLAYER="$PWD/bin/adzan"
trap 'rm -rf "$ADZAN_DIR" "$ADZAN_ZONEINFO"' EXIT
mkdir "$ADZAN_ZONEINFO/Etc"; touch "$ADZAN_ZONEINFO/Etc/UTC"
export TZ=Etc/UTC
ok(){ echo "ok: $1"; }
fail(){ echo "GAGAL: $1"; exit 1; }

today="$(date +%F)"; besok="$(date -d tomorrow +%F)"
SSH_ORIGINAL_COMMAND="cd '/' ; update tz=Etc/UTC $today,04:00,12:00,15:00,18:00,19:00 $besok,04:01,12:01,15:01,18:01,19:01 2020-01-01,04:00,12:00,15:00,18:00,19:00" bin/adzan >/dev/null
[ "$(wc -l < "$ADZAN_DIR/jadwal.txt")" -eq 2 ] || fail "hari lama harus dibuang"; ok "update menyimpan jadwal, membuang hari lama"
[ "$(cat "$ADZAN_DIR/timezone")" = Etc/UTC ] || fail timezone; ok "zona waktu tersimpan"

bin/adzan update "$today,04:30,12:00,15:00,18:00,19:00" >/dev/null
grep -q "^$today 04:30" "$ADZAN_DIR/jadwal.txt" || fail "jadwal baru harus menang"; ok "jadwal baru menimpa yang lama"

if bin/adzan update "tz=../../etc/passwd $today,04:00,12:00,15:00,18:00,19:00" >/dev/null; then fail "tz palsu diterima"; fi; ok "tz tidak dikenal ditolak"
if bin/adzan update "$today,99:00,12:00,15:00,18:00,19:00" >/dev/null; then fail "jam palsu diterima"; fi; ok "jam tidak valid ditolak"
if bin/adzan "rm -rf x" >/dev/null; then fail "perintah asing diterima"; fi; ok "perintah asing ditolak"

# Player palsu: tick harus memutar tepat sekali.
printf '#!/usr/bin/env bash\necho "$1" >> "$ADZAN_DIR/played"\n' > "$ADZAN_DIR/player"; chmod +x "$ADZAN_DIR/player"
export ADZAN_PLAYER="$ADZAN_DIR/player"
[ "$(date +%S)" -lt 50 ] || sleep 11
echo "$(date +%F) 00:00 $(date +%H:%M) 00:00 00:00 00:00" > "$ADZAN_DIR/jadwal.txt"
[ "$(date +%H:%M)" != 00:00 ] || { echo "lewati tes tick tengah malam"; exit 0; }
bin/adzan-tick; bin/adzan-tick
[ "$(cat "$ADZAN_DIR/played")" = dzuhur ] || fail tick; ok "tick memutar dzuhur tepat sekali"
