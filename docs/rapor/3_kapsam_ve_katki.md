# 3. Projenin Kapsamı ve Katkısı

## 3.1 Geliştirilen temel işlevler

1. **Olay güdümlü servis (`zperfd`, C):** Bellek baskısını PSI ile izler; sürekli
   yoklama yapmadan, baskı başladığı anda uyanır. Açılışta bir zram takas aygıtı kurar.
2. **İki kademeli bellek politikası:** Kademe 1'de odakta olmayan uygulamaların soğuk
   sayfaları zram'e boşaltılır; kademe 2'de en uygun kurban önce sıkıştırılır, sonra
   dondurulur.
3. **Odak farkındalığı:** Oturum ajanı (Python + libwnck) odaktaki pencereyi servise
   bildirir. Kullanıcının o an kullandığı uygulama korunur; diğerleri baskı altında
   sıkıştırılır/dondurulur, kullanıcı döndüğünde çözülür.
4. **Profiller ve grafik arayüz:** Dengeli / Ofis / Akıllı Tahta profilleri ve
   baskı/kademe gösteren, "asla dondurma" ve "Çöz" işlemlerini sunan GTK 3 arayüzü.
5. **Paketleme ve ölçüm:** Pardus için `.deb` paketi, kaynaktan derleme için Makefile
   ve karşılaştırmalı ölçüm düzeneği.

## 3.2 Mevcut araçlar ve farkları

Linux'ta bu alandaki hazır araçlar iki gruba ayrılır ve ikisi de bu problemi tam
çözmez:

| Araç türü | Örnek | Ne yapar | Eksiği |
|---|---|---|---|
| zram kuran araçlar | zram-tools, zram-generator, zramctl | Açılışta sabit boyutlu sıkıştırılmış takas kurar | Yalnızca mekanizma; **hangi uygulamanın** belleğini **ne zaman** sıkıştıracağına karar vermez |
| OOM önleyiciler | earlyoom, systemd-oomd, nohang | Baskı/boş bellek eşiğini izleyip bir süreci **öldürür** | Tek tepki öldürmek; kaydedilmemiş iş kaybolur; XFCE'de tek oturum cgroup'u yüzünden kaba taneli |

Sunucu dünyasında PSI geri beslemesiyle soğuk sayfaları proaktif iten araçlar vardır
(Meta'nın senpai/TMO çalışması), Android'de ise arka plan uygulamaları dondurulur
(lmkd). Ama bu yaklaşımlar masaüstüne ve **kullanıcının o an hangi uygulamayı
kullandığına** uyarlanmamıştır. (senpai ve lmkd yalnızca tasarım fikri kaynağıdır;
kodları kullanılmamıştır.)

## 3.3 Grubun net katkısı

zram, PSI ve cgroup mekanizmaları çekirdeğe aittir. Grubun özgün katkısı, bu
mekanizmaları **masaüstü kullanıcısının etkileşimini merkeze alan tek bir politikada
birleştirmektir:**

> Bellek baskısını ölçer, kullanıcının o an kullandığı uygulamayı korur ve bir
> uygulamayı **öldürmeden önce** sıkıştırıp dondurur; kullanıcı döndüğünde çözer.

Bu politikayı, onu kullanılabilir kılan servis + odak ajanı + arayüzü ve yalnız zram
ile karşılaştıran ölçümleri biz geliştirdik. Birincil hedef ortam Pardus 25 XFCE'dir.
