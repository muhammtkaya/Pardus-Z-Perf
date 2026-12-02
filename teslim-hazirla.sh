#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Asama 2 teslim paketini hazirlar (docs/asama2_plani.md §5):
#
#   Pardus_Z_Performans.zip
#   ├── source_code/          (depoya islenmis dosyalar; asagidaki DISLA haric)
#   ├── README.md
#   ├── technical_report.pdf
#   └── VIDEO_LINK.txt
#
# Kullanim (depo kokunde, main guncel ve temizken):
#   ./teslim-hazirla.sh --pdf docs/rapor/cikti/technical_report.pdf \
#                       --video-link https://youtu.be/XXXXXXXX
# Secenekler:
#   --pdf YOL          rapor PDF'i (varsayilan: docs/rapor/cikti/technical_report.pdf)
#   --video-link URL   VIDEO_LINK.txt'yi bu baglantiyla olusturur
#   --video-dosya YOL  hazir bir VIDEO_LINK.txt kullanir (varsayilan: ./VIDEO_LINK.txt)
#   --sure "9 dk 30 sn" VIDEO_LINK.txt'deki sure bilgisi (--video-link ile)
#   --zorla            git durum uyarilarinda durma (kirli calisma agaci vb.)
#   --denemesiz        zip'ten cikan kaynagi derleyip birim testlerini calistirma
#
# Ne yapar: git kontrolleri -> source_code/ (git archive) -> dosyalari kopyalar ->
# icerik kontrolleri -> zip -> zip'i bos bir klasore acip derler ve root
# gerektirmeyen birim testlerini calistirir -> ozet ve elle kontrol listesi.
set -euo pipefail

KOK="$(cd "$(dirname "$0")" && pwd)"
cd "$KOK"

# source_code/'a GIRMEYECEK izlenen dosyalar (git pathspec). Ic notlar ve eski taslak.
DISLA=(
  "docs/rapor/technical_report_taslak.pdf"      # eski taslak; guncel rapor ayrica ekleniyor
  "docs/rapor/ilerleme_ve_yapilacaklar.md"      # ekip ici yapilacaklar listesi
)

PDF="docs/rapor/cikti/technical_report.pdf"
VIDEO_DOSYA="VIDEO_LINK.txt"
VIDEO_LINK=""
SURE=""
ZORLA=0
DENE=1
while [ $# -gt 0 ]; do
  case "$1" in
    --pdf) PDF="$2"; shift 2 ;;
    --video-link) VIDEO_LINK="$2"; shift 2 ;;
    --video-dosya) VIDEO_DOSYA="$2"; shift 2 ;;
    --sure) SURE="$2"; shift 2 ;;
    --zorla) ZORLA=1; shift ;;
    --denemesiz) DENE=0; shift ;;
    -h|--help) sed -n '2,25p' "$0"; exit 0 ;;
    *) echo "bilinmeyen secenek: $1"; exit 2 ;;
  esac
done

# Python: Pardus'ta python3; Windows (Git Bash) uzerinde genelde python. Microsoft
# Store'un sahte python3 kisayolu calismadigi icin komutun gercekten calistigi denenir.
PY=""
for c in python3 python; do
  if command -v "$c" >/dev/null 2>&1 && "$c" -c 'import zipfile' >/dev/null 2>&1; then PY="$c"; break; fi
done
[ -n "$PY" ] || { echo "Python bulunamadi (python3 ya da python)"; exit 1; }

hata=0; uyari=0
ok()   { echo "  [TAMAM] $*"; }
bad()  { echo "  [HATA]  $*"; hata=$((hata+1)); }
warn() { echo "  [UYARI] $*"; uyari=$((uyari+1)); }

echo "##### 1. Git durumu #####"
dal=$(git rev-parse --abbrev-ref HEAD)
[ "$dal" = main ] && ok "dal: main" || warn "dal '$dal' (teslim main'den yapilmali)"
if [ -n "$(git status --porcelain --untracked-files=no)" ]; then
  warn "islenmemis degisiklik var; zip yalniz son commit'i (HEAD) icerir:"
  git status --short --untracked-files=no | sed 's/^/          /'
else
  ok "calisma agaci temiz"
fi
if git fetch -q origin 2>/dev/null; then
  if [ "$(git rev-parse HEAD)" = "$(git rev-parse origin/main 2>/dev/null || echo yok)" ]; then
    ok "origin/main ile ayni ($(git rev-parse --short HEAD))"
  else
    warn "HEAD origin/main'den farkli (git pull yapildi mi?)"
  fi
else
  warn "origin'e ulasilamadi; guncellik kontrol edilemedi"
fi
if [ "$uyari" -gt 0 ] && [ "$ZORLA" -eq 0 ]; then
  echo; echo "Git uyarilari var. Duzeltin ya da bilerek devam etmek icin --zorla verin."; exit 1
fi

echo; echo "##### 2. Rapor ve video baglantisi #####"
if [ ! -s "$PDF" ]; then
  bad "rapor PDF'i yok: $PDF (docs/rapor/derle.py ile .docx uretip PDF olarak disa aktarin)"
elif [ "$(head -c 5 "$PDF")" != "%PDF-" ]; then
  bad "$PDF bir PDF dosyasi degil"
else
  ok "rapor: $PDF ($(du -h "$PDF" | cut -f1))"
fi

TMPV=""
if [ -n "$VIDEO_LINK" ]; then
  TMPV=$(mktemp)
  printf 'Pardus Z-Performans: Demo Videosu%s\n%s\n' "${SURE:+ ($SURE)}" "$VIDEO_LINK" > "$TMPV"
  VIDEO_DOSYA="$TMPV"
fi
if [ ! -s "$VIDEO_DOSYA" ]; then
  bad "VIDEO_LINK.txt yok (--video-link URL ya da --video-dosya YOL verin)"
elif ! grep -qE 'https?://[^ ]+' "$VIDEO_DOSYA"; then
  bad "VIDEO_LINK.txt icinde bir http(s) baglantisi yok"
elif grep -qE 'youtu\.be/\.\.\.|XXXX' "$VIDEO_DOSYA"; then
  bad "VIDEO_LINK.txt hala ornek baglanti iceriyor"
else
  ok "video baglantisi: $(grep -oE 'https?://[^ ]+' "$VIDEO_DOSYA" | head -1)"
fi
[ "$hata" -gt 0 ] && { echo; echo "Eksikler tamamlanmadan zip hazirlanmadi."; exit 1; }

echo; echo "##### 3. Paket #####"
OUT="$KOK/teslim"
ZIP="$KOK/Pardus_Z_Performans.zip"
rm -rf "$OUT" "$ZIP"; mkdir -p "$OUT"
spec=(.)
for d in "${DISLA[@]}"; do spec+=(":(exclude)$d"); done
# core.autocrlf=false: Windows'ta git archive aksi halde dosyalari CRLF'e cevirir
# (kaynak ve betikler depodaki gibi LF kalmali).
git -c core.autocrlf=false -c core.eol=lf archive --format=tar --prefix=source_code/ HEAD -- "${spec[@]}"   | tar -x -C "$OUT"
# README calisma kopyasindan degil git'ten alinir: Windows'ta calisma kopyasi CRLF olur.
git show HEAD:README.md > "$OUT/README.md"
cp "$PDF" "$OUT/technical_report.pdf"
cp "$VIDEO_DOSYA" "$OUT/VIDEO_LINK.txt"
[ -n "$TMPV" ] && rm -f "$TMPV"
ok "source_code/: $(find "$OUT/source_code" -type f | wc -l) dosya"

# Icerik kontrolleri: istenmeyen dosyalar
for kalip in 'build/' '\.deb$' '__pycache__' '\.pyc$' 'pressure-sonuc/' 'tests/measure/data/' 'docs/rapor/cikti/' '\.o$'; do
  if find "$OUT/source_code" | grep -qE "$kalip"; then bad "source_code/ icinde istenmeyen: $kalip"; fi
done
for d in "${DISLA[@]}"; do
  [ -e "$OUT/source_code/$d" ] && bad "dislanmasi gereken dosya pakette: $d"
done
for gerekli in README.md LICENSE Makefile src/zperfd/main.c src/agent/main.py src/gui/main.py \
               systemd/zperfd.service packaging/debian/control tests/run-unit-tests.sh; do
  [ -e "$OUT/source_code/$gerekli" ] || bad "source_code/ icinde eksik: $gerekli"
done
cmp -s "$OUT/README.md" "$OUT/source_code/README.md" && ok "ust duzey README.md = source_code/README.md" \
  || warn "ust duzey README.md ile source_code/README.md farkli"
[ "$hata" -gt 0 ] && { echo; echo "Paket kontrolleri gecmedi; zip hazirlanmadi."; exit 1; }

(
  cd "$OUT"
  if command -v zip >/dev/null; then
    zip -qr "$ZIP" source_code README.md technical_report.pdf VIDEO_LINK.txt
  else
    "$PY" - "$ZIP" <<'PY'
import os, sys, zipfile
with zipfile.ZipFile(sys.argv[1], "w", zipfile.ZIP_DEFLATED) as z:
    for top in ("source_code", "README.md", "technical_report.pdf", "VIDEO_LINK.txt"):
        if os.path.isdir(top):
            for kok, _, dosyalar in os.walk(top):
                for f in dosyalar:
                    z.write(os.path.join(kok, f))
        else:
            z.write(top)
PY
  fi
)
ok "zip: $ZIP ($(du -h "$ZIP" | cut -f1))"

echo; echo "##### 4. Zip'in denenmesi #####"
DENEME=$(mktemp -d)
"$PY" -c "import zipfile,sys; zipfile.ZipFile(sys.argv[1]).extractall(sys.argv[2])" "$ZIP" "$DENEME"
ust=$(cd "$DENEME" && ls -1 | tr '\n' ' ')
[ "$ust" = "README.md VIDEO_LINK.txt source_code technical_report.pdf " ] \
  && ok "ust duzey: $ust" || bad "ust duzey beklenenden farkli: $ust"
if [ "$DENE" -eq 1 ] && ! { command -v make >/dev/null && command -v gcc >/dev/null; }; then
  warn "make/gcc yok (or. Windows); zip'ten cikan kaynagin derlenmesi ve birim testleri atlandi."
  warn "Bu adimi istege bagli olarak Pardus'ta zip'i acip 'make && tests/run-unit-tests.sh' ile deneyin."
  DENE=0
fi
if [ "$DENE" -eq 1 ]; then
  if (cd "$DENEME/source_code" && make >/dev/null 2>&1); then ok "zip'ten cikan kaynak derlendi (make)"
  else bad "zip'ten cikan kaynak derlenemedi (make)"; fi
  # Execute bitleri zip'te korunmayabilir; bash ile calistir.
  if (cd "$DENEME/source_code" && bash tests/run-unit-tests.sh >/tmp/teslim-unit.log 2>&1); then
    ok "birim testleri (root gerektirmeyenler): $(tail -1 /tmp/teslim-unit.log)"
  else
    bad "birim testleri gecmedi: $(tail -1 /tmp/teslim-unit.log) (ayrinti: /tmp/teslim-unit.log)"
  fi
fi
rm -rf "$DENEME"

echo; echo "##### Sonuc #####"
if [ "$hata" -eq 0 ]; then
  echo "Teslim paketi hazir: $ZIP"
else
  echo "$hata hata var; yukaridaki [HATA] satirlarina bakin."
fi
cat <<'EOF'

Elle kontrol edin (betik bunlari dogrulayamaz):
  - Video 8-10 dk; baglanti cikis yapilmis bir tarayicida aciliyor ("liste disi").
  - technical_report.pdf: kapak, Icindekiler dolu, 10 bolum, Sekil 1-5 gorunuyor.
  - Rapordaki yapay zeka beyani ve kisisel paragraflar son halinde.
EOF
[ "$hata" -eq 0 ]
