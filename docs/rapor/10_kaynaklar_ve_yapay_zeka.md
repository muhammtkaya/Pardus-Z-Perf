# 10. Kaynaklar ve Yapay Zekâ Kullanımı

## 10.1 Açık kaynak bileşenler ve lisansları

| Bileşen | Kullanım | Lisans |
|---|---|---|
| GTK 3 | Denetim arayüzü | LGPL-2.0+ / LGPL-2.1+ |
| PyGObject | Python'dan GTK ve libwnck | LGPL-2.1+ |
| libwnck 3 | Odaktaki pencere | LGPL-2.0+ |
| polkit (`pkcheck`) | Ayar komutlarının yetkilendirilmesi | LGPL-2.0+ |
| util-linux (`mkswap`, `swapon`) | zram takası | GPL-2.0+ |
| kmod (`modprobe`) | zram modülünü yükleme | LGPL-2.1+ (kütüphane); araçlar GPL-2.0+ |
| pycairo | Arayüz çizimi | LGPL-2.1 / MPL-1.1 |
| libnotify | Masaüstü bildirimleri | LGPL-2.1+ |
| stress-ng | Yalnızca testlerde yük | GPL-2.0+ |
| matplotlib | Yalnızca ölçüm grafikleri | Matplotlib (BSD uyumlu) |

Projenin kendi kodu **GPL-3.0-or-later** ile yayımlanmıştır; yukarıdaki lisanslarla
uyumludur. Tasarımda fikir kaynağı olarak yararlanılan ama **kodu kullanılmayan**
projeler: Meta senpai/TMO, Android lmkd.

## 10.2 Kaynakça

1. Arpaci-Dusseau, R. H., Arpaci-Dusseau, A. C. *Operating Systems: Three Easy
   Pieces*. Arpaci-Dusseau Books, 2018. Böl. 21–22 (fiziksel belleğin ötesi:
   mekanizmalar ve politikalar) — bu proje bu bölümlerin uygulamasıdır.
2. Linux Kernel Documentation (erişim: Aralık 2026): *PSI — Pressure Stall
   Information*; *Control Group v2* (Memory, Freezer); *zram*.
   (<https://docs.kernel.org/>)
3. Weiner, J. ve diğ. *TMO: Transparent Memory Offloading in Datacenters*,
   ASPLOS 2022 (`facebookincubator/senpai`).
4. systemd/logind ve polkit belgeleri (`systemd.slice(5)`, `pkcheck(1)`).
5. Karşılaştırılan araçlar: Android lmkd, earlyoom, nohang, zram-tools,
   zram-generator.
6. Tene, G. *How NOT to Measure Latency* (ölçüm yöntemi, Bölüm 7.3).

## 10.3 Yapay zekâ kullanımı

Projede yapay zekâ araçlarından fikir araştırması, teknik analiz, belge hazırlama ve
**kod yazımında** yararlanılmıştır. Yapay zekânın ürettiği her kod değişikliği ayrı
bir pull request olarak sunulmuş, Pardus 25.2 üzerinde elle, birim testleriyle ve
uçtan uca testle denendikten sonra birleştirilmiştir. Teknik iddialar çekirdek
belgeleri, man sayfaları ve Debian telif dosyaları gibi birincil kaynaklarla
karşılaştırılmıştır. Yapay zekânın önerdiği teşhislerden ölçümle çürütülenler raporda
olduğu gibi verilmiştir. Teslim edilen kodun tamamı grup üyelerince incelenmiş ve
anlaşılmıştır.

- **İlk fikir araştırması:** Gemini (proje fikri ve ilk öneri taslağı).
- **Melih Türker:** C servis çekirdeği, ölçüm düzeneği ve analiz betikleri,
  oturum/kimlik düzeltmesi ve son düzeltmeler — Claude ile geliştirildi, her değişiklik
  Pardus'ta çalıştırılıp doğrulandı.
- **Muhammed Furkan Kaya:** kullanıcı tarafı bileşenler (odak ajanı ve GTK arayüzü) —
  yapay zekâ (Claude) yardımıyla geliştirildi, Pardus'ta çalıştırılıp doğrulandı.
