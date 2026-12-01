# 8. Grup Çalışması

> **Taslak.** Görev dağılımı, Aşama 1 önerisindeki iş bölümüne ve git geçmişine
> dayanır. Her üye kendi satırındaki ayrıntıyı ve kişisel katkı cümlesini kendisi
> yazmalıdır. Kaynaklar: git geçmişi (PR #1–#15), [CHECKLIST.md](../../CHECKLIST.md),
> [asama2_plani.md](../asama2_plani.md).

## 8.1 Görev dağılımı

Geliştirme görevleri, önerideki bölünmeye göre yürütülmüştür: Üye 1 çekirdek
arayüzlerine erişen C servisini, Üye 2 kullanıcı tarafındaki Python bileşenlerini,
IPC/paketlemeyi ve test–ölçüm düzeneğini üstlenmiştir.

**Tablo 5 — Üye başına geliştirme ve test görevleri**

| Alan | Üye | İlgili dosyalar |
|---|---|---|
| Servis iskeleti, olay döngüsü | Furkan | `src/zperfd/main.c`, `log.c`, `util.c` |
| PSI izleme ve kademe sınıflandırma | Furkan | `src/zperfd/psi.c/.h` |
| zram kurulumu/sökme | Furkan | `src/zperfd/zram.c/.h` |
| cgroup taşıma, dondurma, `memory.reclaim` | Furkan | `src/zperfd/cgroup.c/.h` |
| Politika motoru, kurban seçimi, profiller | Furkan | `src/zperfd/policy.c/.h`, `applist.c`, `profile.c`, `audio.c` |
| Unix soket sunucusu (servis tarafı) | Furkan | `src/zperfd/ipc.c/.h` |
| systemd birimi, `ExecStopPost` güvenlik ağı | Furkan | `systemd/zperfd.service` |
| Etkileşim yoklayıcısı (M1 ölçeri) | Furkan | `tests/prober/interaction_prober.c` |
| Servis birim ve hata durumu testleri | Furkan | `tests/unit/test_*.c`, `tests/run-unit-tests.sh` |
| Odak ajanı (libwnck) | Melih | `src/agent/` (`focus.py`, `ipc.py`, `notify.py`, `main.py`) |
| GTK 3 denetim arayüzü | Melih | `src/gui/` (`window.py`, `main.py`) |
| IPC protokolü ve istemci | Melih | `docs/ipc-protocol.md`, `src/agent/zperf_agent/ipc.py` |
| polkit eylemi ve yetkilendirme | Melih | `polkit/org.pardus.zperf.policy` |
| `.deb` paketleme ve kurulum belgesi | Melih | `packaging/debian/*`, `README.md` |
| Test düzeneği (VM, disk/CPU kısıtı, yük betiği) | Melih | `tests/load/workload.sh`, `pressure-e2e.sh` |
| Karşılaştırmalı ölçüm, analiz ve grafikler | Melih | `tests/measure/run.sh`, `tests/analysis/analyze.py`, `docs/olcum_plani.md` |

Ortak hazırlananlar: proje önerisi, bu teknik rapor, demo senaryosu ve video.

## 8.2 Nasıl birlikte çalışıldı

- **Sürüm kontrolü:** Proje GitHub'da (`muhammtkaya/Pardus-Z-Perf`) geliştirildi.
  Her değişiklik ayrı bir dalda (`belge/...`, `duzeltme/...`, `olcum/...`) hazırlanıp
  `main`'e **pull request** ile alındı (PR #1–#15). Böylece her değişiklik
  birleştirilmeden önce diğer üye tarafından incelendi.
- **Karşılıklı kod incelemesi:** Üyeler birbirlerinin kodunu inceledi; örneğin cgroup
  yerleşimini düzelten PR #1 (B-M11) hem servis hem IPC/polkit tarafını etkilediği için
  birlikte ele alındı.
- **Bulgu kaydı:** Çalışan koddan ve canlı testlerden çıkan bulgular
  [docs/bulgular.md](../bulgular.md) içinde ortak tutuldu (B-M01…B-M20); teknik raporun
  "Gerçekleştirim" ve "Sonuç ve kısıtlar" bölümlerinin kaynağı budur.
- **Test ve doğrulama:** Her haftanın işlevi Pardus 25.2 üzerinde test edildi; ölçümler
  sanal makinede alınıp birlikte yorumlandı.

## 8.3 Kişisel katkı özetleri

> Her üye, projeye kendi bakışından bir paragraf yazar: üstlendiği bileşen, karşılaştığı
> en önemli teknik zorluk ve nasıl çözdüğü.

- **Muhammed Furkan Kaya:** [doldurulacak — servis, çekirdek arayüzleri, politika;
  en öğretici bulgu olarak B-M01/B-M05.]
- **Melih Türker:** [doldurulacak — ajan/arayüz, IPC/polkit, ölçüm düzeneği ve analiz;
  en öğretici bulgu olarak B-M11 ve ölçüm yöntemine dair dersler (B-M15).]
