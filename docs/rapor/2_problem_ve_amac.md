# 2. Problem ve Amaç

## 2.1 Problem

Okullardaki etkileşimli tahtalar ve kamu kurumlarındaki eski bilgisayarlar gibi
düşük RAM'li cihazlarda, aynı anda birden fazla uygulama ve çok sayıda tarayıcı
sekmesi açıldığında fiziksel bellek dolar. Çekirdek bu durumda sayfaları yavaş
diske taşır; sistem çökmez, ama sürekli sayfa taşımakla meşgul olduğu için
(*thrashing*) dakikalarca tepkisiz kalır. Çekirdeğin bellek yetersizliği
işleyicisi (OOM killer) genellikle çok geç devreye girer ve hangi uygulamayı
kapatacağını kullanıcıya sormaz.

Teknik bilgisi olmayan öğretmen, öğrenci ve memurların bugün yaptığı tek şey
cihazı güç düğmesinden kapatıp açmaktır; kaydedilmemiş iş kaybolur.

Temiz bir Pardus 25.2 kurulumunda durumu inceledik: varsayılan kurulumda **zram
kapalıdır** (sistem doğrudan yavaş diske takas yapar) ve PSI'ya bakan bir OOM önleyici
çalışmaz. Yönetici `zram-tools` gibi bir paketi elle kurabilir, ama bu paketler
yalnızca açılışta sabit boyutlu bir zram kurar; **hangi uygulamanın belleğinin ne
zaman sıkıştırılacağına karar vermezler.** Ayrıca XFCE oturumunda tüm uygulamalar tek
cgroup'ta çalıştığı için, tek bir uygulamayı ayrı yönetmek ancak onu kendi cgroup'una
ayırmakla mümkündür.

**Bu durumun somut bedeli (kendi ölçümlerimiz).** Varsayılan yapılandırmayla (disk
takası, zram yok; 2 GB RAM'li makine) 1800 MB ek bellek yükü altında, ön plandaki
uygulama 120 sn'lik ölçüm boyunca toplam ortalama **316 sn** takıldı; en uzun tek
takılma ortalama **279 sn (~4,5 dk)** sürdü. Çekirdek hiçbir süreci öldürmedi; yani
sistem çökmedi ama dakikalarca yanıtsız kaldı — "çökmez ama dakikalarca tepkisiz
kalır" durumunun doğrudan kanıtı (ayrıntı: Bölüm 7).

## 2.2 Hedef kullanıcılar

Okullardaki ve kamu kurumlarındaki eski, düşük RAM'li Pardus cihazları ve bu
cihazları kullanan, teknik müdahale yapamayan son kullanıcılar (öğretmen, öğrenci,
memur). Birincil hedef ortam **Pardus 25 XFCE**'dir.

## 2.3 Kullanım senaryosu

Bir öğretmen derste tahtada tarayıcıdan bir eğitim videosu oynatıyor. Arka planda
bir PDF ders kitabı, LibreOffice'te bir sınav belgesi ve tarayıcıda 12 sekme açık.
Bellek dolunca video takılmaya başlıyor, dokunmatik ekran tepki vermiyor ve
öğretmen tahtayı yeniden başlatmak zorunda kalıyor; sınav belgesi kayboluyor.

**Z-Performans ile:** PSI, bellek baskısının yükseldiğini birkaç yüz milisaniye
içinde fark eder. Önce odakta olmayan uygulamaların soğuk sayfalarını zram'e iter;
baskı sürerse odakta olmayan uygulamalar arasında o an en çok bellek kullananı
(ör. LibreOffice) önce sıkıştırır, sonra dondurur. Video akmaya devam eder. Öğretmen LibreOffice'e geçtiğinde
uygulama çözülür ve belge kaybolmaz.

## 2.4 Amaç

Projenin amacı, düşük RAM'li Pardus cihazlarında bellek dolduğunda yaşanan
kilitlenmeleri azaltan, **hiçbir uygulamayı kapatmayan** bir sistem servisi
geliştirmektir. Servis, Linux çekirdeğinin üç mekanizmasını (zram, PSI, cgroup v2)
tek bir politika altında birleştirir: baskı altında, kullanıcının o an kullanmadığı
uygulamaların belleğini sıkıştırır ve gerekirse bu uygulamaları dondurur; kullanıcı
uygulamaya döndüğünde onu çözer.

Proje, İşletim Sistemleri dersinin sanal bellek, sayfalama, takas, sayfa değiştirme
politikaları ve süreç yönetimi konularının doğrudan bir uygulamasıdır.
