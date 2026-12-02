#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Raporun Sekil 2'si: uygulamalarin cgroup yerlesimi, B-M11 oncesi ve sonrasi.

(a) "Once": kok duzeyde zperf.slice (B-M11 ile duzeldigi icin artik uretilemez;
    sematik cizim). (b) "Sonra": olcum makinesinde 2.12.2026'da alinan
    `systemd-cgls /sys/fs/cgroup/user.slice/user-1000.slice` ciktisi; yalniz
    kisaltildi (kisaltilan yerler "..." ve parantezli notla belirtilir).

Kullanim:
    python3 tests/analysis/plot_cgroup_tree.py --out docs/rapor/sekil/sekil2_cgroup.png
"""
import argparse
import os

BEFORE = [
    ("/  (kök cgroup)", None),
    ("├─user.slice", None),
    ("│ └─user-1000.slice", None),
    ("│   ├─user@1000.service …", None),
    ("│   └─session-2.scope        ← logind oturumu", "ok"),
    ("│     ├─xfce4-session", None),
    ("│     └─…", None),
    ("└─zperf.slice                ← kök düzeyde", "bad"),
    ("  ├─app-mousepad", "bad"),
    ("  │ └─mousepad", "bad"),
    ("  └─app-firefox-esr", "bad"),
    ("    └─firefox-esr …", "bad"),
    ("", None),
    ("Taşınan uygulama kullanıcının dilimi dışında kalır:", "note"),
    ("logind onu oturuma bağlayamaz, polkit 'etkin oturum'", "note"),
    ("saymaz ve ayar komutları reddedilir.", "note"),
]

AFTER = [
    ("user-1000.slice", None),
    ("├─user@1000.service …   (kısaltıldı)", None),
    ("├─session-2.scope", "ok"),
    ("│ ├─1200 xfce4-session", None),
    ("│ ├─1377 xfce4-panel", None),
    ("│ ├─1389 …/panel/wrapper-2.0 …   (panel eklentisi, B-M19)", None),
    ("│ ├─1486 python3 /usr/share/zperf/agent/main.py", None),
    ("│ ├─2244 /usr/lib/libreoffice/program/oosplash", None),
    ("│ └─…   (diğer masaüstü süreçleri, kısaltıldı)", None),
    ("└─zperf", "good"),
    ("  ├─app-mousepad", "good"),
    ("  │ └─2071 mousepad", "good"),
    ("  ├─app-firefox-esr", "good"),
    ("  │ ├─1924 /usr/lib/firefox-esr/firefox-esr", "good"),
    ("  │ └─…   (9 içerik süreci daha)", "good"),
    ("  ├─app-libreoffice-startcenter", "good"),
    ("  │ └─2293 …/soffice.bin --splash-pipe=5", "good"),
    ("  └─app-xfce4-terminal", "good"),
    ("    ├─1792 /usr/bin/xfce4-terminal", "good"),
    ("    ├─1798 bash", "good"),
    ("    └─2330 systemd-cgls --no-pager …", "good"),
]

COLORS = {None: "#222222", "ok": "#2471a3", "bad": "#c0392b",
          "good": "#1e8449", "note": "#555555"}


def draw(ax, title, lines, plt):
    ax.axis("off")
    ax.set_title(title, loc="left", fontsize=11, fontweight="bold")
    n = len(lines)
    for i, (text, kind) in enumerate(lines):
        ax.text(0.0, 1.0 - (i + 0.5) / max(n, 21), text,
                family="DejaVu Sans Mono", fontsize=8.6, color=COLORS[kind],
                va="center", ha="left", transform=ax.transAxes,
                style="italic" if kind == "note" else "normal")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", default="sekil2_cgroup.png")
    args = ap.parse_args()

    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt

    fig, (a, b) = plt.subplots(1, 2, figsize=(13, 5.6),
                               gridspec_kw={"width_ratios": [0.85, 1.15]})
    draw(a, "(a) B-M11 öncesi (şematik)", BEFORE, plt)
    draw(b, "(b) Sonra: systemd-cgls çıktısı (2.12.2026, kısaltılmış)", AFTER, plt)
    fig.tight_layout()
    d = os.path.dirname(args.out)
    if d:
        os.makedirs(d, exist_ok=True)
    fig.savefig(args.out, dpi=150)
    print("yazildi:", args.out)


if __name__ == "__main__":
    main()
