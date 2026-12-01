# 10. Kaynaklar ve Yapay Zekâ Kullanımı

> **Taslak.** Her üye kendi yapay zekâ kullanımını eklemeli. Her kaynak eklenmeden
> önce açılıp yazar, başlık ve yıl doğrulanmalı. Lisanslar
> [README](../../README.md) "Bağımlılıklar ve lisanslar" tablosundan.

## 10.1 Açık kaynak bileşenler ve lisansları

| Bileşen | Kullanım | Lisans |
|---|---|---|
| GTK 3 | Denetim arayüzü | LGPL-2.0+ / LGPL-2.1+ |
| PyGObject | Python'dan GTK ve libwnck | LGPL-2.1+ |
| libwnck 3 | Odaktaki pencere | LGPL-2.0+ |
| polkit (`pkcheck`) | Ayar komutlarının yetkilendirilmesi | LGPL-2.0+ |
| util-linux (`mkswap`, `swapon`) | zram takası | GPL-2.0+ |
| stress-ng | Yalnızca testlerde yük | GPL-2.0+ |
| kmod, pycairo, libnotify, matplotlib | Modül yükleme, çizim, bildirim, ölçüm grafikleri | [doğrulanacak] |

Projenin kendi kodu **GPL-3.0-or-later** ile yayımlanmıştır; yukarıdaki lisanslarla
uyumludur. Tasarımda fikir kaynağı olarak yararlanılan ama **kodu kullanılmayan**
projeler: Meta senpai/TMO, Android lmkd.

## 10.2 Kaynakça

1. Arpaci-Dusseau, R. H., Arpaci-Dusseau, A. C. *Operating Systems: Three Easy
   Pieces*, böl. 21–22 (sanal bellek, takas). [sürüm/yıl doğrulanacak]
2. Linux Kernel Documentation: *PSI — Pressure Stall Information*; *Control Group v2*
   (Memory, Freezer, Memory Ownership); *zram*. [erişim tarihi eklenecek]
3. Weiner, J. ve diğ. *TMO: Transparent Memory Offloading in Datacenters*, ASPLOS 2022;
   `facebookincubator/senpai`.
4. systemd ve logind belgeleri (`systemd.slice(5)`, `sd_pid_get_session(3)`); polkit
   (`pkcheck(1)`, `polkit(8)`).
5. Android lmkd; earlyoom; nohang; zram-tools; zram-generator (karşılaştırılan araçlar).
6. Tene, G. *How NOT to Measure Latency* (coordinated omission; Bölüm 7.3).

## 10.3 Yapay zekâ kullanımı

Yapay zekâ çıktıları doğrudan kullanılmamış; teknik iddialar çekirdek belgeleri, man
sayfaları ve Debian telif dosyaları gibi birincil kaynaklardan, kod değişiklikleri ise
Pardus üzerinde testlerle doğrulanmıştır. Teslim edilen kodun tamamı grup üyelerince
incelenmiş ve anlaşılmıştır.

- **Gemini:** Proje fikri araştırması ve ilk öneri taslağı.
- **Claude** (Melih): fikir listesi; öneri analizi ve revizyonu; çalışma rehberi; ön
  inceleme betiği; lisans doğrulama; Aşama 2 dokümanları; polkit/oturum hatasının
  (B-M11) teşhisi ve PR #1'deki `cgroup.c` düzeltmesi. Düzeltme önce sanal makinede
  elle, sonra birim ve uçtan uca testlerle Pardus'ta doğrulandı.
- **Üye 1 (Furkan) kullanımı:** [doldurulacak]

**Taslak paragraf (rapora):**
> Projede yapay zekâ araçlarından fikir araştırması, teknik analiz, belge hazırlama ve
> [kodlama amaçları] için yararlanılmıştır. Yapay zekâ çıktıları doğrudan kullanılmamış;
> teknik iddialar birincil kaynaklardan, kod değişiklikleri ise Pardus üzerinde
> testlerle doğrulanmıştır. Teslim edilen kodun tamamı grup üyelerince incelenmiş ve
> anlaşılmıştır.
