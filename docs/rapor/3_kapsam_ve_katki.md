# 3. Projenin Kapsamı ve Katkısı

## 3.1 Geliştirilen temel işlevler

1. **PSI tetikleyicilerine dayalı, olay güdümlü servis (`zperfd`, C):** Bellek
   baskısını `/proc/pressure/memory` üzerinden izler; sürekli yoklama yapmadan,
   baskı başladığı anda uyanır. Açılışta bir zram takas aygıtı kurar.
2. **Kademeli bellek politikası:** Kademe 1'de odakta olmayan uygulamaların soğuk
   sayfaları `memory.reclaim` ile zram'e itilir; kademe 2'de en uygun kurban önce
   sıkıştırılır, sonra `cgroup.freeze` ile dondurulur.
3. **Odak farkındalığı:** Oturum ajanı (`zperf-agent`, Python + libwnck) odaktaki
   pencereyi servise bildirir. Kullanıcının o an kullandığı uygulama korunur; diğer
   uygulamalar baskı altında sıkıştırılır/dondurulur, kullanıcı döndüğünde çözülür.
4. **Kullanım profilleri ve grafik arayüz:** Somut parametrelere bağlı profiller
   (Dengeli, Ofis, Akıllı Tahta) ve baskı/kademe gösteren, profil seçimi ve "asla
   dondurma" / "Çöz" işlemlerini sunan GTK 3 arayüzü (`zperf-gui`).
5. **Paketleme ve ölçüm:** Pardus için `.deb` paketi, kaynaktan derleme için
   Makefile ve yalnız zram'a karşı karşılaştırmalı ölçüm düzeneği.

## 3.2 Mevcut araçlar ve farkları (Tablo 1)

| Araç | Ne sağlar | Neyi karşılamaz |
|---|---|---|
| Linux zram modülü | RAM içinde sıkıştırılmış blok aygıtı | Yalnızca mekanizma; politikası yok |
| zramctl (util-linux) | zram aygıtını komut satırından kurar | Elle; izleme ve karar yok |
| zram-tools | Açılışta sabit ayarlı zram takası | Statik; baskıya ve odağa tepki vermez |
| zram-generator | systemd ile açılışta zram kurar | zram-tools ile aynı: yalnızca kurulum |
| earlyoom | Boş bellek eşiğin altına düşünce en büyük süreci öldürür | Tek tepki öldürmek; iş kaybolur |
| systemd-oomd | PSI'ya göre baskı yaratan cgroup'u öldürür | Öldürmeye dayanır; XFCE'de tek oturum cgroup'u yüzünden kaba taneli |
| nohang | Yapılandırılabilir, PSI destekli OOM önleyici | Öldürme/bildirim odaklı; dondurma ve proaktif sıkıştırma yok |
| senpai (Meta) | Sunucuda PSI geri beslemesiyle soğuk sayfaları proaktif iter | Sunucu/konteyner için; masaüstü odağı bilmez, dondurma yapmaz |
| Android lmkd | PSI ile baskıyı izler, arka plan uygulamalarını dondurur | Masaüstü Linux için değil |

senpai ve lmkd yalnızca **tasarım fikri kaynağı**dır; kodları kullanılmamıştır.

## 3.3 Grubun net katkısı

Masaüstü için mevcut araçlar ya yalnızca zram'i kurar ya da bellek dolunca süreç
öldürür. PSI'ye dayalı proaktif geri kazanım fikri sunucu tarafında (senpai)
kanıtlanmış, ancak masaüstüne ve kullanıcının etkileşimine uyarlanmamıştır.
Z-Performans bu boşluğu doldurur: **bellek baskısını ölçer, kullanıcının o an
kullandığı uygulamayı korur, ve öldürmeden önce sıkıştırır ve dondurur.**

zram, PSI ve cgroup mekanizmaları çekirdeğe aittir; grubun katkısı bu mekanizmaları
kullanan **politika, servis, odak farkındalığı, arayüz ve karşılaştırmalı
ölçümlerdir.**

## 3.4 Aşama 1 önerisinden farklar (Tablo 2)

Proje geliştirilirken, çalışan kodun ve ölçümlerin ortaya çıkardığı nedenlerle
öneriden bilinçli olarak sapılan noktalar (gerekçeler [bulgular.md](../bulgular.md)):

| Önerideki | Gerçekleştirilen | Gerekçe |
|---|---|---|
| Uygulamalar kök düzeyde `zperf.slice` altında | `user-<uid>.slice/zperf/app-<ad>`; bırakılırken eski yerine | B-M11: kök düzeyde polkit ve oturum bozuluyordu (PR #1) |
| Kurban: en uzun süredir odaksız **ve** en çok bellek kullanan | Odakta olmayan adaylar arasında anlık `memory.current`'ı en yüksek olan (`pick_victim`); odak geçmişi kullanılmaz | B-M07; tasarım kararı: odak geçmişini tutmak ek durum ve zamanlayıcı gerektirir, baskıyı en hızlı düşüren seçim ise o an en çok bellek tutan adaydır. Politika basitlik lehine yalnızca `memory.current`'a göre sadeleştirildi; odakta olan ve korunan uygulamalar zaten aday dışıdır. |
| Ölçüm A–D ve M1–M6 (öneri tanımları) | `run.sh`/`analyze.py` tanımları; asıl karşılaştırma C/D–B | [olcum_plani.md](../olcum_plani.md) §2–3 |
| M3 (sekme sayısı), M6 (dönüş süresi) otomatik | M3 ölçülmedi; M6 elle | Sentetik, sabit boyutlu yük |
| Ses çalan uygulamayı dondurmama (öneride ajanda ses algılama) | Özellik tamamen kaldırıldı; odaktaki dışında her uygulama dondurulabilir | Root servis, kullanıcının PipeWire ses oturumuna güvenilir erişemiyordu; sağladığı fayda belirsizdi. Arka planda medya oynatan bir uygulama dondurulsa bile kullanıcı ona dönünce 0–4 ms'de çözülür |
| Hedef "Pardus 25.0" | Pardus 25.2 üzerinde test edildi | Sanal makine ve kurulu sistem 25.2 |
