#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Uctan uca testin (tests/load/pressure-e2e.sh) zaman serisini cizer.

Raporun Sekil 3'u: arka plandaki A ve odaktaki B'nin bellegi, A'nin donuk
oldugu aralik ve PSI (some/full avg10) ile Dengeli profilin kademe esikleri.

Kullanim:
    python3 tests/analysis/plot_e2e.py pressure-sonuc/timeline.csv \
        --out docs/rapor/sekil/sekil3_e2e.png
"""
import argparse
import csv
import os
import sys

# Dengeli profil esikleri (config/profiles/dengeli.conf); test bu profille biter.
K1_SOME = 10.0
K2_SOME = 25.0
K2_FULL = 5.0


def num(v, default=0.0):
    try:
        return float(v)
    except (TypeError, ValueError):
        return default


def read_timeline(path):
    with open(path, newline="") as f:
        rows = list(csv.DictReader(f))
    if not rows:
        sys.exit(f"bos dosya: {path}")
    cols = {k: [] for k in rows[0]}
    for r in rows:
        for k in cols:
            cols[k].append(num(r.get(k)))
    return cols


def frozen_spans(t, flags):
    """[(baslangic, bitis), ...]: flag=1 olan ardisik ornek araliklari."""
    spans, start = [], None
    for i, f in enumerate(flags):
        if f >= 1 and start is None:
            start = t[i]
        elif f < 1 and start is not None:
            spans.append((start, t[i]))
            start = None
    if start is not None:
        spans.append((start, t[-1] + 1))
    return spans


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("timeline", help="pressure-sonuc/timeline.csv")
    ap.add_argument("--out", default="sekil3_e2e.png", help="cikti PNG yolu")
    args = ap.parse_args()

    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt

    c = read_timeline(args.timeline)
    t = c["t"]
    spans = frozen_spans(t, c["appa_frozen"])

    fig, (ax1, ax2) = plt.subplots(2, 1, figsize=(8, 5.5), sharex=True,
                                   gridspec_kw={"height_ratios": [3, 2]})

    ax1.plot(t, c["appa_mb"], color="#c0392b", lw=2,
             label="A (arka planda) bellek")
    ax1.plot(t, c["appb_mb"], color="#2471a3", lw=2,
             label="B (odakta) bellek")
    for i, (s, e) in enumerate(spans):
        ax1.axvspan(s, e, color="#c0392b", alpha=0.12,
                    label="A donuk" if i == 0 else None)
    ax1.set_ylabel("memory.current (MB)")
    ax1.set_ylim(bottom=0)
    ax1.grid(alpha=0.3)
    ax1.legend(loc="lower left", fontsize=8)
    ax1.set_title("Uçtan uca test: A ve B'nin belleği ve bellek baskısı",
                  fontsize=10)

    ax2.plot(t, c["some_avg10"], color="#7d3c98", lw=1.8, label="PSI some avg10")
    ax2.plot(t, c["full_avg10"], color="#7d3c98", lw=1.2, ls="--",
             label="PSI full avg10")
    ax2.axhline(K1_SOME, color="#888", lw=0.8, ls=":")
    ax2.axhline(K2_SOME, color="#444", lw=0.8, ls=":")
    ax2.axhline(K2_FULL, color="#7d3c98", lw=0.8, ls=":")
    xmax = t[-1] if t else 1
    ax2.text(xmax, K1_SOME, " kademe 1 (some)", va="bottom", ha="right",
             fontsize=7, color="#666")
    ax2.text(xmax, K2_SOME, " kademe 2 (some)", va="bottom", ha="right",
             fontsize=7, color="#444")
    ax2.text(0, K2_FULL, " kademe 2 (full)", va="bottom", ha="left",
             fontsize=7, color="#7d3c98")
    for s, _ in spans:
        ax1.axvline(s, color="#c0392b", lw=0.8)
        ax2.axvline(s, color="#c0392b", lw=0.8)
    ax2.set_ylabel("baskı (%)")
    ax2.set_xlabel("stress-ng başladıktan sonra geçen süre (sn)")
    ax2.set_ylim(bottom=0)
    ax2.grid(alpha=0.3)
    ax2.legend(loc="upper left", fontsize=8)

    fig.tight_layout()
    d = os.path.dirname(args.out)
    if d:
        os.makedirs(d, exist_ok=True)
    fig.savefig(args.out, dpi=150)

    a0 = c["appa_mb"][0]
    amin = min(c["appa_mb"])
    print(f"yazildi: {args.out}")
    print(f"A: {a0:.0f} MB -> en dusuk {amin:.0f} MB; donuk araliklar: "
          + (", ".join(f"{s:.0f}-{e:.0f} sn" for s, e in spans) or "yok"))
    print(f"PSI some en yuksek {max(c['some_avg10']):.1f}, "
          f"full en yuksek {max(c['full_avg10']):.1f} "
          f"(kademe 2 esigi: some {K2_SOME:g} veya full {K2_FULL:g})")


if __name__ == "__main__":
    main()
