# 7. Test ve Değerlendirme

> **Taslak (29.11).** Köşeli parantezli `[...]` yerler doldurulacak. Sayılar
> `rapor/tur1`, `rapor/tur2`, `rapor/tur2b`, `rapor/tur3` altındaki `tablo.txt`
> dosyalarından ve [olcum_plani.md](../olcum_plani.md) §8–12'den alınmıştır.

Bu bölümde Z-Performans'ın doğruluğu (beklenen davranışı gösteriyor mu) ve etkisi
(etkileşim takılmasını azaltıyor mu) ayrı ayrı değerlendirilir. Doğruluk birim
testleri ve uçtan uca bir senaryo testiyle, etki ise dört yapılandırmanın
karşılaştırıldığı tekrarlı ölçümlerle sınanmıştır. Ölçümler beklediğimizden daha
karışık bir tablo ortaya koydu. Bu bölüm olumlu ve olumsuz sonuçları, sonuçları
açıklamak için yaptığımız teşhis adımlarıyla birlikte sunar.

## 7.1 Test ortamı

| Öğe | Değer |
|---|---|
| İşletim sistemi | Pardus 25.2 XFCE, çekirdek 6.12 (temiz kurulumda `6.12.111+deb13-amd64`) |
| Sanal makine | VirtualBox 7.2.20, 2 GB RAM (sistemde 1,9 GB görünür), 2 sanal çekirdek |
| CPU sınırı | `--cpuexecutioncap 40` (ana bilgisayar CPU'sunun %40'ı) |
| Disk | Bant genişliği grubu 20 MB/s; ölçülen sıralı yazma **11,6 MB/s** (`dd`, `oflag=direct`) |
| Takas | Disk takas bölümü `/dev/sda5`; zram senaryoya göre (7.3) |
| Ana bilgisayar | Intel Core i5-12450H (8 çekirdek / 12 iş parçacığı), 16 GB RAM, NVMe SSD, Windows 11 |

Kısıtlar, okul ve kamu kurumlarındaki eski donanımı (az RAM, yavaş HDD, zayıf
işlemci) taklit etmek için seçildi. Sanal disk sınırı hızı taklit eder, ama HDD'nin
arama gecikmesini taklit etmez (7.6).

## 7.2 Doğruluk testleri

**Tablo 3 – Test özeti**

| Test | Kapsam | Sonuç |
|---|---|---|
| `test_psi_parse` | `/proc/pressure/memory` ayrıştırma, avg10 okuma | Geçti |
| `test_applist` | Uygulama listesi, odak sırası, "asla dondurma" bayrağı | Geçti |
| `test_ipc` | JSON satır protokolü, ileti doğrulama | Geçti |
| `test_cgroup_path` | Oturum diliminin cgroup yolundan bulunması (B-M11 için eklendi) | Geçti |
| `test_cgroup` (root) | cgroup oluşturma, süreç taşıma, dondurma/çözme, `memory.reclaim`, geri bırakma | Geçti |
| `test_policy` (root) | Kademe 1/2 kararları, kurban seçimi, odaktaki uygulamanın korunması | Geçti |
| `test_agent_reconnect.py` | Servis yeniden başlayınca ajanın 3 sn içinde yeniden bağlanması, son odağı yeniden göndermesi | Geçti (16.11, Pardus 25.2) |
| `test_agent_ipc.py` | Ajan istemcisinin protokolü (durum, odak, ayar komutları), çalışan servise karşı | **Geçti** (2.12, Pardus 25.2). Odak ve "asla dondurma" komutları kabul edildi; durum yanıtı profili, yönetim durumunu ve uygulama listesini (bellek ve bayraklarla) doğru döndürdü. |
| `pressure-e2e.sh` (uçtan uca) | Gerçek servis, iki yönetilen uygulama, bellek sınırlı bir systemd scope içinde `stress-ng` | **Geçti** (4/4 doğrulama + polkit ve yetki denetimi) |
| Elle: arayüz ve ajan (K7) | Arayüzün açılması, odak izleme, "asla dondurma", profil, yönetim anahtarı, "Çöz" düğmesi, bildirimler | **Geçti** (29.11). Ayar komutlarının hiçbiri polkit tarafından reddedilmedi. Bu test sırasında iki hata bulundu ve düzeltildi (B-M19, B-M20). |
| Elle: pencere yöneticisi (K5) | Bir uygulama donukken pencere taşıma, simge durumu, Alt+Tab, çalışma alanı | **Geçti** (29.11). Masaüstü akıcı kaldı; donuk uygulamaya yazılamadı, tuşlar çözülünce işlendi. İlk denemede B-M19 bulundu. |

Birim testlerinin altısı da Pardus 25.2'de geçti (`sudo tests/run-unit-tests.sh`). Bunlardan ikisi
gerçek cgroup arayüzünü kullandığı için root gerektirir.

**Uçtan uca test.** `pressure-e2e.sh`, servisi gerçek çekirdek arayüzleriyle çalıştırır:
- Yaklaşık 300 MB ayıran iki "uygulama" (A ve B) servise bildirilir; odak önce A'ya, sonra B'ye verilir.
- Bellek baskısı `MemoryHigh=400M` ile sınırlanmış bir scope içindeki `stress-ng` ile üretilir; masaüstü kilitlenmez.

Test şunları doğruladı (son çalıştırma 1.12, Pardus 25.2 sanal makinesi; `SONUC: GECTI`):
1. PSI tetikleyicisi servisi uyandırdı.
2. Odaktaki B hiç dondurulmadı ve servis ona geri kazanım uygulamadı.
3. Arka plandaki A, kademe 2'de önce sıkıştırıldı, sonra donduruldu: belleği 300 MB'tan 70 MB'a indi.
4. Kapanışta donmuş uygulama, zram aygıtı ya da soket kalmadı; süreçler eski oturumlarına geri taşındı.

Ayrıca normal kullanıcının ayar komutu polkit üzerinden kabul edildi, başka bir
kullanıcının sürecine odak bildirimi reddedildi. **Şekil 3** bu çalıştırmanın zaman
serisini gösterir.

![Şekil 3](sekil/sekil3_e2e.png)

**Şekil 3.** Uçtan uca testte A ve B'nin belleği (`memory.current`) ve PSI. Gölgeli
alan A'nın donuk olduğu süredir. Baskı, Dengeli profilin kademe 2 eşiğini (`full`
≥ %5) aştıktan yaklaşık 1 sn sonra, 3. saniyede A sıkıştırılıp donduruldu ve test
sonuna kadar donuk kaldı. Örnekler gerçek zamanla, yaklaşık 1 sn arayla alındı.

Şekilde odaktaki B'nin belleği de azalıyor (300 → 82 MB). Bunu zperfd yapmadı: B
dondurulmadı ve servis ona `memory.reclaim` yazmadı. Baskı bu düzeyde olunca
çekirdeğin kendi sistem geneli geri kazanımı her uygulamanın soğuk sayfalarını,
odaktakininkini de, takasa iter. zperfd'nin farkı, baskının yükünü arka plandaki
uygulamaya yönlendirmesidir: A donduruldu ve daha çok sıkıştırıldı, B çalışmaya
devam etti.

Bu testin ilk denemeleri, test düzeneğindeki iki hata yüzünden yanlış sonuç verdi:
örnekleyici baskı altında çok seyrek örnek aldı ve masaüstündeki gerçek odak ajanı
teste karıştı (B-M21). Düzeltilmiş betikle sonuç yukarıdaki gibidir.

Bu test, politikanın **mekanizmasının** doğru çalıştığını gösterir. Politikanın
kullanıcıya **etkisini** 7.3–7.5'teki ölçümler sınar.

**Elle testlerde bulunan hatalar (B-M19, B-M20).** Pencere yöneticisi testinde (K5) donmuş bir uygulamaya hâlâ yazılabildiği görüldü. İki neden vardı:
- Uygulama kapatılıp yeniden açılınca servis yalnızca süreç numarasını güncelliyor, yeni süreci uygulamanın grubuna taşımıyordu.
- Panel menüsüne tıklamak, panel eklenti sürecini (`wrapper-2.0`) bir uygulama gibi yönetime alıyordu; menüden açılan uygulamalar da onun grubunu miras alıyordu.

Yeni süreç artık gruba taşınıyor; ajan panel, masaüstü ve menü pencerelerini bildirmiyor. Dönüş süresi testinde (K8) ise arayüzdeki "Çöz" düğmesiyle çözülen uygulamanın baskı altında 0,1–1 sn içinde yeniden dondurulduğu görüldü; elle çözülen uygulama artık 60 sn boyunca kurban seçilmiyor. Her iki düzeltme de Pardus'ta yeniden denendi: yeni süreç gruba alındı, elle çözülen uygulama 61 sn sonra yeniden donduruldu. Bu hatalar ölçümleri etkilemedi: ölçüm betiği her çalıştırmada servisi yeniden başlatıyor ve her yükü yeni bir adla bildiriyor.

**Test sırasında bulunan hata (B-M11).** İlk uçtan uca denemede, servis yönettiği
uygulamaları kök düzeydeki `/sys/fs/cgroup/zperf.slice` altına taşıyordu. Bu
durumda polkit ve logind uygulamanın hangi oturuma ait olduğunu bulamadı; yönetime
alınan bir uygulamadan gelen ayar komutları reddedildi. logind oturumu cgroup
yolundan çıkardığı için, uygulamalar artık kullanıcının kendi dilimi altına
(`user-<uid>.slice/zperf/app-<ad>`) taşınıyor ve bırakılırken eski yerlerine
geri konuyor (PR #1, `test_cgroup_path`). cgroup yolu yalnızca kaynak denetimi
değil, kimlik ve oturum bilgisi de taşıyor. Bu, projenin en öğretici bulgularından
biri oldu.

## 7.3 Ölçüm yöntemi

**Yapılandırmalar.** Aynı yük dört yapılandırmada çalıştırıldı:

| Kod | Yapılandırma | Öneride karşılığı |
|---|---|---|
| A | zram yok, zperfd yok (yalnız disk takası) | B "Disk takası" |
| B | Yalnız zram (RAM'in %100'ü, lz4, öncelik 100), politika yok | C "zram-tools varsayılanı" |
| C | zperfd, "Dengeli" profil | D "Z-Performans" |
| D | zperfd, "Akıllı Tahta" profili | (ek: profil karşılaştırması) |
| E | C ile aynı, `memory.reclaim` kapalı (yalnız dondurma) | (teşhis için eklendi, 7.5) |

zperfd de RAM'in %100'ü kadar zram kurduğu için **B ile C arasındaki tek fark
politikadır.** Asıl karşılaştırma C/D ile B arasındadır. zram-tools varsayılan
olarak RAM'in %50'sini ayırır. B ondan daha cömert, dolayısıyla daha güçlü bir
karşılaştırma noktasıdır.

**Yük.** `workload.sh`, 6 ayrı süreç olarak toplam 1800 MB (ağır) ya da 1400 MB
(orta) bellek ayırır (`stress-ng --vm-method write64`). Her süreç arka plandaki bir
uygulamayı temsil eder. C/D/E'de bu süreçler, bellek ayırmaya başlamadan önce
(3 sn gecikme) servise ayrı uygulamalar olarak bildirilir, böylece kendi
cgroup'larına taşınır (B-M12). cgroup v2'de daha önce ayrılmış sayfalar yeni
cgroup'a taşınmadığı için bu sıra önemlidir (B-M05).

**Ölçer (M1).** `interaction_prober`, ön plandaki uygulamayı taklit eder:
- 50 ms aralıkla uyanması gereken bir döngüde, planlanan uyanma anı ile gerçek an arasındaki farkı ("takılma") ölçer.
- Her tikte 64 MB'lık çalışma kümesinin 1 MB'ına yazar.
- Servise en son odak olarak bildirilir; politika onu korumalıdır.
- Ölçüm süresi 120 sn.

**Ölçütler.**

| Kod | Ölçüt | Öneride karşılığı |
|---|---|---|
| M1 | Toplam takılma (sn), en uzun takılma, p95 | M1 ön plandaki takılma |
| M2 | Takastan geri okunan sayfa (`pswpin`) | M5 maliyet |
| M3 | PSI `some` avg10 ortalaması | M2 ağır baskı süresi |
| M4 | zram sıkıştırma oranı | M5 maliyet |
| M5 | OOM ile sonlandırılan süreç sayısı | M4 OOM |
| M6 | zperfd CPU ve bellek (RSS) | M5 maliyet |

Önerideki "tepkisizliğe kadar açılabilen sekme sayısı" ölçülmedi, çünkü yük
sentetik ve sabit boyutlu. "Donmuş uygulamanın dönüş süresi" otomatik
ölçülmedi. Bu süre, gerçek bellek baskısı altında (`stress-ng`, `MemoryHigh=400M`) elle ölçüldü (H4, 7.4).

**Tekrar ve sıra.** Her yapılandırma 3 kez çalıştırıldı. Sıra karıştırıldı (`A B C D`,
`B C D A`, `C D A B`). Çalıştırmalar arasında takas boşaltıldı, önbellek temizlendi
ve 60 sn beklendi.

**Neden toplam takılma? (B-M15).** İlk turda p95 değerleri, gözlenen davranışla
çelişti: sistemin dakikalarca yanıt vermediği çalıştırmalarda p95 yalnızca 16 ms
çıktı. Nedeni ölçüm yöntemiydi. Ölçer uzun bir takılma sırasında hiç tik atamaz;
5 dakikalık bir donma tek bir örnek olarak sayılır. En çok takılan çalıştırma en az
örneği üretir ve yüzdelikler iyimser çıkar. Bu, literatürde "coordinated omission"
olarak bilinen sorundur [kaynak: G. Tene, "How NOT to Measure Latency"]. Bu yüzden asıl ölçüt olarak **toplam
takılma süresi** (tüm takılmaların toplamı) ve **en uzun takılma** kullanıldı. p95
ek bilgi olarak verildi.

**H1'in yeniden ifadesi.** Önerideki "M1'de en az %30 azalma" hedefi, C/D'nin
toplam takılmasının B'ninkinden en az %30 düşük olması olarak sınandı.

## 7.4 Sonuçlar

**Tablo 4 – Toplam takılma (sn): her çalıştırma ve ortalama ± standart sapma**

| Düzenek | A | B | C | D |
|---|---|---|---|---|
| **Ağır, 1800 MB** | 228, 342, 380 → **316 ± 79** | 258, 358, 316 → **311 ± 51** | 114, 144, 215 → **158 ± 52** | 139, 145, 230 → **171 ± 51** |
| **Orta, 1400 MB** | 118, 119, 130 → **122 ± 6** | 102, 160, 168 → **143 ± 36** | 120, 126, 220 → **155 ± 56** | 127, 173, 244 → **181 ± 59** |

| Düzenek | Ölçüt | A | B | C | D |
|---|---|---|---|---|---|
| Ağır | En uzun takılma (sn) | 279 | 297 | **135** | **155** |
| Ağır | 120 sn'lik ölçüm kaç sn'de bitti | 326 | 314 | **164** | **187** |
| Orta | En uzun takılma (sn) | 89 | 135 | 152 | 156 |
| Orta | PSI `some` ortalaması (%) | 16,7 | 5,0 | 2,3 | 6,7 |
| Orta | zram sıkıştırma oranı | — | 2,9–3,3 | 3,3–5,9 | 3,0–7,4 |
| Her ikisi | OOM | 0 | 0 | 0 | 0 |
| Her ikisi | zperfd RSS | — | — | 1,7–1,9 MB | 1,7–1,8 MB |

![Şekil 4](sekil/sekil4_agir_baski.png)

**Şekil 4.** Ağır baskıda (1800 MB) senaryo başına ön plandaki toplam takılma (sn).
Çubuk ortalamayı, noktalar tek tek çalıştırmaları gösterir. C ve D'nin altı
çalıştırmasının hepsi, B'nin üç çalıştırmasının hepsinden düşük.

![Şekil 5](sekil/sekil5_orta_baski.png)

**Şekil 5.** Orta baskıda (1400 MB) aynı ölçüt. Senaryolar arasındaki fark
çalıştırmalar arasındaki dağılımdan küçük; zperfd'nin ölçülebilir bir faydası yok.

**Ağır baskı (1800 MB).** zperfd toplam takılmayı yaklaşık yarıya indirdi: C'de %49,
D'de %45 azalma. En uzun takılma da yaklaşık yarıya indi; yük iki kat hızlı
tamamlandı. Bu bulgu tekrarlar arasında tutarlı: **6 C/D çalıştırmasının hepsi, 3 B
çalıştırmasının hepsinden iyi.** Mann-Whitney U testinde U = 0, tek yönlü
p = 1/C(9,3) = 1/84 ≈ 0,012. Yalnız C ya da yalnız D için (3'e 3) bu tasarımda
ulaşılabilecek en küçük p değeri 0,05'tir. 1 sn'yi aşan takılma sayısı C/D'de
biraz daha fazla (2,2'ye karşı 1,3). Politika tek bir uzun donmayı birkaç kısa
donmaya bölüyor; kullanıcı açısından bu daha iyi bir sonuçtur. Yalnız zram (B),
disk takasından (A) iyi değil; kazancın tamamı politikadan geliyor.

**Orta baskı (1400 MB).** Ölçülebilir bir fayda yok. C ve D, B'den biraz kötü,
ancak dağılım geniş (C: 120–220 sn), dolayısıyla fark ayırt edilemiyor. En iyi
sonucu disk takası (A) verdi.

**Hedefler.**

| Hedef | Ağır baskı | Orta baskı |
|---|---|---|
| H1: toplam takılma B'den en az %30 düşük | **Tuttu** (−%49 / −%45) | **Tutmadı** |
| H2: OOM yok | Tuttu | Tuttu (35 geçerli çalıştırmanın hiçbirinde OOM yok) |
| H3: PSI B'den düşük | Ölçülemedi (7.5, toplayıcı) | Ayırt edilemez |
| H4: donmuş uygulamanın dönüşü < 3 sn | **Tuttu.** Servis odak bildiriminden sonra 0–4 ms'de çözüyor (14 ölçüm, iki oturum); kullanıcının algıladığı süre kronometreyle 1,58 / 1,91 / 2,01 sn (ortalama ~1,8 sn; temiz Pardus'ta, stress-ng sürerken; elle başlatıp durdurma gecikmesi dahil) | — |

## 7.5 Olumsuz sonucun teşhisi

Orta baskıdaki sonuç beklenmedik olduğu için nedenini adım adım araştırdık. Her
adımda bir hipotez kurduk, onu sınamak için kodu ya da ölçümü değiştirdik ve
yeniden ölçtük.

**Adım 1 – Ölçüm araçları.** Arka plandaki veri toplayıcı her saniye yaklaşık 10
süreç (`date`, `awk`, `sleep`) başlatıyordu. Ağır baskıda bu süreçlerin her biri
diskten sayfa beklediği için toplayıcı dakikalarca örnek alamadı. Sistem
kilitliyken A ve B'de PSI ≈ 0 göründü. Ayrıca zram verisi kullanımdaki aygıttan
değil, ilk bulunan aygıttan okunuyordu; önceki çalıştırmadan kalan boş bir aygıt
her senaryoda 64x oran gösterdi. Toplayıcı yalnızca bash yerleşik komutlarıyla
yeniden yazıldı (döngüde hiç süreç başlatmıyor). zram verisi artık takas olarak
etkin aygıttan okunuyor. Bu yüzden ağır baskı turunun PSI, `pswpin` ve zram
değerleri raporlanmadı; M1 bu sorundan etkilenmez, çünkü ölçer kendi verisini
kendisi yazar.

**Adım 2 – Servisin kendisi çalışabiliyor mu? (B-M16).** zperfd her 5 sn'de bir
günlüğe durum satırı yazar. Bu satırların sayısı, kilitlenme boyunca beklenenin
yalnızca **%5–65'i** kadardı: örneğin 223 sn'lik bir çalıştırmada 44 yerine 2.
Servis, politikanın en çok gerektiği anda çalışamıyordu. Ayrıca periyodik çözme
baskıya bakmıyordu: servis uzun bir duraklamadan dönünce, süresi dolmuş bütün
donmuş uygulamaları aynı anda çözüyordu (dondurma sayısı = çözme sayısı).
İki düzeltme yapıldı:
- Kademe 2 baskısı sürerken çözme ertelenir.
- Servis açılışta kendini korumaya alır: `mlockall` ile sayfaları RAM'de kilitlenir, nice −10, `oom_score_adj` −900. earlyoom ve nohang gibi bellek-baskı servisleri de aynı yöntemleri kullanır.

Sonuç: servis yine çalışamadı. Periyodik iş beklenenin %5–15'i kadar yapıldı;
C 184 ± 23, D 262 ± 31 sn. Bellek kilitlendiği halde (RSS 1,7'den 2,6 MB'a çıktı)
servisin takılması, nedenin servisin kendi sayfaları olmadığını gösterdi.

**Adım 3 – Geri kazanım (reclaim) zararlı mı? (B-M17).** Sonuçlar, yapılan reclaim
miktarıyla aynı sırada kötüleşiyordu: A < B < C < D. Hipotez şuydu: `memory.reclaim`
yazımı, zaten takas yapan sisteme ek sıkıştırma işi getiriyor ve yazım sürerken
servisin tek thread'li döngüsünü bloke ediyor. Bunu sınamak için:
- Günlüğe zaman damgası eklendi.
- 200 ms'yi aşan reclaim yazımları günlüğe yazıldı.
- Reclaim yapmayan, yalnızca donduran **E** yapılandırması eklendi.

Sonuç hipotezi çürüttü:
- En uzun reclaim yazımı 300 ms sürdü.
- E (231 ± 81 sn), C kadar kötüydü (225 sn).
- E'de de servis 5 sn'lik işini beklenenin %4–10'u kadar yapabildi.

**Vardığımız sonuç.** Orta baskıda her çalıştırmada bir kez, **sistem genelinde**
bir kilitlenme oluşuyor. Toplam takılmanın neredeyse tamamı bu tek kilitlenmeden
geliyor: örneğin en uzun 159,9 sn, toplam 160,1 sn. Bellekte kilitli, yüksek
öncelikli ve hiçbir bekleyen çağrı yapmayan bir süreç bile bu sırada dakikalarca
çalışamıyor. Kullanıcı alanındaki bir politika bu sırada hiçbir şey yapamaz. Etkili
olabilmesi için kilitlenme başlamadan **önce** davranması gerekir. Ağır baskıda
politika kazanç sağladı; orada baskı daha erken ve sürekli yükseldiği için servis
kilitlenmeden önce dondurma yapabiliyor olabilir. [Bu açıklama bir yorumdur,
ayrıca doğrulanmadı.]

Orta baskıda disk takasının (A) zram'dan (B) iyi çıkması da açıklanabilir. zram'a
RAM'in %100'ünü ayırmak, sıkıştırılmış veriye yer açmak için sayfa önbelleğini
küçültüyor. Programların kod sayfaları da 11,6 MB/s'lik diskten tekrar tekrar
okunuyor. zram anonim belleği hızlandırır, ancak bu "dosya sayfası thrashing"
durumunu engellemez.

## 7.6 Geçerliliği tehdit eden etkenler

- **Sanal makine gerçek donanım değil.** Disk sınırı hızı taklit eder, ama HDD'nin arama gecikmesini taklit etmez. CPU sınırı VirtualBox'ın zamanlayıcısıyla uygulanır. Kilitlenmelerin bir kısmı sanal makinenin kendisinden kaynaklanıyor olabilir.
- **Yük sentetik.** 6 `stress-ng` işçisi CPU'yu da yükler. Takılmanın bir kısmı bellekten değil CPU'dan gelebilir; bu etki her yapılandırmada aynıdır. Gerçek uygulamaların bellek erişim deseni farklıdır.
- **Tekrar sayısı az.** Orta baskıda aynı ayarla 94 ile 356 sn arasında sonuç alındı. 3 tekrarla yalnızca ağır baskıdaki tam ayrışma istatistiksel olarak desteklenebiliyor. Düzeltme sonrası C/D'nin önceki C/D'den kötü görünmesi de bu dağılım içinde yorumlanamaz.
- **Ölçüm araçlarının kendisi baskıdan etkilenir.** Bu yüzden asıl ölçüt, ölçerin kendi verisinden hesaplanan toplam takılmadır (7.3, 7.5).
- **Ana bilgisayarın arka plan yükü** ölçümleri etkileyebilir.

## 7.7 Değerlendirme

Z-Performans, bellek baskısı uzun süre ağır seyrettiğinde ön plandaki uygulamanın
yaşadığı donmayı yaklaşık yarıya indirdi ve hiçbir durumda bir uygulamanın OOM
ile kapanmasına yol açmadı. Uçtan uca test, politikanın mekanizmasının doğru
çalıştığını gösterdi: odaktaki uygulama korundu, arka plandaki uygulama
sıkıştırılıp donduruldu, kapanışta sistem temiz bırakıldı.

Öte yandan orta baskıda, sistem genelinde kısa süreli ama derin kilitlenmeler
yaşanan bir ortamda, politika ölçülebilir bir fayda sağlamadı. Teşhis çalışması
bunun nedenini ortaya koydu: kullanıcı alanındaki bir servis, kilitlenme sırasında
çalışamaz. Bu, öneride öngördüğümüz bir kısıt değildi ve projenin en önemli
öğrenimlerinden biri oldu. Teşhis sürecinde bir hata da bulunup düzeltildi
(baskı sürerken çözme, B-M16). Ölçüm yöntemine ilişkin iki önemli ders de
çıkarıldı: tik başına yüzdeliklerin yanıltıcılığı ve ölçüm araçlarının baskıdan
etkilenmesi.

**Gelecek çalışma:**
1. Daha erken davranmak: PSI'ya ek olarak `MemAvailable` eğilimi ile öngörü (I-03).
2. zram boyutunu küçültmek (RAM'in %50'si) ve sayfa önbelleğine etkisini ölçmek.
3. Gerçek eski donanımda (HDD, 2–4 GB RAM) ve her yapılandırma için en az 10 tekrarla ölçüm.
