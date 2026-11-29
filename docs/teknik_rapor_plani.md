# Teknik Rapor Planı (`technical_report.pdf`)

- **Hedef uzunluk:** 14–18 sayfa (A4, 11 pt; şekil ve tablolar dahil, ekler hariç).
- **Başlıklar:** Aşama 2 dokümanındaki **sırayla ve aynı adlarla** verilir; değerlendiren kişi bunları arayacaktır.
- **Yazım aracı:** Word; başlık stilleri kullanılır, içindekiler otomatik üretilir. Aşama 1 önerisiyle aynı görünümde olması iyi olur.

## 1. Bölümler
| # | Başlık | İçerik | Kaynaklar (depoda) | Yazan |
|---|---|---|---|---|
| 0 | Kapak ve içindekiler | Proje adı, ders, tarih, üyeler, öğrenci numaraları | — | Melih |
| 1 | Proje başlığı ve grup üyeleri | Ad, soyad, numara; her üyenin bir cümlelik rolü | — | Melih |
| 2 | Problem ve amaç | Düşük RAM'li okul/kurum cihazları; thrashing; Pardus 25 varsayılanında zram kapalı (ön inceleme); kullanım senaryosu (öneriden) | Aşama 1 önerisi §2, ön inceleme çıktıları | Melih |
| 3 | Projenin kapsamı ve katkısı | Geliştirilen işlevler; mevcut araçlar tablosu (zram-tools, zram-generator, earlyoom, systemd-oomd, nohang, senpai, lmkd; lisanslarıyla); net katkı: "öldürmeden önce sıkıştır ve dondur, odaktakini koru"; **Aşama 1'den farklar** (§3 aşağıda) | Öneri §3, README | Melih + Furkan |
| 4 | Teknik yaklaşım | C (servis) ve Python (ajan, arayüz) seçimi; kullanılan çekirdek arayüzleri: PSI tetikleyicisi, zram (`hot_add`, `swapon`), cgroup v2 (`cgroup.freeze`, `memory.reclaim`); `epoll`, `signalfd`, `timerfd`; GTK 3, libwnck; polkit (`pkcheck`); `.deb` | `src/zperfd/*.h` açıklamaları, README | Furkan |
| 5 | Sistem mimarisi | **Şekil 1** mimari; bileşenler ve ilişkileri; IPC protokolü özeti (Unix soketi, `SO_PEERCRED`, odak/olay/ayar komutları); **Şekil 2** cgroup yerleşimi | [ipc-protocol.md](ipc-protocol.md), `src/zperfd/main.c`, `cgroup.h` | Furkan |
| 6 | Gerçekleştirim | Olay döngüsü; PSI ile kademe sınıflandırma (B-M04: düşük eşikli uyandırma + `avg10`); politika (kademe 1: odakta olmayanlara reclaim; kademe 2: kurban seçimi, **önce sıkıştır sonra dondur**, B-M02); periyodik çözme (`thaw_max_frozen_sec`); profiller; ses algılama; güvenlik (kendini dondurmama B-M01, `ZPERF_PROTECT` B-M10, PID sahipliği, polkit). **Karşılaşılan problemler:** B-M01, B-M02, B-M04, B-M05, **B-M11** (sorun → neden → çözüm → kanıt) | [bulgular.md](bulgular.md), `policy.c`, `cgroup.c`, CHECKLIST | Furkan (B-M11: Melih) |
| 7 | Test ve değerlendirme | Test ortamı; birim testleri (6/6), uçtan uca test (GEÇTİ) ve **Şekil 3** zaman serisi; A–D ölçüm yöntemi ve öneriyle eşleştirme; **Tablo** M1–M6; **Şekil 4–5** (`analyze.py` grafikleri); hedeflerle karşılaştırma (H1–H4); geçerlilik tehditleri | [olcum_plani.md](olcum_plani.md), `rapor/`, `pressure-sonuc/` | Melih (yorum: ikisi) |
| 8 | Grup çalışması | Üye başına geliştirme ve test görevleri (dosya adlarıyla); nasıl birlikte çalışıldı (dallar, PR #1 incelemesi) | git geçmişi, CHECKLIST | Her üye kendi satırını |
| 9 | Sonuç ve kısıtlar | Ne çalışıyor; hedefler; bilinen hatalar; kısıtlar (README listesi); gelecek çalışmalar (Wayland/GNOME, kademe 3, writeback, gerçek donanım, TEKNOFEST) | README "Bilinen kısıtlar", bulgular §2 | Furkan + Melih |
| 10 | Kaynaklar ve yapay zekâ kullanımı | Kaynakça; açık kaynak bileşenler ve lisanslar; yapay zekâ araçları, amaçları, nasıl doğrulandığı | README lisans tablosu, §4 aşağıda | Melih |

## 2. Şekil ve tablo listesi
| No | İçerik | Nasıl üretilecek | Sorumlu |
|---|---|---|---|
| Şekil 1 | Mimari: zperfd (epoll döngüsü: PSI, sinyal, zamanlayıcı, soket; modüller psi/zram/cgroup/policy/applist/profile/audio/ipc) ↔ ajan (libwnck) ↔ arayüz (GTK) ↔ çekirdek arayüzleri | draw.io; Aşama 1 önerisindeki şema `main`'e göre güncellenir | Furkan |
| Şekil 2 | cgroup yerleşimi: XFCE'de önce tek `session-N.scope`, sonra `user-<uid>.slice/zperf/app-<ad>`; PR #1 öncesi kök düzey `zperf.slice` hatası | `systemd-cgls` ekran görüntüsü veya çizim | Melih |
| Şekil 3 | Uçtan uca test zaman serisi: A ve B'nin belleği, PSI, dondurma anı | `pressure-sonuc/timeline.csv` → küçük bir matplotlib betiği | Melih |
| Şekil 4 | A–D PSI zaman serisi | `analyze.py` → `psi_some.png` | Melih |
| Şekil 5 | A–D M1 takılma (bar ve CDF) | `analyze.py` → `m1_stall.png`, `m1_cdf.png` | Melih |
| Tablo 1 | Mevcut araçlar ve fark | Öneri §3 | Melih |
| Tablo 2 | Aşama 1'den farklar | §3 aşağıda | Furkan |
| Tablo 3 | Test özeti (birim, uçtan uca, elle) | CHECKLIST, test çıktıları | Melih |
| Tablo 4 | M1–M6, A–D (ortalama ± sd, her çalıştırma) | `analyze.py` | Melih |
| Tablo 5 | Görev dağılımı | git geçmişi | İkisi |

## 3. Aşama 1'den farklar (raporda gerekçeleriyle yazılacak)
| Önerideki | Gerçekleştirilen | Gerekçe |
|---|---|---|
| Uygulamalar kendi alt ağacında (öneri: `zperf.slice`) | `user-<uid>.slice/zperf/app-<ad>`; bırakılırken eski yerine | B-M11: kök düzeyde polkit ve oturum bozuluyordu (PR #1) |
| Kurban: en uzun süredir odaksız ve en çok bellek kullanan | `pick_victim`: bellek ağırlıklı seçim | B-M07; tasarım kararı (gerekçesi Furkan'dan) |
| Ölçüm yapılandırmaları A–D ve M1–M6 | `run.sh` / `analyze.py` tanımları | [olcum_plani.md](olcum_plani.md) §2–3; asıl karşılaştırma C/D ile B |
| Önerinin M3 (sekme sayısı) ve M6 (dönüş süresi) ölçümleri | M3 ölçülmedi; M6 elle | Sentetik, sabit boyutlu yük |
| Ses algılama ajanda | Serviste (`audio.c`, `pactl`) | Uygulama tercihi; PipeWire doğrulaması K6 |
| Hedef "Pardus 25.0" | Pardus 25.2 üzerinde test edildi | Sanal makine ve kurulu sistem 25.2 |
| Takvim 18 Aralık'a kadar | Teslim 7 Aralık | Aşama 2 tarihi |

## 4. Yapay zekâ kullanımı (bölüm 10 için taslak)
Kayıt edilecekler. **Her üye kendi kullanımını eklemeli.**
- **Gemini:** Proje fikri araştırması, ilk öneri taslağı.
- **Claude** (Melih):
  - fikir listesi; öneri analizi ve revizyonu; çalışma rehberi;
  - ön inceleme betiği; lisans doğrulama;
  - Aşama 2 dokümanları;
  - polkit/oturum hatasının teşhisi ve PR #1'deki `cgroup.c` düzeltmesi.

  Düzeltme, önce sanal makinede elle doğrulandı, sonra birim ve uçtan uca testlerle Pardus'ta denendi.
- **Furkan'ın kullanımı:** [doldurulacak]

Taslak paragraf:
> Projede yapay zekâ araçlarından fikir araştırması, teknik analiz, belge hazırlama ve [kodlama amaçları] için yararlanılmıştır. Yapay zekâ çıktıları doğrudan kullanılmamış; teknik iddialar çekirdek belgeleri, man sayfaları ve Debian telif dosyaları gibi birincil kaynaklardan, kod değişiklikleri ise Pardus üzerinde testlerle doğrulanmıştır. Teslim edilen kodun tamamı grup üyelerince incelenmiş ve anlaşılmıştır.

## 5. Kaynakça başlangıç listesi
Eklemeden önce her kaynak açılıp yazar, başlık ve yıl bilgileri doğrulanmalı.
1. Arpaci-Dusseau, R. H., Arpaci-Dusseau, A. C. *Operating Systems: Three Easy Pieces*, bölüm 21–22.
2. Linux Kernel Documentation: *PSI – Pressure Stall Information*; *Control Group v2* (Memory, Freezer, Memory Ownership); *zram*.
3. Weiner, J. ve diğ. *TMO: Transparent Memory Offloading in Datacenters*, ASPLOS 2022; facebookincubator/senpai.
4. systemd ve logind belgeleri (`systemd.slice(5)`, `sd_pid_get_session(3)`); polkit (`pkcheck(1)`, `polkit(8)`).
5. Android lmkd; earlyoom; nohang; zram-tools; zram-generator.
