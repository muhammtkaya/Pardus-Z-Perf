#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
#
# run.sh — bir olcum senaryosunu kosar ve ham veriyi toplar.
#
# Senaryolar (A/B/C/D):
#   A  Baz          : zram YOK, zperfd YOK (cekirdek varsayilani)
#   B  Yalniz zram  : zram takas aygiti var, politika YOK
#   C  zperfd       : zram + politika, "Dengeli" profil
#   D  zperfd (agr.): zram + politika, "Akilli Tahta" profili
#
# Her senaryoda ayni yuk (tests/load/workload.sh) ve ayni on plan olceri
# (tests/prober/interaction_prober) kosar; toplanan ham veri analyze.py'ye girer.
#
# Uygulamalarin zperfd'ye bildirilmesi (C ve D): zperfd bir uygulamayi yalnizca
# odak bildirimiyle yonetime alir. Yukteki her "uygulama" ayri bir surec olarak
# baslar ve bellek ayirmadan once --start-delay saniye bekler; bu surede betik
# her birini IPC ile bildirir (kendi cgroup'una tasinir), en son odagi on plan
# olcerine ("onplan") verir. Boylece yukler arka planda kalir ve politika
# (kademe 1 sikistirma, kademe 2 dondurma) onlara uygulanir; olcer korunur.
# Bellegin tasimadan ONCE ayrilmasi reclaim'i etkisiz kilardi (B-M05, B-M12).
# Adil karsilastirma icin yuk dort senaryoda da ayni bicimde baslatilir.
#
# Kullanim (ROOT gerekir — zram/zperfd icin):
#   sudo tests/measure/run.sh A --duration 60 --mem-mb 1800
#   sudo tests/measure/run.sh C --duration 60 --mem-mb 1800
#
# Cikti: tests/measure/data/<senaryo>-<zaman>/  (CSV'ler + meta.txt)
set -u

SCEN="${1:-}"; shift || true
case "$SCEN" in A|B|C|D) ;; *)
  echo "Kullanim: $0 A|B|C|D [--duration SN] [--mem-mb MB] [--procs N] [--start-delay SN]"; exit 1;; esac

DURATION=60; MEM_MB=1800; PROCS=6; START_DELAY=3
while [ $# -gt 0 ]; do
  case "$1" in
    --duration) DURATION="$2"; shift 2;;
    --mem-mb)   MEM_MB="$2"; shift 2;;
    --procs)    PROCS="$2"; shift 2;;
    --start-delay) START_DELAY="$2"; shift 2;;
    *) echo "bilinmeyen secenek: $1" >&2; exit 1;;
  esac
done

if [ "$(id -u)" -ne 0 ]; then
  echo "Bu betik root gerektirir (zram/zperfd)." >&2; exit 1
fi

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
ZPERFD="$ROOT/build/zperfd"
PROBER="$ROOT/build/interaction_prober"
SOCK="/run/zperf.sock"
TS="$(date +%Y%m%d-%H%M%S)"
OUT="$ROOT/tests/measure/data/${SCEN}-${TS}"
mkdir -p "$OUT"

# Gerekli ikililer derli degilse derle.
[ -x "$ZPERFD" ] || make -C "$ROOT" >/dev/null
[ -x "$PROBER" ] || make -C "$ROOT" prober >/dev/null

ZRAM_DEV=""
ZPERFD_PID=""
COLLECT_PID=""
WL_PID=""
PROBER_PID=""

note() { echo "$*" | tee -a "$OUT/meta.txt"; }

cleanup() {
  [ -n "$WL_PID" ] && kill "$WL_PID" 2>/dev/null
  [ -n "$PROBER_PID" ] && kill "$PROBER_PID" 2>/dev/null
  [ -n "$COLLECT_PID" ] && kill "$COLLECT_PID" 2>/dev/null
  if [ -n "$ZPERFD_PID" ]; then kill -TERM "$ZPERFD_PID" 2>/dev/null; wait "$ZPERFD_PID" 2>/dev/null; fi
  # B senaryosunda elle kurdugumuz zram'i soyle kaldir.
  if [ -n "$ZRAM_DEV" ]; then
    swapoff "/dev/$ZRAM_DEV" 2>/dev/null
    echo "$ZRAM_DEV" | sed 's/zram//' > /sys/class/zram-control/hot_remove 2>/dev/null
  fi
  wait 2>/dev/null
}
trap cleanup EXIT INT TERM

# --- B icin: elle zram takas (politikasiz) ---
setup_zram_manual() {
  modprobe zram 2>/dev/null
  local id
  id="$(cat /sys/class/zram-control/hot_add 2>/dev/null)"
  [ -z "$id" ] && { note "zram hot_add basarisiz"; return 1; }
  ZRAM_DEV="zram${id}"
  local ram_kb total
  ram_kb="$(awk '/MemTotal/{print $2}' /proc/meminfo)"
  total="$(( ram_kb * 1024 ))"
  echo lz4 > "/sys/block/$ZRAM_DEV/comp_algorithm" 2>/dev/null || \
    echo zstd > "/sys/block/$ZRAM_DEV/comp_algorithm" 2>/dev/null
  echo "$total" > "/sys/block/$ZRAM_DEV/disksize"
  mkswap "/dev/$ZRAM_DEV" >/dev/null 2>&1
  swapon -p 100 "/dev/$ZRAM_DEV" 2>/dev/null
  note "B: zram kuruldu -> /dev/$ZRAM_DEV (algoritma=$(cat /sys/block/$ZRAM_DEV/comp_algorithm 2>/dev/null))"
}

# --- Arka plan toplayici: her 1 sn CSV satiri ---
collector() {
  echo "t_ms,some_avg10,full_avg10" > "$OUT/psi.csv"
  echo "t_ms,mem_avail_kb,swap_used_kb,pswpin,pswpout" > "$OUT/mem.csv"
  echo "t_ms,orig_bytes,compr_bytes,mem_used_bytes" > "$OUT/zram.csv"
  echo "t_ms,zperfd_cpu_jiffies,zperfd_rss_kb" > "$OUT/zperfd.csv"
  local zdev
  while :; do
    local t; t="$(date +%s%3N)"
    # PSI
    if [ -r /proc/pressure/memory ]; then
      local s f
      # satirlar: "some avg10=0.00 avg60=... ", $2 = "avg10=0.00"
      s="$(awk '/^some/{split($2,a,"=");print a[2]}' /proc/pressure/memory)"
      f="$(awk '/^full/{split($2,a,"=");print a[2]}' /proc/pressure/memory)"
      echo "$t,${s:-NA},${f:-NA}" >> "$OUT/psi.csv"
    fi
    # bellek + takas
    local ma su pin pout
    ma="$(awk '/MemAvailable/{print $2}' /proc/meminfo)"
    su="$(awk '/SwapTotal/{tot=$2}/SwapFree/{free=$2}END{print tot-free}' /proc/meminfo)"
    pin="$(awk '/^pswpin/{print $2}' /proc/vmstat)"
    pout="$(awk '/^pswpout/{print $2}' /proc/vmstat)"
    echo "$t,${ma:-NA},${su:-NA},${pin:-NA},${pout:-NA}" >> "$OUT/mem.csv"
    # zram mm_stat (ilk aygit)
    zdev="$(ls -d /sys/block/zram* 2>/dev/null | head -1)"
    if [ -n "$zdev" ] && [ -r "$zdev/mm_stat" ]; then
      read -r orig compr memused _ < "$zdev/mm_stat"
      echo "$t,${orig:-NA},${compr:-NA},${memused:-NA}" >> "$OUT/zram.csv"
    fi
    # zperfd CPU/RSS
    if [ -n "$ZPERFD_PID" ] && [ -r "/proc/$ZPERFD_PID/stat" ]; then
      local ut st rss
      ut="$(awk '{print $14}' /proc/$ZPERFD_PID/stat)"
      st="$(awk '{print $15}' /proc/$ZPERFD_PID/stat)"
      rss="$(awk '/VmRSS/{print $2}' /proc/$ZPERFD_PID/status)"
      echo "$t,$((ut+st)),${rss:-NA}" >> "$OUT/zperfd.csv"
    fi
    sleep 1
  done
}

note "=== Senaryo $SCEN | sure=${DURATION}s mem=${MEM_MB}MB procs=${PROCS} ==="
note "cekirdek: $(uname -r)"
note "RAM: $(awk '/MemTotal/{printf "%.1f GB",$2/1024/1024}' /proc/meminfo)"
dmesg --clear 2>/dev/null || true   # OOM sayimi icin temizle

case "$SCEN" in
  A) note "A: zram yok, zperfd yok" ;;
  B) setup_zram_manual ;;
  C|D)
     "$ZPERFD" --debug > "$OUT/zperfd.log" 2>&1 &
     ZPERFD_PID=$!
     note "zperfd baslatildi (pid $ZPERFD_PID)"
     sleep 2
     if [ "$SCEN" = "D" ]; then
       # Profili "Akilli Tahta"ya cek (saf stdlib istemci).
       PYTHONPATH="$ROOT/src/agent" python3 -c \
         "from zperf_agent.ipc import ZperfClient; c=ZperfClient('$SOCK'); c.connect(); c.set_profile('Akilli Tahta'); print('profil: Akilli Tahta')" \
         2>>"$OUT/meta.txt" || note "profil ayarlanamadi"
     fi
     ;;
esac

collector & COLLECT_PID=$!

# Yukteki uygulamalari ve on plan olcerini zperfd'ye bildirir (yalniz C/D).
# Yuk surecleri START_DELAY sn sonra bellek ayirir; kayit bundan once biter.
register_apps() {
  local pidfile="$OUT/workload.pids" waited=0
  # pid dosyasinin dolmasini bekle (en fazla ~2 sn).
  while [ "$(wc -l 2>/dev/null < "$pidfile" || echo 0)" -lt "$PROCS" ] && [ "$waited" -lt 20 ]; do
    sleep 0.1; waited=$((waited + 1))
  done
  PYTHONPATH="$ROOT/src/agent" python3 - "$SOCK" "$pidfile" "$PROBER_PID" <<'PY' 2>>"$OUT/meta.txt"
import sys
from zperf_agent.ipc import ZperfClient
sock, pidfile, prober = sys.argv[1], sys.argv[2], int(sys.argv[3])
c = ZperfClient(sock)
c.connect()
n = 0
with open(pidfile) as f:
    for line in f:
        parts = line.split()
        if len(parts) == 2:
            c.send_focus(parts[0], int(parts[1]))
            n += 1
# Odak en son on plan olcerinde: yukler arka planda kalir (politika onlara uygulanir).
c.send_focus("onplan", prober)
c.close()
print(f"kayit: {n} yuk uygulamasi + onplan (olcer pid {prober})")
PY
}

# On plan olceri (M1) + yuk es zamanli. Olcer, yukun bekleme suresini de kapsar.
note "yuk + prober basliyor (yuk bellegi ${START_DELAY}s sonra ayiriyor)"
"$ROOT/tests/load/workload.sh" --mem-mb "$MEM_MB" --procs "$PROCS" --duration "$DURATION" \
    --start-delay "$START_DELAY" --pid-file "$OUT/workload.pids" \
    > "$OUT/workload.log" 2>&1 &
WL_PID=$!

"$PROBER" --duration "$((DURATION + START_DELAY))" --interval 50 --worksize 64 \
    --out "$OUT/prober.csv" 2> "$OUT/prober_summary.txt" &
PROBER_PID=$!

case "$SCEN" in
  C|D)
    register_apps | tee -a "$OUT/meta.txt"
    # Kontrol: zperfd gercekten yonetime aldi mi? (olmazsa olcum B'den farksiz cikar)
    sleep 1
    managed="$(grep -c 'Yonetime alindi' "$OUT/zperfd.log" 2>/dev/null || true)"
    managed="${managed:-0}"
    note "zperfd yonetime aldi: ${managed} uygulama (beklenen $((PROCS + 1)))"
    [ "$managed" -lt "$PROCS" ] && note "UYARI: yuk uygulamalari yonetime alinmadi; bu C/D olcumu gecersiz"
    ;;
esac

wait "$PROBER_PID"; PROBER_PID=""
cat "$OUT/prober_summary.txt" | tee -a "$OUT/meta.txt"

wait "$WL_PID" 2>/dev/null
case "$SCEN" in
  C|D) frozen_n="$(grep -c 'sikistirildi ve donduruldu' "$OUT/zperfd.log" 2>/dev/null || true)"
       note "kademe 2 dondurma sayisi: ${frozen_n:-0}" ;;
esac

# OOM sayimi
OOM="$(dmesg 2>/dev/null | grep -ic 'Out of memory\|oom-kill\|Killed process' || true)"
note "OOM/kill olaylari (dmesg): ${OOM:-0}"
dmesg 2>/dev/null | grep -i 'Out of memory\|oom-kill\|Killed process' > "$OUT/oom.log" || true

note "=== bitti -> $OUT ==="
echo "$OUT"
