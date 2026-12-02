# 10. Kaynaklar ve Yapay Zekâ Kullanımı

## 10.1 Açık kaynak bileşenler ve lisansları

| Bileşen | Kullanım | Lisans |
|---|---|---|
| GTK 3 | Denetim arayüzü | LGPL-2.0+ / LGPL-2.1+ |
| PyGObject | Python'dan GTK ve libwnck | LGPL-2.1+ |
| libwnck 3 | Odaktaki pencere | LGPL-2.0+ |
| polkit (`pkcheck`) | Ayar komutlarının yetkilendirilmesi | LGPL-2.0+ |
| util-linux (`mkswap`, `swapon`) | zram takası | GPL-2.0+ |
| stress-ng | Yalnızca testlerde yük | GPL-2.0+ |
| kmod (`modprobe`) | zram modülünü yükleme | LGPL-2.1+ (kütüphane); araçlar GPL-2.0+ |
| pycairo | Arayüz çizimi (PyGObject bağımlılığı) | LGPL-2.1 / MPL-1.1 (ikili lisans) |
| libnotify | Masaüstü bildirimleri | LGPL-2.1+ |
| matplotlib | Ölçüm grafikleri (yalnızca analizde) | Matplotlib lisansı (BSD uyumlu, PSF tabanlı) |

Projenin kendi kodu **GPL-3.0-or-later** ile yayımlanmıştır; yukarıdaki lisanslarla
uyumludur. Lisanslar, teslimden önce her paketin `/usr/share/doc/<paket>/copyright`
dosyasıyla teyit edilecektir (K4). Tasarımda fikir kaynağı olarak yararlanılan ama
**kodu kullanılmayan** projeler: Meta senpai/TMO, Android lmkd.

## 10.2 Kaynakça

1. Arpaci-Dusseau, R. H., Arpaci-Dusseau, A. C. *Operating Systems: Three Easy
   Pieces*. Arpaci-Dusseau Books, 2018. Böl. 21–22 (sanal belleğin ötesi:
   mekanizmalar ve politikalar).
2. Linux Kernel Documentation (erişim: Aralık 2026): *PSI — Pressure Stall
   Information* (<https://docs.kernel.org/accounting/psi.html>); *Control Group v2*
   — Memory, Freezer, Memory Ownership (<https://docs.kernel.org/admin-guide/cgroup-v2.html>);
   *zram* (<https://docs.kernel.org/admin-guide/blockdev/zram.html>).
3. Weiner, J. ve diğ. *TMO: Transparent Memory Offloading in Datacenters*, ASPLOS 2022;
   `facebookincubator/senpai`.
4. systemd ve logind belgeleri (`systemd.slice(5)`, `sd_pid_get_session(3)`); polkit
   (`pkcheck(1)`, `polkit(8)`).
5. Android lmkd; earlyoom; nohang; zram-tools; zram-generator (karşılaştırılan araçlar).
6. Tene, G. *How NOT to Measure Latency* (coordinated omission; Bölüm 7.3).

## 10.3 Yapay zekâ kullanımı

Yapay zekâ araçları yalnızca fikir ve belge aşamasında değil, **kod yazımında da**
kullanılmıştır; aşağıda hangi işte kullanıldığı ayrı ayrı belirtilmiştir. Yapay
zekânın ürettiği her kod değişikliği ayrı bir dalda pull request olarak sunulmuş,
Pardus 25.2 üzerinde (sanal makinede) elle, birim testleriyle ve uçtan uca testle
denendikten sonra birleştirilmiştir. Teknik iddialar çekirdek belgeleri, man sayfaları
ve Debian telif dosyaları gibi birincil kaynaklarla karşılaştırılmıştır. Yapay
zekânın önerdiği teşhislerin ikisi ölçümle çürütülmüş ve bu sonuçlar raporda olduğu
gibi verilmiştir (B-M16'nın ilk varsayımı, B-M17; Bölüm 7.5). Teslim edilen kodun
tamamı grup üyelerince incelenmiş ve anlaşılmıştır.

- **Gemini:** Proje fikri araştırması ve ilk öneri taslağı.
- **Claude** (Melih), Aşama 1 ve Aşama 2'nin başı: fikir listesi; öneri analizi ve
  revizyonu; çalışma rehberi; ön inceleme betiği; lisans doğrulama; Aşama 2
  dokümanları; polkit/oturum hatasının (B-M11) teşhisi ve PR #1'deki `cgroup.c`
  düzeltmesi.
- **Claude** (Melih), ölçüm ve son düzeltmeler (PR #3–#15). Kodu Claude yazdı,
  Melih Pardus'ta çalıştırıp sonuçları geri bildirdi:
  - **Ölçüm düzeneği:** `tests/measure/run.sh` (yük süreçlerinin servise
    bildirilmesi, baskı altında süreç açmayan veri toplayıcı, E senaryosu) ve
    `tests/analysis/analyze.py` (toplam takılma ölçütü, senaryo özetleri, grafikler).
  - **Ölçüm sonuçlarının yorumu ve teşhis:** B-M15–B-M17; `docs/olcum_plani.md`
    §8–§12.
  - **Servis değişiklikleri (`src/zperfd/`):**
    - kendini koruma (`mlockall`, nice, `oom_score_adj`);
    - kademe 2'de periyodik çözmenin ertelenmesi (B-M16);
    - zaman damgalı günlük ve `--no-reclaim` teşhis seçeneği;
    - `--cleanup` ve systemd `ExecStopPost` güvenlik ağı (I-01, B-M18);
    - yeniden açılan uygulamada yeni sürecin uygulamanın grubuna alınması (B-M19 servis tarafı);
    - elle çözülen uygulamaya 60 sn koruma (B-M20).
  - **Belgeler:** README güncellemeleri, `docs/bulgular.md`'deki B-M15–B-M20
    kayıtları, K4 kontrol listesi, bu raporun Bölüm 7'si ve diğer bölümlerin koda
    göre gözden geçirilmesi.
<!-- Furkan: Bu, resmî YZ beyanıdır; yalnızca gerçekten senin yaptığın kullanımı
     bırak. Kullandığın aracı (Claude/Gemini) ve kapsamı kendi ifadenle doğrula. -->
- **Yapay zekâ ([araç: Furkan doldurur]) (Furkan), kullanıcı tarafı bileşenler.**
  Kodu yapay zekâ yardımıyla geliştirdim, Pardus 25.2'de çalıştırıp doğruladım:
  - **Odak ajanı (`src/agent/`):** libwnck ile odak izleme, soket istemcisi ve
    yeniden bağlanma, masaüstü bildirimleri.
  - **Denetim arayüzü (`src/gui/`):** GTK 3 pencere, baskı/kademe göstergesi, profil
    seçimi, aç/kapat ile "asla dondurma"/"Çöz" denetimleri.
  - **Panel/menü pencerelerinin yönetime alınmaması** (`focus.py`, B-M19 ajan tarafı).

**Taslak paragraf (rapora):**
> Projede yapay zekâ araçlarından fikir araştırması, teknik analiz, belge hazırlama ve
> kod yazımı için yararlanılmıştır. Yapay zekânın ürettiği kod değişiklikleri pull
> request olarak sunulmuş ve Pardus üzerinde elle, birim ve uçtan uca testlerle
> denendikten sonra birleştirilmiştir. Teknik iddialar birincil kaynaklarla
> karşılaştırılmış, yapay zekânın önerdiği ve ölçümle çürütülen teşhisler de raporda
> belirtilmiştir. Teslim edilen kodun tamamı grup üyelerince incelenmiş ve
> anlaşılmıştır.
