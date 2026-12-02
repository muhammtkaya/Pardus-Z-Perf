#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Teknik raporun bölümlerini (1–10) ve şekillerini tek bir Word (.docx) dosyasında
birleştirir.

Kullanım (depo kökünden ya da herhangi bir yerden):
    sudo apt install -y pandoc          # bir kez
    python3 docs/rapor/derle.py         # -> docs/rapor/cikti/technical_report.docx

Seçenekler:
    --out YOL           çıktı dosyası (varsayılan docs/rapor/cikti/technical_report.docx)
    --sablon DOCX       yazı tipi/kenar boşluğu için bir Word şablonu (pandoc --reference-doc)
    --sadece-md         pandoc'u çalıştırma; yalnız birleştirilmiş Markdown'ı yaz

Ne yapar:
  - Kapak: başlık, alt başlık, üyeler, ders, dersi veren ve tarih (Bölüm 1'deki
    kapak notuna göre). Kapaktan sonra "İçindekiler" sayfası; her bölüm yeni sayfada.
  - Bölüm dosyalarını numara sırasıyla birleştirir (1_..., 2_..., ..., 10_...).
  - Düzenleme notlarını atar: HTML yorumları (<!-- ... -->) ve "> **Taslak" /
    "> Her üye" ile başlayan alıntı blokları.
  - Depo içi bağlantıları ([bulgular.md](../bulgular.md) gibi) düz metne çevirir;
    Word dosyasında çalışmazlar. http(s) bağlantıları ve resimler kalır.
  - Şekil 1: sekil/sekil1_mimari.png varsa Mermaid kod bloğunun yerine resmi koyar;
    yoksa uyarır.
  - Sonda, dosyada kalan yer tutucuları ve taslak notlarını listeler.

Word'de açınca: İçindekiler için "Alanları güncelleştir" sorusuna Evet deyin
(LibreOffice: Araçlar > Güncelle > Tümünü Güncelle). PDF'i oradan dışa aktarın.
"""
import argparse
import os
import re
import shutil
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))

KAPAK = {
    "title": "Pardus Z-Performans",
    "subtitle": "Bellek Baskısına Uyarlanan Bellek Yöneticisi — Teknik Rapor",
    "author": ["Muhammed Furkan Kaya (231101014)", "Melih Türker (231101023)"],
    "kurum": ["TOBB Ekonomi ve Teknoloji Üniversitesi",
              "Mühendislik Fakültesi, Bilgisayar Mühendisliği Bölümü",
              "BİL461 İşletim Sistemleri",
              "Dersi Veren: Kemal Bıçakçı"],
    "date": "Aralık 2026",
}

SAYFA_SONU = '\n```{=openxml}\n<w:p><w:r><w:br w:type="page"/></w:r></w:p>\n```\n\n'

ICINDEKILER = (
    '```{=openxml}\n'
    '<w:p><w:pPr><w:jc w:val="left"/></w:pPr><w:r><w:rPr><w:b/><w:sz w:val="32"/></w:rPr>'
    '<w:t>İçindekiler</w:t></w:r></w:p>\n'
    '<w:p><w:r><w:fldChar w:fldCharType="begin" w:dirty="true"/></w:r>'
    '<w:r><w:instrText xml:space="preserve">TOC \\o "1-2" \\h \\z \\u</w:instrText></w:r>'
    '<w:r><w:fldChar w:fldCharType="separate"/></w:r>'
    '<w:r><w:t>İçindekiler tablosunu doldurmak için sağ tıklayıp "Alanı Güncelleştir" deyin.</w:t></w:r>'
    '<w:r><w:fldChar w:fldCharType="end"/></w:r></w:p>\n'
    '```\n\n'
)


def bolum_dosyalari():
    ad = re.compile(r"^(\d+)_.*\.md$")
    dosyalar = []
    for f in os.listdir(HERE):
        m = ad.match(f)
        if m:
            dosyalar.append((int(m.group(1)), f))
    dosyalar.sort()
    if [n for n, _ in dosyalar] != list(range(1, 11)):
        sys.exit(f"Beklenen 1..10 bölüm dosyası yok; bulunan: {[f for _, f in dosyalar]}")
    return [f for _, f in dosyalar]


def temizle(metin, uyarilar, dosya):
    # 1) HTML yorumları (kapak notu, düzenleme notları)
    metin = re.sub(r"<!--.*?-->\s*", "", metin, flags=re.S)

    # 2) Düzenleme notu olan alıntı blokları
    satirlar, cikti, atla = metin.split("\n"), [], False
    for s in satirlar:
        if s.startswith("> **Taslak") or s.startswith("> Her üye"):
            atla = True
            continue
        if atla:
            if s.startswith(">"):
                continue
            atla = False
        cikti.append(s)
    metin = "\n".join(cikti)

    # 3) Şekil 1: Mermaid bloğu -> PNG
    mermaid = re.compile(r"```mermaid\n.*?\n```\n?", re.S)
    if mermaid.search(metin):
        png = os.path.join(HERE, "sekil", "sekil1_mimari.png")
        if os.path.exists(png):
            metin = mermaid.sub(
                "![](sekil/sekil1_mimari.png)\n\n**Şekil 1.** Sistem mimarisi: `zperfd` servisi, "
                "odak ajanı ve denetim arayüzü, aralarındaki Unix soketi ve kullanılan çekirdek "
                "arayüzleri.\n", metin)
            # Yazarlara yönelik "şemayı PNG'ye çevirin" cümlesi rapora girmesin.
            metin = re.sub(r"\s*Şema kaynağı Mermaid olarak.*?dışa aktarılır\.", "",
                           metin, flags=re.S)
        else:
            uyarilar.append(f"{dosya}: sekil/sekil1_mimari.png yok; Şekil 1 kod bloğu olarak kaldı "
                            "(mermaid.live'da açıp PNG olarak kaydedin)")

    # 4) Resimlerin alt metni boşaltılır: pandoc onu Word'de ikinci bir başlık
    #    olarak basardı; her şeklin kendi "**Şekil N.** ..." açıklaması var.
    metin = re.sub(r"!\[[^\]]*\]\(", "![](", metin)

    # 5) Depo içi bağlantılar -> düz metin (resimler ve http bağlantıları hariç)
    def bag(m):
        hedef = m.group(2)
        if hedef.startswith(("http://", "https://", "#")):
            return m.group(0)
        return m.group(1)
    metin = re.sub(r"(?<!!)\[([^\]]+)\]\(([^)]+)\)", bag, metin)
    return metin.strip() + "\n"


def kalanlari_bul(metin):
    bulunan = []
    for i, s in enumerate(metin.split("\n"), 1):
        if s.startswith("```"):
            continue
        if re.search(r"\[[^\]]*(doldur|yazılacak|çizilecek|doğrulanacak|araç:)[^\]]*\]", s, re.I) \
                or re.search(r"\bTaslak\b|taslaktır", s):
            bulunan.append(f"  satır {i}: {s.strip()[:110]}")
    return bulunan


def main():
    ap = argparse.ArgumentParser(description="Teknik raporu .docx olarak derler.")
    ap.add_argument("--out", default=os.path.join(HERE, "cikti", "technical_report.docx"))
    ap.add_argument("--sablon", help="pandoc --reference-doc için .docx şablon")
    ap.add_argument("--sadece-md", action="store_true", help="yalnız birleştirilmiş Markdown'ı yaz")
    args = ap.parse_args()

    uyarilar = []
    parcalar = []
    for f in bolum_dosyalari():
        with open(os.path.join(HERE, f), encoding="utf-8") as fh:
            parcalar.append(temizle(fh.read(), uyarilar, f))

    yaml = ["---",
            f'title: "{KAPAK["title"]}"',
            f'subtitle: "{KAPAK["subtitle"]}"',
            "author:"] + [f'  - "{a}"' for a in KAPAK["author"] + KAPAK["kurum"]] + [
            f'date: "{KAPAK["date"]}"',
            "lang: tr-TR",
            "---", ""]
    govde = SAYFA_SONU + ICINDEKILER + "\n" + "\n".join(SAYFA_SONU + "\n" + p for p in parcalar)
    md = "\n".join(yaml) + govde

    os.makedirs(os.path.dirname(os.path.abspath(args.out)), exist_ok=True)
    md_yol = os.path.splitext(os.path.abspath(args.out))[0] + "_birlesik.md"
    with open(md_yol, "w", encoding="utf-8") as fh:
        fh.write(md)
    print(f"Birleştirilmiş Markdown: {md_yol}")

    if not args.sadece_md:
        if not shutil.which("pandoc"):
            sys.exit("pandoc bulunamadı. Kurun: sudo apt install -y pandoc")
        komut = ["pandoc", md_yol, "-f", "markdown", "-t", "docx",
                 "--resource-path", HERE, "-o", os.path.abspath(args.out)]
        if args.sablon:
            komut += ["--reference-doc", args.sablon]
        r = subprocess.run(komut, capture_output=True, text=True)
        if r.returncode != 0:
            sys.exit("pandoc hata verdi:\n" + r.stderr)
        if r.stderr.strip():
            print("pandoc uyarıları:\n" + r.stderr.strip())
        print(f"Word dosyası: {os.path.abspath(args.out)}")

    kalan = kalanlari_bul(md)
    if uyarilar or kalan:
        print("\nKontrol edilmesi gerekenler:")
        for u in uyarilar:
            print("  - " + u)
        if kalan:
            print("  - Birleştirilmiş metinde kalan yer tutucu / taslak notları:")
            print("\n".join(kalan))
    else:
        print("\nKalan yer tutucu yok.")
    print('\nWord\'de açınca "Alanları güncelleştir"e Evet deyin (İçindekiler); '
          "PDF'i oradan dışa aktarın.")


if __name__ == "__main__":
    main()
