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
