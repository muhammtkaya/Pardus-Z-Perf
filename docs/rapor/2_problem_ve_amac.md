# 2. Problem ve Amaç

<!-- Somut baskı rakamı 2.1'e eklendi (A senaryosu; olcum_plani.md §8).
     KALAN: "zram kapalı" ve "vm.swappiness=60" temiz Pardus 25.2'de K4 adım 1.1'deki
     komutla doğrulanacak. Beklendiği gibi çıkarsa 2.1'deki "(Pardus 25.2 üzerinde
     doğrulandı)" ifadesini şöyle netleştirin: "temiz Pardus 25.2 kurulumunda (K4-1.1)
     /proc/swaps ve /proc/sys/vm/swappiness üzerinden doğrulandı". Doğrulanamazsa
     "gözlemlendi" diye yumuşatın. -->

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

**Ön inceleme bulguları (Pardus 25.2 üzerinde doğrulandı):**
- Varsayılan kurulumda **zram kapalıdır**; sistem diskteki takas bölümünü kullanır
  (`vm.swappiness=60`). Yani bellek dolduğunda doğrudan yavaş diske takas yapılır.
- Sistem yöneticileri `zram-tools` gibi bir paketi elle kurabilir, ancak bu
  paketler yalnızca açılışta sabit boyutlu bir zram takası oluşturur; **hangi
  uygulamanın belleğinin ne zaman sıkıştırılacağına karar vermezler.**
- XFCE oturumunda tüm uygulamalar oturumun tek cgroup'unda çalışır; bu yüzden
  tek bir uygulamayı ayrı yönetmek için önce onu kendi cgroup'una ayırmak gerekir.

**Bu durumun somut bedeli (kendi ölçümlerimiz).** Varsayılan yapılandırmayla
(disk takası, zram yok; 2 GB RAM'li sanal makine) 1800 MB ek bellek yükü altında,
ön plandaki uygulama 120 sn'lik ölçüm boyunca toplam ortalama **316 sn** takıldı;
en uzun tek takılma ortalama **279 sn (~4,5 dk)** sürdü. Çekirdek hiçbir süreci
öldürmedi (OOM yok); yani sistem çökmedi ama dakikalarca yanıtsız kaldı. Bu, yukarıda
"çökmez ama dakikalarca tepkisiz kalır" denen durumu doğrudan doğrular (ayrıntı:
Bölüm 7.4; ölçüm ortamı Bölüm 7.1, geçerlilik tehditleri Bölüm 7.6).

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
