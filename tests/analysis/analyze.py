#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""analyze.py — olcum ham verisinden M1..M6  olcutlerini hesaplar ve grafik cizer.

Girdi: run.sh'in urettigi bir veya daha cok senaryo klasoru
       (tests/measure/data/<senaryo>-<zaman>/).

Olcutler (bu tur bir bellek-baski yoneticisi icin standart tanimlar; nihai
rapordaki M1..M6 ifadeleriyle gerekirse uyumlanir):

  M1  Etkilesim takilmasi (ms)   : prober.csv stall; ort/p95/p99/max   (DUSUK iyi)
      + toplam takilma (s), >1 sn takilma sayisi, olcum suresi (s).
      Not: p95/p99 TIK basinadir. Olcer uzun bir takilmada tik atamaz, yani
      30 sn'lik tek takilma tek ornek olur ("coordinated omission"). Agir
      baskida yuzdelikler bu yuzden iyimser cikar; asil karsilastirma
      toplam takilma ve max ile yapilmalidir.
  M2  Takas-giris etkinligi      : pswpin delta (sayfa)                (DUSUK iyi)
  M3  Bellek baskisi (PSI)       : some/full avg10 ort + some>%20 suresi (DUSUK iyi)
  M4  zram verimi                : sikistirma orani + kazanilan bellek  (YUKSEK iyi)
  M5  OOM / kill sayisi          : oom.log satir sayisi                 (0 hedef)
  M6  Servis maliyeti            : zperfd CPU% + RSS zirve              (DUSUK iyi)

Kullanim:
  tests/analysis/analyze.py tests/measure/data/A-* tests/measure/data/C-*
  tests/analysis/analyze.py --out rapor/ tests/measure/data/*/

matplotlib varsa PNG grafikler --out klasorune yazilir; yoksa yalniz tablo basilir.
"""
import argparse
import csv
import glob
import os
import sys

CLK_TCK = os.sysconf("SC_CLK_TCK") if hasattr(os, "sysconf") else 100

# Renk korleri icin ayirt edilebilir palet (Okabe-Ito'dan).
PALETTE = ["#0072B2", "#E69F00", "#009E73", "#D55E00", "#CC79A7", "#56B4E9"]


def _f(x):
    try:
        return float(x)
    except (TypeError, ValueError):
        return None


def read_csv(path):
    if not os.path.exists(path):
        return []
    with open(path, newline="") as fh:
        return list(csv.DictReader(fh))


def pctl(vals, p):
    vals = sorted(v for v in vals if v is not None)
    if not vals:
        return 0.0
    idx = p / 100.0 * (len(vals) - 1)
    lo = int(idx)
    if lo >= len(vals) - 1:
        return float(vals[-1])
    frac = idx - lo
    return vals[lo] * (1 - frac) + vals[lo + 1] * frac


def scenario_label(path):
    base = os.path.basename(os.path.normpath(path))
    return base.split("-")[0] or base  # "C-20261116-..." -> "C"


def analyze_dir(path):
    """Bir senaryo klasorunden M1..M6 + zaman serilerini hesaplar."""
    m = {"path": path, "label": scenario_label(path)}

    # M1 — takilma
    prober = read_csv(os.path.join(path, "prober.csv"))
    stalls = [_f(r.get("stall_ms")) for r in prober]
    stalls = [s for s in stalls if s is not None]
    t_stall = [_f(r.get("t_ms")) for r in prober]
    m["stalls"] = stalls
    m["stall_t"] = t_stall
    m["M1_mean"] = sum(stalls) / len(stalls) if stalls else 0.0
    m["M1_p95"] = pctl(stalls, 95)
    m["M1_p99"] = pctl(stalls, 99)
    m["M1_max"] = max(stalls) if stalls else 0.0
    m["M1_total_s"] = sum(stalls) / 1000.0
    m["M1_over1s"] = sum(1 for s in stalls if s > 1000)
    t_valid = [t for t in t_stall if t is not None]
    m["M1_wall_s"] = (max(t_valid) / 1000.0) if t_valid else 0.0

    # PSI (M3) zaman serisi
    psi = read_csv(os.path.join(path, "psi.csv"))
    some = [_f(r.get("some_avg10")) for r in psi]
    full = [_f(r.get("full_avg10")) for r in psi]
    psi_t = [_f(r.get("t_ms")) for r in psi]
    some_v = [s for s in some if s is not None]
    full_v = [s for s in full if s is not None]
    m["psi_t"] = psi_t
    m["psi_some"] = some
    m["M3_some_mean"] = sum(some_v) / len(some_v) if some_v else 0.0
    m["M3_full_mean"] = sum(full_v) / len(full_v) if full_v else 0.0
    m["M3_some_over20_pct"] = (100.0 * sum(1 for s in some_v if s > 20) / len(some_v)
                               if some_v else 0.0)

    # M2 — takas giris (pswpin delta)
    mem = read_csv(os.path.join(path, "mem.csv"))
    pin = [_f(r.get("pswpin")) for r in mem]
    pin = [p for p in pin if p is not None]
    m["M2_swapin_pages"] = (pin[-1] - pin[0]) if len(pin) >= 2 else 0.0
    swp = [_f(r.get("swap_used_kb")) for r in mem]
    swp = [s for s in swp if s is not None]
    m["swap_peak_mb"] = max(swp) / 1024.0 if swp else 0.0

    # M4 — zram verimi
    zram = read_csv(os.path.join(path, "zram.csv"))
    # Oran, zram'in EN DOLU oldugu andaki orandir. Bos ya da neredeyse bos
    # aygitta (birkac sifir sayfa) oran anlamsiz bicimde 64x cikiyordu; 16 MB
    # altindaki ornekler sayilmaz.
    best = None
    saved = []
    for r in zram:
        orig = _f(r.get("orig_bytes"))
        compr = _f(r.get("compr_bytes"))
        used = _f(r.get("mem_used_bytes"))
        if orig and compr and compr > 0 and orig >= 16 * 1024 * 1024:
            if best is None or orig > best[0]:
                best = (orig, orig / compr)
        if orig is not None and used is not None:
            saved.append(max(0.0, (orig - used) / 1024.0 / 1024.0))
    m["M4_ratio"] = best[1] if best else 0.0
    m["M4_saved_mb"] = max(saved) if saved else 0.0

    # M5 — OOM
    oom = os.path.join(path, "oom.log")
    m["M5_oom"] = sum(1 for _ in open(oom)) if os.path.exists(oom) else 0

    # M6 — zperfd maliyeti
    zp = read_csv(os.path.join(path, "zperfd.csv"))
    jif = [_f(r.get("zperfd_cpu_jiffies")) for r in zp]
    jif = [j for j in jif if j is not None]
    rss = [_f(r.get("zperfd_rss_kb")) for r in zp]
    rss = [r for r in rss if r is not None]
    ts = [_f(r.get("t_ms")) for r in zp]
    ts = [t for t in ts if t is not None]
    if len(jif) >= 2 and len(ts) >= 2 and ts[-1] > ts[0]:
        dur_s = (ts[-1] - ts[0]) / 1000.0
        cpu_s = (jif[-1] - jif[0]) / CLK_TCK
        m["M6_cpu_pct"] = 100.0 * cpu_s / dur_s if dur_s > 0 else 0.0
    else:
        m["M6_cpu_pct"] = 0.0
    m["M6_rss_mb"] = (max(rss) / 1024.0) if rss else 0.0
    return m


def print_table(rows):
    cols = [
        ("Senaryo", "label", "{}"),
        ("M1 ort", "M1_mean", "{:.1f}"),
        ("M1 p95", "M1_p95", "{:.1f}"),
        ("M1 p99", "M1_p99", "{:.1f}"),
        ("M1 max s", "M1_max", "{:.1f}", 1000.0),
        ("M1 top s", "M1_total_s", "{:.1f}"),
        ("M1 >1sn", "M1_over1s", "{}"),
        ("sure s", "M1_wall_s", "{:.0f}"),
        ("M2 swapin", "M2_swapin_pages", "{:.0f}"),
        ("M3 some", "M3_some_mean", "{:.1f}"),
        ("M3 >%20", "M3_some_over20_pct", "{:.0f}%"),
        ("M4 oran", "M4_ratio", "{:.2f}x"),
        ("M4 MB", "M4_saved_mb", "{:.0f}"),
        ("M5 OOM", "M5_oom", "{}"),
        ("M6 CPU%", "M6_cpu_pct", "{:.2f}"),
        ("M6 RSS", "M6_rss_mb", "{:.1f}"),
    ]
    def cell(c, m):
        v = m.get(c[1], 0)
        if len(c) > 3:          # olcek (or. ms -> s)
            v = v / c[3]
        return c[2].format(v)

    header = " | ".join(f"{c[0]:>9}" for c in cols)
    print(header)
    print("-" * len(header))
    for m in rows:
        print(" | ".join(f"{cell(c, m):>9}" for c in cols))


SUMMARY_KEYS = [
    ("M1 top s", "M1_total_s", 1.0, "{:.1f}"),
    ("M1 max s", "M1_max", 1000.0, "{:.1f}"),
    ("M1 p95", "M1_p95", 1.0, "{:.0f}"),
    ("M1 >1sn", "M1_over1s", 1.0, "{:.1f}"),
    ("sure s", "M1_wall_s", 1.0, "{:.0f}"),
    ("M3 some", "M3_some_mean", 1.0, "{:.1f}"),
    ("M5 OOM", "M5_oom", 1.0, "{:.0f}"),
]


def summarize(rows):
    """Senaryo basina ortalama (min-max) ve B'ye gore degisim."""
    groups = {}
    for m in rows:
        groups.setdefault(m["label"], []).append(m)
    means = {}
    print()
    print("Senaryo ozeti: ortalama (min-max), n = calistirma sayisi")
    header = f"{'Senaryo':>7} | {'n':>2} | " + " | ".join(f"{k[0]:>20}" for k in SUMMARY_KEYS)
    print(header)
    print("-" * len(header))
    for lab in sorted(groups):
        g = groups[lab]
        cells = []
        for name, key, sc, fmt in SUMMARY_KEYS:
            vals = [m.get(key, 0) / sc for m in g]
            mean = sum(vals) / len(vals)
            means[(lab, key)] = mean
            cells.append(f"{fmt.format(mean)} ({fmt.format(min(vals))}-{fmt.format(max(vals))})")
        print(f"{lab:>7} | {len(g):>2} | " + " | ".join(f"{c:>20}" for c in cells))

    if "B" in groups:
        print()
        print("B'ye gore degisim (ortalamalar; negatif = iyilesme)")
        for lab in sorted(groups):
            if lab == "B":
                continue
            parts = []
            for name, key, sc, fmt in SUMMARY_KEYS[:4]:
                b = means.get(("B", key), 0)
                v = means.get((lab, key), 0)
                parts.append(f"{name}: {100.0 * (v - b) / b:+.0f}%" if b else f"{name}: -")
            print(f"  {lab}: " + ", ".join(parts))


def make_charts(rows, out_dir):
    try:
        import matplotlib
        matplotlib.use("Agg")
        import matplotlib.pyplot as plt
    except Exception as e:  # noqa: BLE001
        print(f"(matplotlib yok, grafik atlandi: {e})")
        return
    os.makedirs(out_dir, exist_ok=True)
    labels = sorted({m["label"] for m in rows})
    color = {lab: PALETTE[i % len(PALETTE)] for i, lab in enumerate(labels)}

    def legend_once(ax):
        h, l = ax.get_legend_handles_labels()
        seen = {}
        for hh, ll in zip(h, l):
            seen.setdefault(ll, hh)
        ax.legend(list(seen.values()), list(seen.keys()))

    # 1) PSI some zaman serisi. Renk = senaryo. Ornekler arasinda 5 sn'den
    #    uzun bosluk varsa cizgi kesilir: toplayicinin ornek alamadigi
    #    sure duz bir cizgiyle "doldurulmus" gibi gorunmesin.
    fig, ax = plt.subplots(figsize=(8, 4))
    for m in rows:
        pts = [(t, v) for t, v in zip(m["psi_t"], m["psi_some"])
               if t is not None and v is not None]
        if not pts:
            continue
        t0 = pts[0][0]
        xs, ys, prev = [], [], None
        for t, v in pts:
            x = (t - t0) / 1000.0
            if prev is not None and x - prev > 5:
                xs.append(float("nan")); ys.append(float("nan"))
            xs.append(x); ys.append(v); prev = x
        ax.plot(xs, ys, ".-", ms=2, lw=1, alpha=0.8,
                label=m["label"], color=color[m["label"]])
    ax.set_xlabel("sure (s)"); ax.set_ylabel("PSI some avg10 (%)")
    ax.set_title("Bellek baskisi (PSI some) — kesik yerler: ornek yok")
    legend_once(ax); fig.tight_layout()
    fig.savefig(os.path.join(out_dir, "psi_some.png"), dpi=120)
    plt.close(fig)

    # 2) M1 toplam takilma: cubuk = senaryo ortalamasi, nokta = calistirma.
    #    (p95/p99 agir baskida yanilticidir, bkz. B-M15.)
    fig, ax = plt.subplots(figsize=(7, 4))
    for i, lab in enumerate(labels):
        vals = [m["M1_total_s"] for m in rows if m["label"] == lab]
        ax.bar(i, sum(vals) / len(vals), 0.6, color=color[lab], alpha=0.45)
        ax.plot([i] * len(vals), vals, "o", color=color[lab])
    ax.set_xticks(range(len(labels))); ax.set_xticklabels(labels)
    ax.set_ylabel("toplam takilma (s)")
    ax.set_title("M1 — toplam takilma (cubuk: ortalama, nokta: calistirma)")
    fig.tight_layout()
    fig.savefig(os.path.join(out_dir, "m1_stall.png"), dpi=120)
    plt.close(fig)

    # 3) Takilma dagilimi (CDF), senaryo basina birlestirilmis, log eksen.
    fig, ax = plt.subplots(figsize=(7, 4))
    for lab in labels:
        s = sorted(v for m in rows if m["label"] == lab for v in m["stalls"])
        if s:
            cdf = [j / len(s) for j in range(1, len(s) + 1)]
            ax.plot([max(v, 1) for v in s], cdf, label=lab, color=color[lab])
    ax.set_xscale("log")
    ax.set_xlabel("takilma (ms, log)"); ax.set_ylabel("birikimli oran")
    ax.set_title("M1 takilma CDF (tik basina)"); ax.legend(); fig.tight_layout()
    fig.savefig(os.path.join(out_dir, "m1_cdf.png"), dpi=120)
    plt.close(fig)

    print(f"Grafikler yazildi: {out_dir}/psi_some.png, m1_stall.png, m1_cdf.png")


def main():
    ap = argparse.ArgumentParser(description="Olcum verisini M1..M6 olarak analiz et")
    ap.add_argument("dirs", nargs="+", help="senaryo veri klasorleri (glob olabilir)")
    ap.add_argument("--out", default=None, help="grafiklerin yazilacagi klasor")
    args = ap.parse_args()

    paths = []
    for d in args.dirs:
        paths.extend(sorted(glob.glob(d)) if any(c in d for c in "*?[") else [d])
    paths = [p for p in paths if os.path.isdir(p)]
    if not paths:
        print("veri klasoru bulunamadi", file=sys.stderr)
        return 1

    rows = [analyze_dir(p) for p in paths]
    rows.sort(key=lambda m: m["label"])
    print_table(rows)
    summarize(rows)

    if args.out:
        make_charts(rows, args.out)
    return 0


if __name__ == "__main__":
    sys.exit(main())
