#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Uctan uca POLITIKA testi: gercek zperfd + iki yonetilen "uygulama" +
# bellek sinirli bir scope icinde stress-ng.
#
# Neden sinirli scope? Gelistirme makinesinde RAM bol (ornegin 16 GB) oldugu
# icin stress-ng sistemi baskiya sokamaz (PSI %0 kalir). stress-ng'yi
# MemoryHigh ile sinirlanan gecici bir systemd scope'ta calistirmak,
# masaustunu kilitlemeden GERCEK bellek-durma (memstall) uretir; bu durma
# sistem geneli /proc/pressure/memory'ye yansir ve zperfd'yi uyandirir.
#
# Senaryo:
#   appA ve appB (her biri ~APP_MB MB ayiran surecler) yonetime alinir;
#   odak once A'ya sonra B'ye verilir -> A en eski = beklenen KURBAN, B odakta.
#   Baski boyunca zaman serisi toplanir; sonunda dogrulanir:
#     [1] PSI baski olayi alindi        (zperfd tetikleyicisi uyandi)
#     [2] odaktaki B HIC dondurulmadi
#     [3] kademe 2'ye cikildiysa A donduruldu (+ "frozen" olayi yayinlandi)
#     [4] kapanista donmus uygulama / zram / soket kalmadi
#   Ayrica polkit yolu (normal kullanici ayar komutu) ve baskasinin PID'ine
#   odak reddi denenir.
#
# Kullanim (depo kokunden):  sudo tests/load/pressure-e2e.sh [cikti_dizini]
# Ayarlar (ortam):  STRESS_MEM=2G  HIGH=400M  DUR=40  APP_MB=300
set -u

if [ "$(id -u)" -ne 0 ]; then echo "root gerekli: sudo $0"; exit 77; fi

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
BIN="$ROOT/build/zperfd"
OUT="${1:-$ROOT/pressure-sonuc}"
STRESS_MEM="${STRESS_MEM:-2G}"
HIGH="${HIGH:-400M}"
DUR="${DUR:-40}"
APP_MB="${APP_MB:-300}"
SOCK=/run/zperf.sock
# Uygulama cgroup'lari sahiplerinin dilimi altinda acilir
# (user.slice/user-<uid>.slice/zperf/app-<ad>); dilim disindakiler eski tabanda.
cgdir() {
  for d in /sys/fs/cgroup/user.slice/user-*.slice/zperf/app-"$1" /sys/fs/cgroup/zperf.slice/app-"$1"; do
    [ -d "$d" ] && { echo "$d"; return; }
  done
  echo /yok
}
POLICY_SRC="$ROOT/polkit/org.pardus.zperf.policy"
POLICY_DST=/usr/share/polkit-1/actions/org.pardus.zperf.policy
USER_NAME="${SUDO_USER:-}"

for t in stress-ng systemd-run python3; do
  command -v "$t" >/dev/null || { echo "eksik arac: $t"; exit 1; }
done
[ -x "$BIN" ] || { echo "once derleyin: make"; exit 1; }
if pgrep -x zperfd >/dev/null; then echo "zperfd zaten calisiyor; once durdurun."; exit 1; fi

mkdir -p "$OUT"
LOG="$OUT/zperfd.log"
fails=0
ok()   { echo "  [GECTI] $*"; }
bad()  { echo "  [KALDI] $*"; fails=$((fails+1)); }
note() { echo "  [NOT]   $*"; }

# Python istemcisi (depodaki ajan kutuphanesi) ile tek komut
zp() { PYTHONPATH="$ROOT/src/agent" python3 -c "
import sys, json
from zperf_agent.ipc import ZperfClient
c = ZperfClient('$SOCK')
$1
c.close()"; }

PIDS=()
POLICY_INSTALLED=0
# Masaustundeki gercek odak ajani (zperf-agent) testin zperfd'sine yeniden
# baglanip kendi son odagini (or. terminal) bildirir; o zaman odaktaki B kurban
# olur (B-M21). Ajan test suresince duraklatilir (SIGSTOP), sonra surdurulur.
# Sarmalayici "exec python3 .../agent/main.py" yaptigi icin ad bu kaliba uyar.
AGENTS=$(pgrep -f 'python3[^ ]* [^ ]*agent/main\.py' | tr '\n' ' ')
cleanup() {
  [ -n "${AGENTS// /}" ] && kill -CONT $AGENTS 2>/dev/null
  for p in "${PIDS[@]}"; do kill "$p" 2>/dev/null; done
  if [ -n "${ZP:-}" ] && kill -0 "$ZP" 2>/dev/null; then kill -INT "$ZP"; wait "$ZP"; fi
  [ "$POLICY_INSTALLED" = 1 ] && rm -f "$POLICY_DST"
  [ -n "$USER_NAME" ] && chown -R "$USER_NAME:" "$OUT" 2>/dev/null
}
trap cleanup EXIT

if [ -n "${AGENTS// /}" ]; then
  kill -STOP $AGENTS
  echo "  [NOT]   zperf-agent test suresince duraklatildi (pid $AGENTS); sonunda surdurulur"
fi

echo "##### zperfd baslatiliyor #####"
"$BIN" --debug > "$LOG" 2>&1 &
ZP=$!
for _ in $(seq 50); do [ -S "$SOCK" ] && break; sleep 0.1; done
[ -S "$SOCK" ] || { echo "soket olusmadi"; cat "$LOG"; exit 1; }
grep -m1 "zram hazir\|zram takasi zaten" "$LOG"
stat -c 'soket izni: %A' "$SOCK"

# --- olay dinleyici: servisin ittigi dondu/cozuldu olaylarini kaydet ---
PYTHONPATH="$ROOT/src/agent" python3 -u -c "
import socket, sys
s = socket.socket(socket.AF_UNIX); s.connect('$SOCK')
while True:
    d = s.recv(4096)
    if not d: break
    sys.stdout.write(d.decode())
" > "$OUT/events.log" 2>&1 &
PIDS+=($!)

echo; echo "##### Yetki testleri #####"
if [ -n "$USER_NAME" ]; then
  # Normal kullanici: kendi olmayan PID'e (init) odak -> reddedilmeli
  out=$(sudo -u "$USER_NAME" env PYTHONPATH="$ROOT/src/agent" python3 -c "
from zperf_agent.ipc import ZperfClient
c = ZperfClient('$SOCK'); c.send_focus('init', 1); c.get_status()
print(c.last_error)" 2>&1)
  echo "$out" | grep -q "pid-yetkisi-yok" && ok "normal kullanici baskasinin PID'ine odak veremiyor" \
                                          || bad "baskasinin PID'ine odak reddedilmedi: $out"

  # Normal kullanici: polkit ile profil degistirme (etkin oturumda izinli olmali)
  if [ ! -e "$POLICY_DST" ]; then cp "$POLICY_SRC" "$POLICY_DST"; POLICY_INSTALLED=1; sleep 1; fi
  out=$(sudo -u "$USER_NAME" env PYTHONPATH="$ROOT/src/agent" python3 -c "
from zperf_agent.ipc import ZperfClient
c = ZperfClient('$SOCK'); c.set_profile('Ofis'); st = c.get_status()
print(st.get('profile'), c.last_error)" 2>&1)
  echo "  kullanici profil denemesi -> $out"
  if echo "$out" | grep -q "^Ofis None"; then ok "polkit: etkin oturumdaki kullanici profili degistirebildi"
  else note "polkit izni vermedi (oturum 'active' degilse beklenen; GUI'yi masaustunden deneyin)"; fi
  zp "c.set_profile('Dengeli')"
else
  note "SUDO_USER yok; normal kullanici yetki testleri atlandi"
fi

echo; echo "##### Yonetilen uygulamalar (A=kurban adayi, B=odakta) #####"
spawn_app() {  # bellegi 3 sn SONRA ayirir: o arada cgroup'a tasinmis olur
  python3 -c "
import time, sys
time.sleep(3)
b = b'\x01' * ($APP_MB << 20)
time.sleep(3600)" >/dev/null 2>&1 &
  echo $!
}
A=$(spawn_app); PIDS+=("$A")
ORIG_A=$(cut -d: -f3 "/proc/$A/cgroup" 2>/dev/null)
zp "c.send_focus('appa', $A)"
sleep 0.5
B=$(spawn_app); PIDS+=("$B")
zp "c.send_focus('appb', $B)"
sleep 5
for app in appa appb; do
  m=$(cat "$(cgdir "$app")/memory.current" 2>/dev/null || echo -1)
  echo "  app-$app memory.current = $((m / 1048576)) MB"
done
memA0=$(cat "$(cgdir appa)/memory.current" 2>/dev/null || echo 0)
[ "$memA0" -gt $((APP_MB * 1048576 / 2)) ] && ok "A'nin bellegi kendi cgroup'una yuklendi" \
                                           || bad "A'nin bellegi cgroup'ta gorunmuyor ($memA0)"
# Gerileme testi: kullanici dilimindeki uygulama o dilimden cikarilmamali;
# cikarilirsa oturumdan kopar ve polkit istekleri reddedilir.
case "$(cgdir appa)" in
  /sys/fs/cgroup/user.slice/*) ok "A kullanici dilimi altinda yonetiliyor ($(cgdir appa))" ;;
  *) case "$ORIG_A" in
       /user.slice/*) bad "A kullanici diliminden cikarildi ($(cgdir appa)); polkit bozulur" ;;
       *) note "A bir kullanici diliminde baslamadi ($ORIG_A); eski taban beklenir" ;;
     esac ;;
esac

echo; echo "##### Baski: stress-ng ${STRESS_MEM} (MemoryHigh=${HIGH}) ${DUR} sn #####"
systemd-run --scope --quiet --unit="zperf-stress-$$" \
  -p MemoryHigh="$HIGH" -p MemorySwapMax=infinity \
  stress-ng --vm 2 --vm-bytes "$STRESS_MEM" --vm-keep --timeout "${DUR}s" \
  > "$OUT/stress.log" 2>&1 &
SP=$!

# Ornekleyici baski altinda surec acmaz (B-M15, run.sh ile ayni yontem): yalniz
# bash yerlesikleri. Eskiden her ornekte ~10 kez awk/cat/$(...) aciliyordu; agir
# baskida bir ornek saniyeler surup 40 sn'lik testte 2 ornek alinabiliyordu ve
# "t" sutunu gercek zamani degil ornek sayisini gosteriyordu. Artik t, baskinin
# basindan beri gecen GERCEK suredir (sn) ve uyku bos bir FIFO'dan read -t ile.
CGA=$(cgdir appa); CGB=$(cgdir appb)
tick_fifo="$OUT/.tick"
mkfifo "$tick_fifo" && exec {tick}<>"$tick_fifo" && rm -f "$tick_fifo"
echo "t,some_avg10,full_avg10,swap_used_mb,appa_mb,appb_mb,appa_frozen,appb_frozen" > "$OUT/timeline.csv"
everA=0; everB=0; maxsome=0; max100=0
t0="${EPOCHREALTIME/[.,]/}"
while kill -0 "$SP" 2>/dev/null; do
  now="${EPOCHREALTIME/[.,]/}"; el=$(( (now - t0) / 1000 ))      # ms
  printf -v t '%d.%03d' $((el / 1000)) $((el % 1000))
  some=0; full=0
  while read -r kind avg _; do
    case "$kind" in some) some="${avg#avg10=}" ;; full) full="${avg#avg10=}" ;; esac
  done < /proc/pressure/memory
  st=0; sf=0
  while read -r k v _; do
    case "$k" in SwapTotal:) st=$v ;; SwapFree:) sf=$v ;; esac
  done < /proc/meminfo
  swap=$(( (st - sf) / 1024 ))
  ca=0; cb=0; fa=0; fb=0
  { read -r ca < "$CGA/memory.current"; } 2>/dev/null
  { read -r cb < "$CGB/memory.current"; } 2>/dev/null
  { read -r fa < "$CGA/cgroup.freeze"; } 2>/dev/null
  { read -r fb < "$CGB/cgroup.freeze"; } 2>/dev/null
  ma=$(( ${ca:-0} / 1048576 )); mb=$(( ${cb:-0} / 1048576 ))
  [ "$fa" = 1 ] && everA=1
  [ "$fb" = 1 ] && everB=1
  s100=$(( 10#${some/./} ))                                      # "12.34" -> 1234
  [ "$s100" -gt "$max100" ] && { max100=$s100; maxsome=$some; }
  echo "$t,$some,$full,$swap,$ma,$mb,$fa,$fb" >> "$OUT/timeline.csv"
  da="       "; db=""
  [ "$fa" = 1 ] && da="(DONDU)"
  [ "$fb" = 1 ] && db="(DONDU)"
  printf "  t=%7ss some=%6s full=%6s swap=%5sMB A=%4sMB%s B=%4sMB%s
"     "$t" "$some" "$full" "$swap" "$ma" "$da" "$mb" "$db"
  read -t 1 -u "$tick" _ || true
done
exec {tick}<&-
wait "$SP"
sleep 2

echo; echo "##### Dogrulama #####"
nev=$(grep -c "BASKI OLAYI" "$LOG")
t2=$(grep -c "KADEME 2" "$LOG")
memA1=$(cat "$(cgdir appa)/memory.current" 2>/dev/null || echo 0)
echo "  en yuksek some avg10 = %$maxsome | BASKI OLAYI = $nev | KADEME 2 okumasi = $t2"
echo "  A bellegi: $((memA0/1048576)) MB -> $((memA1/1048576)) MB (reclaim)"
[ "$nev" -gt 0 ] && ok "PSI tetikleyicisi zperfd'yi uyandirdi" \
                 || bad "hic BASKI OLAYI yok (baski yetersiz? HIGH'i dusurun / STRESS_MEM'i artirin)"
[ "$everB" = 0 ] && ok "odaktaki B hic dondurulmadi" || bad "odaktaki B donduruldu!"
if [ "$t2" -gt 0 ]; then
  # Ornekleyici dondurma anini kacirabilir (agir baskida ornekler seyrek);
  # servisin yayinladigi 'frozen' olayi da A'nin dondugunu kanitlar.
  if [ "$everA" = 1 ] || grep -q '"event":"frozen","name":"appa"' "$OUT/events.log"; then
    ok "kademe 2'de arka plandaki A donduruldu"
  else
    bad "kademe 2'ye cikildi ama A donmadi"
  fi
  grep -q '"event":"frozen","name":"appa"' "$OUT/events.log" \
    && ok "'frozen' olayi istemcilere yayinlandi" || bad "'frozen' olayi gelmedi"
else
  note "kademe 2 esigine ulasilmadi; dondurma denenmedi (HIGH'i dusurerek tekrar deneyin)"
fi
[ "$memA1" -lt "$memA0" ] && ok "A'nin bellegi reclaim ile azaldi" || note "A'nin bellegi azalmadi"

echo; echo "##### Kapanis #####"
for p in "${PIDS[@]}"; do kill "$p" 2>/dev/null; done
kill -INT "$ZP"; wait "$ZP"; rc=$?; ZP=
[ $rc -eq 0 ] && ok "zperfd temiz kapandi (rc=0)" || bad "zperfd cikis kodu $rc"
grep -q zram /proc/swaps && bad "zram takasi kaldi" || ok "zram takasi sokuldu"
[ -e "$SOCK" ] && bad "soket kaldi" || ok "soket silindi"
leftover=$(find /sys/fs/cgroup/zperf.slice /sys/fs/cgroup/user.slice/user-*.slice/zperf \
           -name cgroup.freeze -exec grep -l 1 {} + 2>/dev/null | wc -l)
[ "$leftover" -eq 0 ] && ok "donmus cgroup kalmadi" || bad "$leftover donmus cgroup kaldi"

echo; echo "Ciktilar: $OUT (zperfd.log, events.log, timeline.csv, stress.log)"
echo "SONUC: $([ $fails -eq 0 ] && echo GECTI || echo "$fails KONTROL KALDI")"
[ $fails -eq 0 ]
