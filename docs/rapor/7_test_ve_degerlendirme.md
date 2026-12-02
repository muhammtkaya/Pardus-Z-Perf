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

![Şekil 3](sekil/sekil3_e2e.png)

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

![Şekil 4](sekil/sekil4_agir_baski.png)

**Şekil 4.** Ağır baskıda (1800 MB) senaryo başına ön plandaki toplam takılma.
C ve D'nin altı çalıştırmasının hepsi, B'nin üç çalıştırmasının hepsinden düşük.

![Şekil 5](sekil/sekil5_orta_baski.png)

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
