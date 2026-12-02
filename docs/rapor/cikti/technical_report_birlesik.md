---
title: "Pardus Z-Performans"
subtitle: "Bellek Baskısına Uyarlanan Bellek Yöneticisi — Teknik Rapor"
author:
  - "Muhammed Furkan Kaya (231101014)"
  - "Melih Türker (231101023)"
  - "TOBB Ekonomi ve Teknoloji Üniversitesi"
  - "Mühendislik Fakültesi, Bilgisayar Mühendisliği Bölümü"
  - "BİL461 İşletim Sistemleri"
  - "Dersi Veren: Kemal Bıçakçı"
date: "Aralık 2026"
lang: tr-TR
---

```{=openxml}
<w:p><w:r><w:br w:type="page"/></w:r></w:p>
```

```{=openxml}
<w:p><w:pPr><w:jc w:val="left"/></w:pPr><w:r><w:rPr><w:b/><w:sz w:val="32"/></w:rPr><w:t>İçindekiler</w:t></w:r></w:p>
<w:p><w:r><w:fldChar w:fldCharType="begin" w:dirty="true"/></w:r><w:r><w:instrText xml:space="preserve">TOC \o "1-2" \h \z \u</w:instrText></w:r><w:r><w:fldChar w:fldCharType="separate"/></w:r><w:r><w:t>İçindekiler tablosunu doldurmak için sağ tıklayıp "Alanı Güncelleştir" deyin.</w:t></w:r><w:r><w:fldChar w:fldCharType="end"/></w:r></w:p>
```



```{=openxml}
<w:p><w:r><w:br w:type="page"/></w:r></w:p>
```


# 1. Proje Başlığı ve Grup Üyeleri

**Proje başlığı:** Pardus Z-Performans — Bellek Baskısına Uyarlanan Bellek Yöneticisi

**Ders:** BİL461 İşletim Sistemleri (TOBB Ekonomi ve Teknoloji Üniversitesi, Mühendislik Fakültesi, Bilgisayar Mühendisliği Bölümü)

**Dersi veren:** Kemal Bıçakçı

| Üye | Öğrenci no | Bir cümlelik rol |
|---|---|---|
| Muhammed Furkan Kaya | 231101014 | Python odak ajanı (libwnck) ve GTK denetim arayüzü; C serviste politika ve cgroup modüllerine ortak katkı. |
| Melih Türker | 231101023 | C arka plan servisi `zperfd` çekirdeği (PSI, zram, Unix soket sunucusu, profiller), oturum/kimlik düzeltmesi ve polkit, `.deb` paketleme; test düzeneği, ölçümler ve veri analizi. |

Öneri, rapor, demo senaryosu ve video ortak hazırlanmıştır; her üye diğerinin kodunu
incelemiştir (ayrıntılı görev dağılımı Bölüm 8).


```{=openxml}
<w:p><w:r><w:br w:type="page"/></w:r></w:p>
```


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


```{=openxml}
<w:p><w:r><w:br w:type="page"/></w:r></w:p>
```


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


```{=openxml}
<w:p><w:r><w:br w:type="page"/></w:r></w:p>
```


# 4. Teknik Yaklaşım

## 4.1 Temel fikir: dersteki kavramların uygulaması

İşletim Sistemleri dersinde (sanal belleğin ötesi: mekanizmalar ve politikalar)
şunu öğrendik: fiziksel bellek dolduğunda işletim sistemi, yeni sayfalara yer açmak
için **sayfa değiştirme politikası** ile bazı sayfaları diske (**takas alanına**)
çıkarır. İyi bir politika (LRU) yakın zamanda kullanılan **sıcak sayfaları** bellekte
tutar, **soğuk sayfaları** çıkarır. Belleğe talep fiziksel belleği çok aşınca sistem
sürekli sayfa taşımakla meşgul olur; buna **thrashing (boşuna çalışma)** denir ve
ders kitabındaki çözümü "çalışan işlemlerin bir alt kümesini çalıştırmamaktır" —
yani talebi geçici olarak azaltmaktır.

Çekirdeğin kendi sayfa değiştirmesi **hangi uygulamanın** kullanıldığını bilmez:
baskı altında ön plandaki uygulamanın sıcak sayfalarını da diske iter, bu yüzden
kullanıcının baktığı uygulama donar. Z-Performans tam bu noktaya girer: aynı
kavramları **uygulama düzeyinde ve kullanıcının o an kullandığı uygulamanın
farkında olarak** uygular.

## 4.2 Kullanılan altı çekirdek mekanizması ve dersteki karşılığı

Servis, Linux çekirdeğinin altı mekanizmasını tek bir politika altında birleştirir.
Her biri dersteki bir kavramın doğrudan uygulamasıdır.

**1. PSI (Pressure Stall Information) — "bellek baskısını" ölçmek.**
`/proc/pressure/memory`, süreçlerin bellek beklerken ne kadar durakladığını (`some`,
`full`) yüzde olarak verir. Dersteki *bellek baskısı* kavramının çekirdekteki ölçülen
hâlidir. Belleğin tamamen dolmasını (ve OOM'u) beklemek yerine, baskı yükselir
yükselmez erken davranmak için kullanılır — dersteki "boş sayfa sayısı bir eşiğin
altına düşünce çalışan arka plan boşaltma işlemi" (swap/page daemon) fikri gibi.
Servis düşük eşikli bir tetikleyici yazıp `epoll` ile bekler; sürekli yoklama yapmaz,
baskı başlayınca uyanır.

**2. cgroup v2 + bellek denetleyicisi — uygulamayı ölçülebilir bir birim yapmak.**
Her uygulama kendi kontrol grubuna (`cgroup`) alınır. Böylece uygulamanın anlık
bellek kullanımı (`memory.current`) ayrı ayrı okunabilir ve politika **tek tek
uygulamalara** uygulanabilir. cgroup, politikanın üzerinde çalıştığı birimdir.

**3. memory.reclaim — soğuk sayfaları proaktif boşaltmak.**
Odakta olmayan bir uygulamanın cgroup'una `memory.reclaim` yazıldığında çekirdek, o
uygulamanın **soğuk sayfalarını** seçip takasa iter. Bu, dersteki **sayfa değiştirme
politikasının** proaktif ve uygulama-hedefli bir uygulamasıdır. Derste, işletim
sisteminin belleğin tamamen dolmasını beklemeyip boş sayfa sayısı bir eşiğin (düşük/
yüksek su işareti) altına inince arka planda sayfa boşaltan bir "swap/page daemon"
çalıştırdığını görmüştük; burada aynı mantık PSI baskısıyla tetiklenir. Sistem
kilitlenene kadar beklemek yerine, baskı yükselince arka plandaki uygulamaların soğuk
sayfaları önden boşaltılır; kullanıcının baktığı uygulamanın **çalışma kümesi (sıcak
sayfaları, zamansal yerellik)** bellekte tutulur.

**4. zram — RAM içinde sıkıştırılmış takas alanı.**
Boşaltılan soğuk sayfalar yavaş diske değil, RAM'de sıkıştırılmış bir **takas
alanına** (zram) gider. zram, dersteki takas alanının sıkıştırmalı bir biçimidir:
sayfayı çıkarmak diske yazmaktan çok daha ucuz olur, bu yüzden boşaltma pahalı
olmaktan çıkar. Servis açılışta bir zram aygıtı kurar (varsayılan: RAM'in %100'ü,
lz4).

**5. cgroup freezer — bir uygulamayı geçici olarak "çalıştırmamak".**
Baskı sürerse, odakta olmayan bir uygulama `cgroup.freeze` ile dondurulur: süreçleri
askıya alınır, artık CPU almaz ve yeni sayfa hatası üretmez. Bu, ders kitabının
thrashing çözümünün — "işlemlerin bir alt kümesini çalıştırmama" — doğrudan
uygulamasıdır. Donmuş uygulama sayfa talebini durdurduğu için thrashing döngüsü
kırılır. Hiçbir uygulama kapatılmaz; yalnızca duraklatılır.

**6. Kurban seçimi — LRU benzeri, odak farkında bir sayfa değiştirme politikası.**
Hangi uygulamanın sıkıştırılacağı/dondurulacağı kararı, politikanın kalbidir ve
doğrudan dersteki **sayfa değiştirme politikalarıyla** ilişkilidir. Derste gördüğümüz
politikalar — en az ıskayı veren ama gerçekleştirilemeyen **OPT**, basit ama sayfanın
önemini gözetmeyen **FIFO** (ve Belady anomalisi), geçmişi kullanan **LRU/LFU**, ve
LRU'yu bir "kullanım biti" ile yaklaşık uygulayan **Saat (Clock)** algoritması — hepsi
"hangi birim çıkarılmalı?" sorusuna farklı yanıtlardır. Z-Performans aynı soruyu
**sayfa yerine uygulama** düzeyinde sorar ve ölçüt olarak **yeniliği (recency)**
kullanır: kullanıcının o an baktığı uygulama, LRU'daki en sıcak sayfa gibi **asla**
seçilmez (çalışma kümesi korunur); kurban, geri kalanlar arasından seçilir. Tam bir
LRU sırası tutmak yerine — tıpkı Clock algoritmasının LRU'ya bir bitle yaklaşması gibi
— biz "odakta mı?" bilgisini bir yaklaşım olarak kullanır, odakta olmayanlar arasından
o an en çok bellek kullananı seçeriz (baskıyı en hızlı düşüren aday).

Özetle politika iki kademelidir: baskı yükselince **kademe 1**'de arka plandaki
uygulamaların soğuk sayfaları zram'e boşaltılır (3+4); baskı sürerse **kademe 2**'de
seçilen kurban önce sıkıştırılır, sonra dondurulur (5+6). Kullanıcı bir uygulamaya
döndüğünde o uygulama hemen çözülür.

## 4.3 Destekleyici sistem bileşenleri

Çekirdek mekanizmalarının yanında, sistemi bir araya getiren birkaç destekleyici
bileşen vardır: üç süreç (root servis `zperfd`, kullanıcı oturumundaki odak ajanı ve
GTK arayüzü) `/run/zperf.sock` Unix soketi üzerinden **satır tabanlı JSON** ile
haberleşir; yetkilendirme `SO_PEERCRED` (istemcinin uid/pid'i) ve ayar komutları için
polkit (`org.pardus.zperf.manage`, etkin yerel oturuma parolasız) ile yapılır; odak
ajanı odaktaki pencereyi **libwnck** ile izleyip servise bildirir; arayüz baskıyı,
kademeyi ve yönetilen uygulamaları gösterip profil/aç-kapat/"asla dondurma"/"Çöz"
işlemlerini sunar; **profiller** (Dengeli, Ofis, Akıllı Tahta) eşikleri çalışma
zamanında ayarlar; servis kendini baskıdan korumak için sayfalarını bellekte kilitler
(`mlockall`) ve önceliğini yükseltir (`nice −10`, düşük OOM puanı). Bunlar politikanın
çekirdek mekanizmalarını kullanılabilir kılan altyapıdır; raporun odağı 4.2'deki altı
mekanizmadır.

## 4.4 Dil ve dağıtım

Servis, çekirdek arayüzlerine (sysfs, procfs, cgroupfs) root yetkisiyle doğrudan
erişmek ve düşük bellek ayak izi (RSS ~2–3 MB) için **C11** ile yazıldı. Kullanıcı
tarafındaki odak ajanı ve arayüz, Pardus'un masaüstü yığınıyla uyumlu olduğu ve
libwnck/GTK'ya en doğrudan erişimi verdiği için **Python 3 + GTK 3/libwnck** ile
yazıldı. Kurulum ve ölçüm betikleri **Bash**'tir. Proje kodu **GPL-3.0-or-later** ile
yayımlanır; kullanılan kütüphanelerin lisanslarıyla uyumludur (Bölüm 10). Pardus için
bir **`.deb`** paketi üretilir (systemd birimi, polkit eylemi, profiller, menü ve
autostart kayıtlarıyla birlikte); kaynaktan `make && sudo make install` yolu da
desteklenir.


```{=openxml}
<w:p><w:r><w:br w:type="page"/></w:r></w:p>
```


# 5. Sistem Mimarisi

## 5.1 Bileşenler

Sistem üç süreçten oluşur:

- **`zperfd` (C, root, systemd servisi):** Çekirdek arayüzlerine erişen çekirdek
  bileşen. Alt modülleri: `psi` (baskı izleme), `zram` (aygıt kurulumu/sökme),
  `cgroup` (taşıma, dondurma, reclaim), `policy` (kademe kararları, kurban seçimi),
  `applist` (yönetilen uygulama kaydı), `profile` (çalışma zamanı ayarları),
  `ipc` (soket sunucusu).
- **`zperf-agent` (Python, kullanıcı oturumu):** libwnck ile odaktaki pencereyi ve
  PID'i izler, her odak değişimini servise bildirir; servisten gelen dondurma/çözme
  olaylarını masaüstü bildirimine çevirir. Oturum açılışında otomatik başlar.
- **`zperf-gui` (Python + GTK 3, kullanıcı oturumu):** Bellek baskısını ve kademeyi,
  yönetilen uygulamaları gösterir; profil seçimi, aç/kapat, "asla dondurma" ve "Çöz"
  işlemlerini sunar.

**Şekil 1** bileşenleri ve eriştikleri çekirdek arayüzlerini gösterir.

![](sekil/sekil1_mimari.png)

**Şekil 1.** Sistem mimarisi: `zperfd` servisi, odak ajanı ve denetim arayüzü, aralarındaki Unix soketi ve kullanılan çekirdek arayüzleri.

**Şekil 1.** Sistem mimarisi. Kullanıcı oturumundaki ajan ve arayüz, tek satırlık
JSON ile Unix soketi üzerinden root servise bağlanır; servis tek thread'li bir `epoll`
döngüsüyle PSI, sinyal, zamanlayıcı ve soket olaylarını birlikte bekler ve çekirdek
arayüzlerine (cgroup, zram, /proc) erişir.

## 5.2 Bileşenler arası ilişki

İstemciler (ajan ve arayüz) ile servis **aynı bağlantıdan** hem komut gönderir hem
servisin ittiği olayları (`frozen`/`thawed`) okur. Odak ajanı odak değişimlerini,
arayüz ise kullanıcı komutlarını (profil, aç/kapat, "asla dondurma", "Çöz") gönderir;
servis durum ve olay yanıtlarını geri yazar.

## 5.3 Uygulamaların gruplanması

XFCE / X11 oturumunda tüm uygulamalar başlangıçta oturumun tek cgroup'unda çalışır.
Tek bir uygulamayı ayrı ölçüp dondurabilmek için servis, odak bilgisinden gelen
sürecin ağacını **kullanıcının kendi dilimi altındaki** bir gruba
(`user.slice/user-<uid>.slice/zperf/app-<ad>`) taşır; uygulama bırakılırken eski
oturum grubuna geri konur. Bu yerleşimin önemi Bölüm 6.2'de anlatılmıştır: cgroup
yolu oturum ve kimlik bilgisi de taşıdığı için, uygulamalar kullanıcının kendi dilimi
dışına taşınmamalıdır.

Çok süreçli uygulamalar (tarayıcılar) tek birim olarak ele alınır; sekme bazında
yönetim kapsam dışıdır. **Şekil 2**, uygulamanın cgroup yerleşimini ilk (hatalı,
oturumdan kopuk) tasarımla düzeltilmiş hâlini karşılaştırır.

![](sekil/sekil2_cgroup.png)

**Şekil 2.** Uygulamaların cgroup yerleşimi. (a) İlk tasarımda uygulamalar kök
düzeydeki bir dilime taşınıyor ve kullanıcının oturumundan kopuyordu. (b) Düzeltmeden
sonra uygulamalar kullanıcının kendi dilimi altında (`user-1000.slice/zperf/app-<ad>`)
yönetiliyor; masaüstü süreçleri, panel eklentileri ve odak ajanı oturumun kendi
grubunda (`session-N.scope`) kalıyor. (b), ölçüm makinesinde alınan canlı
`systemd-cgls` çıktısıdır; kısaltılan yerler "…" ile belirtilmiştir.

## 5.4 Arka planda çalışma (yaşam döngüsü)

Sistem, kullanıcının elle bir şey açmasını veya baskı anında müdahale etmesini
gerektirmez; her üç bileşen de kendiliğinden, farklı zamanlarda başlar:

- **`zperfd`**, bilgisayar her açıldığında (systemd servisi, `multi-user.target`),
  oturum açılmadan önce root olarak başlar; zram'i kurar ve PSI'yi sürekli izler.
- **`zperf-agent`**, kullanıcı oturum açtığında (masaüstü autostart kaydı) penceresiz
  başlar ve odaktaki uygulamayı servise bildirir.
- **`zperf-gui`** yalnızca kullanıcı menüden açarsa çalışır; izleme ve ayar içindir.
  Koruma, arayüz hiç açılmasa da işler.

Çalışma zamanında akış tümüyle otomatiktir: servis arka planda baskıyı izlerken ajan
odağı güncel tutar; baskı yükselince servis kademe 1 ve 2'yi uygular ve odaktaki
uygulamayı korur; kullanıcı donmuş bir uygulamaya döndüğünde ajan yeni odağı bildirir
ve servis onu anında çözer. Servis çökerse systemd onu yeniden başlatır
(`Restart=on-failure`); kapanışta kalan donmuş uygulamalar çözülür ve süreçler eski
oturum gruplarına geri konur. Kurulumda servisi açılışta başlatmak tek seferlik bir
işlemdir (`sudo systemctl enable --now zperfd`); sonrasında her yeniden başlatmada
otomatik gelir.


```{=openxml}
<w:p><w:r><w:br w:type="page"/></w:r></w:p>
```


# 6. Gerçekleştirim

## 6.1 Baskının sınıflandırılması ve politika

Servis, `/proc/pressure/memory`'ye düşük eşikli bir PSI tetikleyicisi yazıp `epoll`
ile bekler. Baskı tetikleyiciyi aşınca uyanır, `avg10` değerlerini okur ve profildeki
eşiklere göre kademe belirler:

- **Kademe 1 — proaktif sıkıştırma.** Odakta olmayan uygulamaların cgroup'larına
  küçük adımlarla `memory.reclaim` yazılır; çekirdek soğuk sayfaları seçip zram'e
  taşır.
- **Kademe 2 — dondurma.** En uygun kurban seçilir, **önce canlıyken sıkıştırılır,
  sonra dondurulur.** Odaktaki uygulama ve "asla dondurma" işaretliler atlanır.
- **Çözme.** Kullanıcı bir uygulamaya döndüğünde (odak bildirimi) uygulama hemen
  çözülür. Uzun süre donuk kalan uygulama, profildeki süre dolunca ve baskı düşünce
  periyodik çözülür. Arayüzdeki "Çöz" ile elle çözülen uygulama 60 sn boyunca yeniden
  kurban seçilmez.

**Kurban seçimi.** Odakta olmayan adaylar arasından o an en çok bellek kullanan
(`memory.current`) seçilir. Aday değildir: odaktaki uygulama, donmuş olanlar, "asla
dondurma" işaretliler ve elle çözülmenin ardından 60 sn içindekiler. Aşama 1
önerisinde "en uzun süredir odaksız **ve** en çok bellek kullanan" denmişti; bunu
bilinçli olarak sadeleştirdik: odak geçmişini tutmak ek durum gerektirir, oysa
baskıyı en hızlı düşüren seçim zaten o an en çok bellek tutan adaydır.

## 6.2 Gerçekleştirimde karşılaşılan başlıca teknik kararlar

Çalışan koddan ve Pardus üzerindeki testlerden, öneride öngörmediğimiz birkaç çekirdek
davranışı öğrendik. Bunlar tasarımı doğrudan etkiledi:

- **PSI eşiği pencerenin en çok ~%10'u olabilir.** Yüksek bir eşik (örn. "avg10 ≥ %25")
  doğrudan tetikleyici olarak yazılamıyor. Çözüm: düşük eşikli bir "uyandırma"
  tetikleyicisi kurulur, servis uyanınca `avg10`'u okuyup kademeyi kendisi hesaplar.

- **Uygulama, belleğini ayırmadan önce cgroup'una konmalı.** cgroup v2'de bir süreç
  taşındığında önceden ayırdığı sayfalar yeni gruba yüklenmez; o uygulamanın belleği
  0 görünür ve reclaim işe yaramaz. Bu yüzden uygulama **ilk odakta**, henüz bellek
  ayırmadan grubuna alınır. (Dondurma her koşulda çalışır; bu yalnızca reclaim'in
  kapsamını etkiler.)

- **Servis kendini dondurmamalı.** zperfd, odaktaki uygulamanın terminalinden
  başlatıldığında onun süreç ağacını taşırken kendini de taşıyabiliyor, grup donunca
  kendini donduruyordu. Artık servis kendi sürecini hiçbir uygulama grubuna taşımaz.

- **Donmuş gruba reclaim yazmamalı.** Donmuş bir cgroup'a senkron `memory.reclaim`
  yazmak tek thread'li olay döngüsünü bloke edebilir. Bu yüzden kademe 2 sırası
  "önce (canlıyken) sıkıştır, sonra dondur" biçimindedir.

- **cgroup yolu kimlik de taşır.** İlk tasarımda uygulamalar kök düzeyde bir dilime
  taşınıyordu; Pardus'ta denendiğinde arayüzden gelen polkit istekleri reddedildi.
  Neden: logind ve polkit, bir sürecin hangi oturuma ait olduğunu cgroup yolundan
  belirler; kullanıcının kendi diliminin dışına taşınan süreç "etkin yerel oturum"
  sayılmıyor. Çözüm: uygulamalar kullanıcının kendi dilimi altında
  (`user.slice/user-<uid>.slice/zperf/app-<ad>`) yönetilir ve serbest bırakılırken
  eski oturum gruplarına geri konur. Bu, projenin en öğretici bulgularından biri oldu:
  cgroup yolu yalnızca kaynak denetimi değil, oturum ve kimlik bilgisi de taşır.

- **Yalnız odaktaki gerçek uygulamalar yönetilmeli.** Donmuş görünen bir uygulamaya
  hâlâ yazılabildiği görüldü; çünkü panel menüsüne tıklamak panel eklenti sürecini bir
  uygulama gibi yönetime alıyor, menüden açılan uygulamalar da onun grubunu miras
  alıyordu. Ajan artık görev çubuğunda görünmeyen ve panel/masaüstü/menü tipindeki
  pencereleri bildirmez; servis de aynı adla yeni bir süreç gelince onu da uygulamanın
  grubuna taşır.

## 6.3 Profiller ve güvenlik

Profiller; kademe eşiklerinin, reclaim adım boyutlarının ve en uzun donukluk süresinin
birer birleşimidir (`src/zperfd/profile.c`; kuruluysa `/etc/zperf/profiles/` ile
geçersiz kılınır), çalışma zamanında IPC ile değiştirilir.

Güvenlik ve sağlamlık önlemleri: `focus` komutu yalnızca istemcinin **kendi**
süreçleri için kabul edilir (başkasının sürecini dondurtma engeli); çıkışta tüm
donmuş uygulamalar çözülür ve eski gruplarına konur; `SIGKILL`/çökme durumunda systemd
servis durduktan sonra bir temizlik adımı çalıştırır; önceki çökmeden kalan donmuş
gruplar açılışta çözülür. Servis, baskı altında ayakta kalmak için sayfalarını bellekte
kilitler ve önceliğini yükseltir (yine de sistem-geneli kilitlenmelerde çalışamaz;
Bölüm 7.4).


```{=openxml}
<w:p><w:r><w:br w:type="page"/></w:r></w:p>
```


# 7. Test ve Değerlendirme

Z-Performans iki soruyla sınandı: (1) *Doğru mu çalışıyor* — beklenen davranışı
(odaktaki uygulamayı koruma, arka plandakini sıkıştırıp dondurma, temiz kapanış)
gösteriyor mu? (2) *Fayda sağlıyor mu* — ön plandaki uygulamanın yaşadığı donmayı
gerçekten azaltıyor mu? Birincisi birim testleri ve uçtan uca bir senaryo testiyle,
ikincisi dört farklı yapılandırmanın karşılaştırıldığı baskı ölçümleriyle sınandı.

## 7.1 Test ortamı

Ölçümler, okul ve kamu kurumlarındaki eski donanımı (az RAM, yavaş disk, zayıf
işlemci) taklit etmek için kısıtlanmış bir sanal makinede yapıldı:

| Öğe | Değer |
|---|---|
| İşletim sistemi | Pardus 25.2 XFCE, çekirdek 6.12 |
| Sanal makine | VirtualBox, 2 GB RAM, 2 sanal çekirdek, CPU ana makinenin %40'ıyla sınırlı |
| Disk | Bant genişliği sınırlı; ölçülen sıralı yazma ~11,6 MB/s (yavaş diski taklit) |
| Ana bilgisayar | Intel Core i5-12450H, 16 GB RAM, NVMe SSD |

## 7.2 Doğruluk testleri

**Birim testleri.** PSI ayrıştırma, uygulama listesi ve odak sırası, JSON protokolü,
cgroup yol çözümü ve asıl mekanizma (cgroup oluşturma, süreç taşıma, dondurma/çözme,
`memory.reclaim`, kurban seçimi, odaktaki uygulamanın korunması) için yazılan birim
testlerinin **altısı da** Pardus 25.2'de geçti.

**Uçtan uca test (mekanizma).** `pressure-e2e.sh`, gerçek servisi gerçek çekirdek
arayüzleriyle çalıştırır: yaklaşık 300 MB ayıran iki uygulama (A ve B) yönetime
alınır, odak B'ye verilir ve bellek baskısı — masaüstünü kilitlemeden — sınırlı bir
alanda `stress-ng` ile üretilir. Test şunları doğruladı:

- PSI tetikleyicisi servisi baskı başlayınca uyandırdı.
- Odaktaki B'ye hiç dokunulmadı (dondurulmadı, reclaim uygulanmadı).
- Arka plandaki A, kademe 2'de önce sıkıştırıldı sonra donduruldu; belleği
  **300 MB'tan ~70 MB'a** indi.
- Kapanışta donmuş uygulama, zram aygıtı veya soket kalmadı; süreçler eski oturum
  gruplarına geri taşındı.

**Şekil 3**, bu çalıştırmanın zaman serisidir: gölgeli alan A'nın donuk olduğu
süredir; baskı kademe 2 eşiğini aştıktan kısa süre sonra A sıkıştırılıp dondurulmuş,
odaktaki B çalışmaya devam etmiştir.

![](sekil/sekil3_e2e.png)

**Şekil 3.** Uçtan uca testte A (arka plan, kurban) ve B (odak) uygulamalarının
belleği ve sistem PSI değeri. Bu test, politikanın **mekanizmasının** doğru
çalıştığını gösterir; kullanıcıya **etkisi** 7.3'te ölçülür.

Not: Şekilde odaktaki B'nin belleği de bir miktar azalır. Bunu servis yapmaz (B
dondurulmadı, ona reclaim yazılmadı); bu, çekirdeğin kendi sistem-geneli
boşaltmasıdır. Servisin farkı, baskının yükünü **arka plandaki** uygulamaya
yöneltmesidir: A donduruldu ve daha çok sıkıştırıldı, B çalışmaya devam etti.

## 7.3 Baskı ölçümleri: yöntem

Aynı yük dört yapılandırmada karşılaştırıldı:

| Kod | Yapılandırma |
|---|---|
| A | zram yok, politika yok (yalnız disk takası — Pardus'un varsayılanı) |
| B | Yalnız zram (RAM'in %100'ü, lz4), politika yok |
| C | Z-Performans, "Dengeli" profil |
| D | Z-Performans, "Akıllı Tahta" profili |

B ile C/D arasındaki tek fark **politikadır** (ikisi de aynı zram'i kurar); asıl
karşılaştırma budur.

**Yük.** Toplam 1800 MB (ağır baskı) veya 1400 MB (orta baskı) bellek ayıran, her
biri bir arka plan uygulamasını temsil eden süreçler. **Ölçüm.** Ön plandaki
uygulamayı taklit eden bir ölçer (`interaction_prober`), 50 ms'de bir uyanması
gereken bir döngüde planlanan an ile gerçek an arasındaki farkı ("takılma") ölçer;
servise odak olarak bildirilir, yani korunması beklenir. Asıl ölçüt **toplam takılma
süresi** (ölçüm boyunca tüm takılmaların toplamı) ve **en uzun tek takılmadır**. Her
yapılandırma 3 kez, sırası karıştırılarak çalıştırıldı.

(Yüzdelik ölçütler — p95 gibi — burada yanıltıcıdır: en çok takılan çalıştırma en az
örnek ürettiği için iyimser görünür. Bu yüzden toplam takılma kullanıldı.)

## 7.4 Baskı ölçümleri: sonuçlar

Sonuçlar birkaç kategoride değerlendirildi: takılma (ana ölçüt), mekanizmanın
etkinliği ve maliyet.

**Tablo 1 — Takılma sonuçları (ön plandaki uygulama)**

| Ölçüt | A (disk) | B (zram) | C (Dengeli) | D (Akıllı Tahta) |
|---|---|---|---|---|
| Toplam takılma — ağır baskı (sn) | 316 ± 79 | 311 ± 51 | **158 ± 52** | **171 ± 51** |
| Toplam takılma — orta baskı (sn) | 122 ± 6 | 143 ± 36 | 155 ± 56 | 181 ± 59 |
| En uzun tek takılma — ağır (sn) | 279 | 297 | **135** | **155** |
| 120 sn'lik ölçüm kaç sn'de bitti — ağır | 326 | 314 | **164** | **187** |
| OOM ile kapanan süreç | 0 | 0 | 0 | 0 |

"120 sn'lik ölçüm kaç sn'de bitti" satırı sistemin ne kadar yanıtsız kaldığını
doğrudan gösterir: 2 dakikalık bir ölçüm, disk takasında (A) 5,5 dakikaya uzadı;
Z-Performans ile (C) yaklaşık yarısında tamamlandı.

**Tablo 2 — Mekanizma ve maliyet göstergeleri**

| Ölçüt | A | B | C | D |
|---|---|---|---|---|
| Kademe 2 dondurma sayısı (ağır, 3 çalıştırma) | — | — | 8 / 0 / 3 | 0 / 0 / 6 |
| 1 sn'yi aşan takılma sayısı (ağır, ort.) | 1,3 | 1,3 | 2,2 | 2,2 |
| PSI `some` ortalaması (orta, %) | 16,7 | 5,0 | **2,3** | 6,7 |
| zram sıkıştırma oranı (orta) | — | 2,9–3,3 | 3,3–5,9 | 3,0–7,4 |
| zperfd bellek kullanımı (RSS) | — | — | 1,7–1,9 MB | 1,7–1,8 MB |

(PSI, zram oranı ve RSS yalnızca orta baskı turunda güvenilir ölçüldü; ağır baskıda
ölçüm toplayıcısının kendisi de baskıdan etkilendiği için bu üç değer o turda
raporlanmadı.)

Bu göstergeler mekanizmanın nasıl çalıştığını açıklar: Z-Performans ağır baskıda tek
bir uzun donmayı birkaç kısa donmaya böler (1 sn'yi aşan takılma artar, ama toplam
süre yarıya iner); zram sayfaları 3–7 kat sıkıştırdığı için onları saklamak diske
yazmaktan çok daha ucuzdur; ve servisin kendi bellek maliyeti ihmal edilebilir (~2 MB).
Kademe 2'nin hiç dondurma yapmadığı çalıştırmalarda da kazanç görülmesi, faydanın
büyük ölçüde **kademe 1'in proaktif sayfa boşaltmasından** (dondurmadan önce) geldiğini
düşündürür.

![](sekil/sekil4_agir_baski.png)

**Şekil 4.** Ağır baskıda (1800 MB) senaryo başına ön plandaki toplam takılma.
C ve D'nin altı çalıştırmasının hepsi, B'nin üç çalıştırmasının hepsinden düşük.

![](sekil/sekil5_orta_baski.png)

**Şekil 5.** Orta baskıda (1400 MB) aynı ölçüt; senaryolar arasındaki fark
çalıştırma dağılımından küçük (ölçülebilir fayda yok).

**Ağır baskı (1800 MB) — belirgin fayda.** Z-Performans, ön plandaki toplam takılmayı
yalnız zram'a göre yaklaşık **yarıya** indirdi (Dengeli'de %49, Akıllı Tahta'da %45
azalma). En uzun tek takılma da yaklaşık yarıya düştü. Bu sonuç tutarlıydı:
**altı C/D çalıştırmasının hepsi, üç B çalıştırmasının hepsinden iyi** (Mann-Whitney U
testi, tek yönlü p ≈ 0,012). Yalnız zram (B), disk takasından (A) daha iyi değil —
kazancın tamamı **politikadan** geliyor. Politika, tek bir uzun donmayı birkaç kısa
donmaya böler; kullanıcı açısından bu daha iyidir.

**Orta baskı (1400 MB) — ölçülebilir fayda yok.** Burada senaryolar arasında anlamlı
bir fark çıkmadı; dağılım farkı gizliyor. Nedeni, bu seviyede her çalıştırmada bir
kez **sistem genelinde kısa ama derin bir kilitlenme** oluşmasıdır: toplam takılmanın
neredeyse tamamı bu tek kilitlenmeden gelir (ör. en uzun 159,9 sn, toplam 160,1 sn).
Böyle anlarda, sayfaları bellekte kilitli ve yüksek öncelikli olsa bile **kullanıcı
alanındaki** bir servis çalışamaz; dolayısıyla politika müdahale edemez. Ağır baskıda
politikanın işe yaramasının nedeni muhtemelen baskının daha erken ve sürekli
yükselmesi, yani servisin kilitlenme başlamadan önce dondurma yapabilmesidir.

Bu açıklamayı doğrulamak için, geri kazanımın (reclaim) kendisinin zararlı olup
olmadığını sınayan ek bir yapılandırma (E: Dengeli profille aynı, ama `memory.reclaim`
kapalı — yalnız dondurma) ölçüldü. E, C ile hemen hemen aynı sonucu verdi (231'e karşı
225 sn). Yani sorun reclaim değil, sistem genelindeki kilitlenmedir.

**Donmuş uygulamanın dönüş süresi.** Kullanıcı donmuş bir uygulamaya döndüğünde servis
onu 0–4 ms içinde çözer. Kullanıcının algıladığı süre (gerçek baskı altında,
kronometreyle) ortalama ~1,8 sn ölçüldü — hedeflenen 3 sn'nin altında.

## 7.5 Değerlendirme

Z-Performans, bellek baskısı uzun süre **ağır** seyrettiğinde ön plandaki uygulamanın
donmasını yaklaşık yarıya indirdi ve 35 geçerli çalıştırmanın hiçbirinde hiçbir
uygulama OOM ile kapanmadı. Uçtan uca test, politikanın mekanizmasının doğru
çalıştığını gösterdi.

Öte yandan **orta** baskıda ölçülebilir fayda sağlamadı. Bunun nedeni, projenin en
önemli öğrenimlerinden biri oldu: kullanıcı alanında çalışan bir servis, sistem
genelinde bir kilitlenme sırasında çalışamaz; etkili olmak için kilitlenme başlamadan
**önce** davranmak gerekir. Bu, öneride öngörmediğimiz bir kısıttı. Ölçümün kendisi
de bir ders verdi: ağır baskıda ölçüm araçları da baskıdan etkilenir, bu yüzden
ölçerin kendi verisine dayanan toplam takılma süresi en güvenilir ölçüttür.

Bu dürüst sonuç, projenin amacına yine de uygundur: hedef, bellek dolduğunda cihazın
*dakikalarca tepkisiz kalmasını* azaltmaktı; en ağır durumda bu tam olarak elde
edildi, hiçbir koşulda durum kötüleşmedi ve hiçbir uygulama kapanmadı.


```{=openxml}
<w:p><w:r><w:br w:type="page"/></w:r></w:p>
```


# 8. Grup Çalışması

## 8.1 Görev dağılımı

Geliştirme görevleri iki üye arasında bölündü; servisin cgroup ve politika tarafı
birlikte geliştirildi.

- **Muhammed Furkan Kaya** — kullanıcı tarafındaki Python bileşenleri: odak ajanı
  (`src/agent/`: libwnck ile odak izleme, soket istemcisi ve yeniden bağlanma,
  masaüstü bildirimleri) ve GTK 3 denetim arayüzü (`src/gui/`).
- **Melih Türker** — C arka plan servisinin çekirdeği (`src/zperfd/`: olay döngüsü,
  PSI izleme, zram kurulumu, Unix soket sunucusu, profiller), oturum/kimlik düzeltmesi
  ve polkit yetkilendirmesi, `.deb` paketleme; test düzeneği, ölçümler ve veri analizi
  (`tests/`).
- **Ortak** — politika motoru, kurban seçimi ve cgroup taşıma/dondurma modülleri
  (`policy.c`, `cgroup.c`, `applist.c`); ayrıca proje önerisi, bu teknik rapor, demo
  senaryosu ve video.

## 8.2 Nasıl birlikte çalışıldı

Proje GitHub'da geliştirildi. Her değişiklik ayrı bir dalda hazırlanıp `main`'e
**pull request** ile alındı; böylece her değişiklik birleştirilmeden önce diğer üye
tarafından incelendi. Her haftanın işlevi Pardus 25.2 üzerinde test edildi; ölçümler
sanal makinede alınıp sonuçlar birlikte yorumlandı. İki üye de birbirinin kodunu
inceledi; örneğin cgroup yerleşimini düzelten değişiklik hem servis hem
IPC/polkit tarafını etkilediği için birlikte ele alındı.

## 8.3 Kişisel katkı özetleri

**Muhammed Furkan Kaya.** Kullanıcı tarafındaki odak ajanını üstlendim: libwnck ile
odaktaki pencereyi ve PID'ini izleyip servise bildiren, bağlantı koptuğunda birkaç
saniyede bir yeniden bağlanıp son odağı tekrar gönderen ve servisten gelen
dondurma/çözme olaylarını masaüstü bildirimine çeviren bileşen. Denetim arayüzünü
(GTK 3) de geliştirdim ve servisin politika/cgroup modüllerinde Melih'le birlikte
çalıştım. Benim için en öğretici an, donmuş görünen bir uygulamaya hâlâ
yazılabildiğini fark ettiğimiz durumdu: panel menüsüne tıklanınca panel eklenti süreci
bir uygulama gibi yönetime alınıyor, menüden açılan uygulamalar da onun donmuş grubunu
miras alıyordu. Çözümü ajan tarafında, panel/masaüstü/menü pencerelerini bildirmemek
biçiminde yaptık. Bu, cgroup v2'de bir sürecin ait olduğu grubun davranışını nasıl
belirlediğini bana somut olarak gösterdi.

**Melih Türker.** C arka plan servisinin çekirdeğini (olay döngüsü, PSI, zram, IPC
sunucusu, profiller), oturum/kimlik düzeltmesini ve test–ölçüm düzeneğini üstlendim:
birim testleri, bellek baskısını masaüstünü kilitlemeden üreten uçtan uca test,
ölçüm sürücüsü ve analiz/grafik betikleri. zram'siz, yalnız-zram ve Z-Performans
senaryolarını aynı koşullarda karşılaştırıp sonuçları yorumladım. Benim için en
öğretici ders ölçüm yönteminin kendisi oldu: ağır baskı altında yüzdelik ölçütler
(p95) yanıltıcıydı, çünkü en çok takılan çalıştırma en az örneği üretiyordu; bu yüzden
asıl ölçüt olarak toplam takılma süresini aldım. Ayrıca ölçüm toplayıcısının baskı
altında veriyi bozduğunu görüp onu yeniden yazdım.


```{=openxml}
<w:p><w:r><w:br w:type="page"/></w:r></w:p>
```


# 9. Sonuç ve Kısıtlar

## 9.1 Projenin mevcut durumu

Z-Performans'ın temel işlevleri çalışır durumdadır ve Pardus 25.2 üzerinde uçtan uca
test edilmiştir:

- Servis, odak ajanı, GTK arayüzü, profiller ve polkit yetkilendirmesi hazır; `.deb`
  paketi üretiliyor.
- Birim testlerinin altısı da geçiyor; uçtan uca test geçiyor.
- **Mekanizma doğru:** Uçtan uca testte odaktaki uygulama korundu, arka plandaki
  uygulama önce sıkıştırıldı (300 → ~70 MB) sonra donduruldu, kapanışta sistem temiz
  bırakıldı.
- **Etki:** Ağır baskıda ön plandaki toplam takılmayı yalnız zram'a göre yaklaşık
  yarıya indirdi; orta baskıda ölçülebilir fayda görülmedi; hiçbir çalıştırmada OOM
  olmadı (ayrıntı: Bölüm 7).

## 9.2 Bilinen kısıtlar

Temel işlevlerde bilinen açık bir hata yoktur. Aşağıdakiler, mevcut sürümün tasarım
ve ortam kısıtlarıdır:

- **Masaüstü:** Yalnızca **XFCE / X11** (odak libwnck ile alınır). Wayland ve GNOME
  desteklenmez.
- **Tarayıcılar** tek uygulama olarak yönetilir; sekme bazında yönetim yoktur.
- **Ajandan önce açılan uygulamaların** o ana kadar ayırdığı bellek reclaim kapsamı
  dışında kalır (cgroup v2'nin bellek sahipliği kuralı); dondurma yine çalışır.
- **Ayarlar kalıcı değil:** "Asla dondurma" işaretleri ve profil seçimi servisin
  belleğinde tutulur; servis yeniden başlayınca varsayılana döner. Kalıcı koruma için
  `ZPERF_PROTECT` ortam değişkeni kullanılır.
- **Ses çalan uygulama korunmaz:** Arka planda müzik/video oynatan bir uygulama baskı
  altında dondurulabilir ve sesi kesilir; kullanıcı ona döndüğünde hemen çözülür.
  Korunması gerekiyorsa "asla dondurma" ile işaretlenebilir.
- **Ani, sistem genelindeki kilitlenmeler:** Bu anlarda kullanıcı alanındaki servis
  çalışamaz; politika yalnızca kilitlenme başlamadan önce davranabildiğinde etkilidir
  (Bölüm 7.4).

## 9.3 Gelecekte yapılabilecek iyileştirmeler

1. **Daha erken davranmak:** PSI'ya ek olarak boş bellek eğilimine bakıp kilitlenme
   başlamadan müdahale etmek.
2. **zram boyutunu küçültmek** (RAM'in %50'si) ve sayfa önbelleğine etkisini ölçmek.
3. **Gerçek eski donanımda** ve daha çok tekrarla ölçüm.
4. **Wayland/GNOME desteği**, kullanıcıya sorarak kapatma kademesi, zram writeback.


```{=openxml}
<w:p><w:r><w:br w:type="page"/></w:r></w:p>
```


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
