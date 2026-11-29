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
#   E  zperfd, reclaim YOK: C ile ayni, ama --no-reclaim (yalniz dondurma).
#      Teshis senaryosu (B-M17): geri kazanimin kendisi mi zararli?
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
case "$SCEN" in A|B|C|D|E) ;; *)
  echo "Kullanim: $0 A|B|C|D|E [--duration SN] [--mem-mb MB] [--procs N] [--start-delay SN]"; exit 1;; esac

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
  # Yalniz bash yerlesikleri: dongude hic fork/exec yok. Eskiden her saniye
  # ~10 sure (date, awk, ls, sleep) baslatiliyordu; agir baskida bunlarin her
  # biri diskten sayfa bekledigi icin toplayici dakikalarca ornek alamiyordu
  # (ilk tam tur: A/B'de PSI ve pswpin verisi neredeyse bos). Bekleme de
  # `sleep` yerine bos bir FIFO'dan `read -t 1` ile yapilir.
  local tick_fifo="$OUT/.tick" tick
  mkfifo "$tick_fifo" && exec {tick}<>"$tick_fifo" && rm -f "$tick_fifo"
  local t k a v some full ma stot sfree pin pout zdev orig compr memused rss
  local -a st
  while :; do
    t="${EPOCHREALTIME/[.,]/}"; t="${t:0:13}"        # mikrosaniye -> ms
    # PSI: "some avg10=0.00 avg60=..."
    some=NA; full=NA
    if [ -r /proc/pressure/memory ]; then
      while read -r k a _; do
        case "$k" in some) some="${a#avg10=}" ;; full) full="${a#avg10=}" ;; esac
      done < /proc/pressure/memory
      echo "$t,$some,$full" >> "$OUT/psi.csv"
    fi
    # bellek + takas
    ma=NA; stot=0; sfree=0; pin=NA; pout=NA
    while read -r k v _; do
      case "$k" in
        MemAvailable:) ma="$v" ;; SwapTotal:) stot="$v" ;; SwapFree:) sfree="$v" ;;
      esac
    done < /proc/meminfo
    while read -r k v; do
      case "$k" in pswpin) pin="$v" ;; pswpout) pout="$v"; break ;; esac
    done < /proc/vmstat
    echo "$t,$ma,$((stot - sfree)),$pin,$pout" >> "$OUT/mem.csv"
    # zram mm_stat: takas olarak ETKIN zram aygiti (/proc/swaps). Eskiden ilk
    # aygit okunuyordu; onceki calistirmadan kalan bos zram0 okunabiliyordu.
    zdev=""
    while read -r k _; do
      case "$k" in /dev/zram*) zdev="${k#/dev/}"; break ;; esac
    done < /proc/swaps
    if [ -n "$zdev" ] && [ -r "/sys/block/$zdev/mm_stat" ]; then
      read -r orig compr memused _ < "/sys/block/$zdev/mm_stat"
      echo "$t,${orig:-NA},${compr:-NA},${memused:-NA}" >> "$OUT/zram.csv"
    fi
    # zperfd CPU/RSS (stat'ta 14. ve 15. alan; ad bosluksuz: "(zperfd)")
    if [ -n "$ZPERFD_PID" ] && read -r -a st 2>/dev/null < "/proc/$ZPERFD_PID/stat"; then
      rss=NA
      while read -r k v _; do
        [ "$k" = "VmRSS:" ] && { rss="$v"; break; }
      done < "/proc/$ZPERFD_PID/status"
      echo "$t,$(( st[13] + st[14] )),$rss" >> "$OUT/zperfd.csv"
    fi
    read -r -t 1 -u "$tick" _ || true
  done
}

note "=== Senaryo $SCEN | sure=${DURATION}s mem=${MEM_MB}MB procs=${PROCS} ==="
note "cekirdek: $(uname -r)"
note "RAM: $(awk '/MemTotal/{printf "%.1f GB",$2/1024/1024}' /proc/meminfo)"
dmesg --clear 2>/dev/null || true   # OOM sayimi icin temizle

case "$SCEN" in
  A) note "A: zram yok, zperfd yok" ;;
  B) setup_zram_manual ;;
  C|D|E)
     zargs=""; [ "$SCEN" = "E" ] && zargs="--no-reclaim"
     "$ZPERFD" --debug $zargs > "$OUT/zperfd.log" 2>&1 &
     ZPERFD_PID=$!
     note "zperfd baslatildi (pid $ZPERFD_PID) $zargs"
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
  C|D|E)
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
  C|D|E) frozen_n="$(grep -c 'sikistirildi ve donduruldu' "$OUT/zperfd.log" 2>/dev/null || true)"
       note "kademe 2 dondurma sayisi: ${frozen_n:-0}" ;;
esac

# OOM sayimi
OOM="$(dmesg 2>/dev/null | grep -ic 'Out of memory\|oom-kill\|Killed process' || true)"
note "OOM/kill olaylari (dmesg): ${OOM:-0}"
dmesg 2>/dev/null | grep -i 'Out of memory\|oom-kill\|Killed process' > "$OUT/oom.log" || true

note "=== bitti -> $OUT ==="
echo "$OUT"
