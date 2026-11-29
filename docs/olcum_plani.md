# Ölçüm Planı (Aşama 2)

**Karar (29.11):** Ölçümler `main`'deki araçların (`tests/measure/run.sh`, `tests/analysis/analyze.py`) tanımlarıyla yapılır. Aşama 1 önerisindeki tanımlardan farklar teknik raporda bu dokümandaki eşleştirme tablolarıyla açıklanır. Aşama 2 dokümanı, temel amaç ve özgün katkı korunduğu sürece kapsamın güncellenmesine izin veriyor.

## 1. Uygulamaların servise bildirilmesi (B-M12, düzeltildi)
**Durum:** Aşağıdaki değişiklik `workload.sh` (`--start-delay`, `--pid-file`) ve `run.sh` içinde yapıldı. Her C/D çalıştırmasından sonra `meta.txt`'de `zperfd yonetime aldi: 7 uygulama` (6 yük + ölçer) ve `kademe 2 dondurma sayisi` satırlarını kontrol edin. `UYARI: ... gecersiz` satırı çıkarsa o çalıştırma kullanılmaz.

Sorun neydi: `run.sh` yükteki süreçleri servise bildirmiyordu. Servis bir uygulamayı yalnızca odak bilgisiyle yönetime alıyor (`policy_on_focus`). Bu haliyle C ve D'de politika hiçbir uygulamaya dokunmaz ve sonuç B'den farklı çıkmaz. Raporun asıl kanıtı (politikanın etkisi) bu yüzden ortaya çıkmaz.

**Yapılan değişiklik:** C ve D'de, `pressure-e2e.sh`'deki yöntemle. Adil karşılaştırma için yük dört senaryoda da aynı biçimde (ayrı süreçler, 3 sn gecikme) başlatılır.
1. Yük başladıktan sonra `workload.sh`'nin başlattığı her "uygulama" sürecini ayrı bir adla servise odak olarak bildir (`ZperfClient.send_focus(ad, pid)`). Bu süreçler yönetime alınır ve kendi cgroup'larına taşınır.
2. En son odağı ön plan ölçerine (`interaction_prober`, örneğin "onplan" adıyla) ver. Yük süreçleri arka planda kalır; kademe 1'de sıkıştırılır, kademe 2'de dondurulur. Ön plandaki ölçer korunur. Bu, önerideki "ön plandaki uygulama korunur" senaryosunun karşılığıdır.
3. Süreçler bellek ayırmaya başlamadan önce bildirilir. cgroup v2'de sayfalar taşınmaz (B-M05); yük `--start-delay 3` ile bellek ayırmayı 3 sn geciktirir, ölçer bu süreyi de kapsar.
4. **Kontrol:** `run.sh` bunu otomatik olarak `meta.txt`'ye yazar (yukarıdaki "Durum").

**M1 ölçeri düzeltmesi (B-M14):** Ölçer eskiden gecikmeyi biriktiriyordu; düzeltildi. Bu düzeltmeden önce alınmış ölçümler kullanılmaz.

## 2. Senaryolar ve öneriyle eşleştirme
| `main` | Tanım (`run.sh`) | Öneride karşılığı | Not |
|---|---|---|---|
| **A** | zram yok, zperfd yok (disk takası) | B "Disk takası" | Pardus varsayılanı |
| **B** | Yalnız zram: RAM'in %100'ü, lz4, öncelik 100; politika yok | C "zram-tools varsayılanı" | zram-tools varsayılanı RAM'in %50'sini ayırır. `main`'in B'si daha **güçlü** bir karşılaştırma noktası: C/D, B'yi geçerse bu temkinli bir sonuçtur. |
| **C** | zperfd, "Dengeli" | D "Z-Performans" | zperfd de varsayılan olarak RAM'in %100'ü kadar zram kurar; **B ile aynı zram**. C ile B arasındaki fark yalnızca politikadan gelir. |
| **D** | zperfd, "Akıllı Tahta" | (öneride yok) | Profil karşılaştırması: ek kazanç |
| — | — | A "Takas yok" | `main`'de yok. Gerekirse `swapoff -a` ile elle eklenebilir; asıl karşılaştırma için gerekli değil. |

**Asıl karşılaştırma:** C ve D'nin B'ye göre farkı. Önerideki "D'nin C'ye göre" ifadesinin karşılığı budur.

## 3. Ölçütler ve öneriyle eşleştirme
| Öneride | `analyze.py`'de | Durum |
|---|---|---|
| M1 Ön plandaki takılma süresi | **M1** Etkileşim takılması (ort/p95/p99/max, ms) | Doğrudan karşılık |
| M2 Ağır baskı süresi (`full avg10 > 10`) | **M3** PSI (some/full ortalaması, `some > %20` süresi) | Benzer; eşik farklı, raporda belirtilir |
| M3 Tepkisizliğe kadar açılabilen sekme sayısı | — | **Ölçülmüyor.** Yük sabit boyutlu ve sentetik. Raporda kapsam değişikliği olarak yazılır. |
| M4 OOM ile kapanan süreç | **M5** OOM / kill sayısı | Doğrudan karşılık |
| M5 Maliyet (CPU, takas trafiği, sıkıştırma) | **M2** pswpin, **M4** zram verimi, **M6** servis CPU/RSS | Daha ayrıntılı karşılık |
| M6 Donmuş uygulamanın dönüş süresi | — | **Otomatik ölçülmüyor.** Demo sırasında elle (kronometre) ya da `zperfd.log` zaman damgalarıyla ölçülür. |

**Başarı hedeflerinin yeniden ifadesi** (öneri: "M1'de en az %30 azalma, M3'te %20 artış, M4 = 0, M6 < 3 sn"):

| Hedef | Ölçüt | Durum |
|---|---|---|
| H1 | C'nin (ve D'nin) **M1 toplam takılma** süresi B'ninkinden en az %30 düşük (max ve p95 ek bilgi) | Önerinin M1 hedefi. Ağır baskıda p95 yanıltıcı (B-M15, §8). |
| H2 | C/D'de **M5 = 0** (OOM yok) | Önerinin M4 hedefi |
| H3 | C/D'de PSI (M3) B'den düşük | Ek |
| H4 | Donmuş uygulamanın dönüşü < 3 sn | Önerinin M6 hedefi; elle ölçülür |
| — | Önerinin M3 (sekme sayısı) hedefi | Ölçülmedi; raporda gerekçesiyle yazılır |

Hedef tutmazsa sonuç **olduğu gibi** raporlanır ve nedeni tartışılır.

## 4. Test düzeneği
- **Sanal makine:** Pardus 25.2 XFCE, **2 GB RAM, 2 sanal çekirdek**, VirtualBox CPU kullanım sınırı %40, disk bant genişliği 20 MB/s. Gerekirse ana bilgisayarda (makine kapalıyken), önce bellek ve CPU:
  ```bash
  VBoxManage modifyvm "Pardus25-XFCE" --memory 2048 --cpus 2 --cpuexecutioncap 40
  ```
  Sonra disk bant genişliği için bir grup oluşturun:
  ```bash
  VBoxManage bandwidthctl "Pardus25-XFCE" add HDD --type disk --limit 20M
  ```
  ve diski bu gruba bağlayın (`<VDI yolu>` yerine sanal diskin tam yolunu yazın):
  ```bash
  VBoxManage storageattach "Pardus25-XFCE" --storagectl "SATA" --port 0 --device 0 --type hdd --medium "<VDI yolu>" --bandwidthgroup HDD
  ```
- **Hazırlık:** Ölçümden önce anlık görüntü ("olcum-temel") alınır. Derleme bir kez yapılır:
  ```bash
  make && make prober
  ```
- **Parametreler:**
  - `--duration 120 --procs 6`
  - `--mem-mb` değeri, ilk denemede B'de belirgin baskı (PSI `some` > %20) oluşacak şekilde seçilir (2 GB için başlangıç: 1800).
  - Seçilen değer **sabitlenir** ve raporda yazılır.

## 5. Yürütme
1. **Tekrar ve sıra:** Her senaryo **en az 3 kez**. Sıra karıştırılır: `A B C D`, `B C D A`, `C D A B`. Toplam 12 çalıştırma, yaklaşık 45 dakika.
2. **Çalıştırmalar arasında:** Mümkünse makineyi yeniden başlatın (ya da anlık görüntüye dönün). Değilse en azından takası boşaltın:
   ```bash
   sudo swapoff -a && sudo swapon -a
   ```
   ve sistemin durulması için 60 sn bekleyin.
3. **Her çalıştırma:**
   ```bash
   sudo tests/measure/run.sh C --duration 120 --mem-mb 1800 --procs 6
   ```
   Çıktı `tests/measure/data/<senaryo>-<zaman>/` klasörüne yazılır. Bu klasör depoya **konmaz** (ham veri büyük). Yalnızca özet tablo ve grafikler rapora girer.
4. **Analiz:**
   ```bash
   mkdir -p rapor && tests/analysis/analyze.py --out rapor/ tests/measure/data/*/ | tee rapor/tablo.txt
   ```
   Grafikler: `rapor/psi_some.png`, `m1_stall.png`, `m1_cdf.png`.

## 6. Tamamlayıcı kanıt: `pressure-e2e.sh`
Uçtan uca test, politikanın mekanizmasını tek bir çalıştırmada gösteriyor (29.11, Pardus 25.2):
- Odaktaki B'ye hiç dokunulmadı.
- Arka plandaki A, kademe 2'de dondurulup 300 MB'tan 140 MB'a sıkıştırıldı.
- Kapanış temiz.

`pressure-sonuc/timeline.csv` dosyasından çizilecek bir zaman serisi grafiği (A ve B bellek, PSI, dondurma anı) raporda "mekanizma" şekli olarak kullanılabilir. A–D ölçümü ise "etki" kanıtıdır.

## 7. Geçerliliği tehdit eden etkenler (raporda yazılacak)
- Sanal makine gerçek eski donanım değildir. Disk sınırı hızı taklit eder ama HDD arama gecikmesini taklit etmez.
- Yük sentetiktir. Gerçek uygulamaların bellek erişim deseni farklıdır (`--apps` kipi gerçek uygulamalarla denenebilir; B-M13'e dikkat).
- 3 tekrar istatistiksel olarak zayıftır. Küçük farklarda "anlamlı fark" iddiası yapılmaz.
- Ana bilgisayarın arka plan yükü ölçümleri etkileyebilir.
- Disk sınırı 20 MB/s ayarlandı; ölçülen yazma hızı 11,6 MB/s (`dd`, `oflag=direct`, `$HOME`'a).
- 6 `stress-ng` işçisi CPU'yu da yükler (CPU sınırı %40). Takılmanın bir kısmı bellekten değil CPU'dan gelebilir; bu etki dört senaryoda aynıdır.

## 8. İlk tam tur (29.11, `--duration 120 --mem-mb 1800 --procs 6`)
12 çalıştırmanın hepsi geçerli: C/D'de 7/7 uygulama yönetime alındı, hiçbir senaryoda OOM yok. Değerler `run.sh` özetinden (toplam takılma = n × ortalama).

| Senaryo | Toplam takılma (sn), 3 çalıştırma | Ortalama | B'ye göre | Max takılma (sn), ortalama | p95 (ms), ortalama | Kademe 2 dondurma |
|---|---|---|---|---|---|---|
| A | 228, 342, 380 | 316 | +2% | 279 | 204 | — |
| B | 258, 358, 316 | 311 | — | 297 | 88 | — |
| C | 114, 144, 215 | 158 | **−49%** | 135 | 148 | 8, 0, 3 |
| D | 145, 139, 230 | 171 | **−45%** | 154 | 86 | 0, 0, 6 |

**Yorum:**
- Bu yük düzeyinde sistem her senaryoda dakikalarca yanıt vermiyor. Ölçer 120 sn'lik ölçümü 3–7 dakikada bitirebildi.
- zperfd toplam takılmayı ve en uzun takılmayı yaklaşık yarıya indiriyor. H1 (≥%30) toplam takılmaya göre tutuyor. H2 (OOM yok) tutuyor.
- p95 bu karşılaştırmada kullanılamaz (B-M15): en çok takılan çalıştırma en az örneği üretiyor.
- Yalnız zram (B) disk takasına (A) göre kazanç sağlamıyor. Fark politikadan geliyor. Bu, önerinin ana savını destekler.
- Kademe 2'nin hiç dondurmadığı çalıştırmalarda da kazanç var; etki büyük ölçüde kademe 1 geri kazanımından geliyor olabilir. Raporda iddia buna göre sınırlanır.
- Çalıştırmalar arası fark büyük (C: 114–215 sn). 3 tekrarla "yaklaşık yarıya" demek doğru; kesin yüzde vermek yanlış olur.

**İkinci tur (önerilen):** Orta baskı düzeyinde (`--mem-mb 1400`), aynı sıra ve tekrar sayısıyla. Sistem orada kilitlenmezse p95 de anlamlı olur ve rapor iki baskı düzeyini gösterir.

**Toplayıcı verisi (29.11 turu) güvenilir değil.** PSI, pswpin ve zram değerleri bu turda kullanılmaz:
- A ve B'de PSI ortalaması 0–0,4 çıktı, tek bir B çalıştırmasında pswpin 0. Sistem kilitliyken bu değerler olamaz. Toplayıcı her saniye ~10 süreç (`date`, `awk`, `sleep`...) başlatıyordu; ağır baskıda bunlar diskten sayfa beklediği için dakikalarca örnek alınamadı. Grafikte "düz çizgi" olarak görünen yerler bu boşluklardır.
- zram oranı her senaryoda 64x çıktı: toplayıcı etkin aygıtı değil ilk zram aygıtını okuyordu. Önceki çalıştırmadan kalan boş `zram0` A'da bile okunuyordu.
- **Düzeltme:** Toplayıcı artık yalnız bash yerleşikleriyle çalışıyor (döngüde fork yok). zram'ı `/proc/swaps`'taki etkin aygıttan okuyor. `analyze.py` 16 MB altındaki zram örneklerini saymıyor ve grafikte örnek olmayan aralıkları boş bırakıyor.
- M1 (ölçerin kendi verisi) bu sorundan etkilenmez; §8 tablosu geçerli.

## 9. İkinci tur (29.11, `--mem-mb 1400`, yeni toplayıcı)
12 çalıştırma geçerli (C/D 7/7, OOM 0). Toplayıcı bu kez yeterli örnek aldı.

| Senaryo | Toplam takılma (sn), ortalama (min–max) | B'ye göre | Max takılma (sn) | Süre (sn) |
|---|---|---|---|---|
| A | 122 (118–130) | −15% | 89 | 133 |
| B | 143 (102–168) | — | 135 | 153 |
| C | 155 (120–220) | +8% | 152 | 161 |
| D | 181 (127–244) | +27% | 156 | 190 |

- Orta baskıda da her çalıştırmada tek bir uzun kilitlenme (54–242 sn) var; toplam takılmanın neredeyse tamamı bu. 3 tekrarla B/C/D farkı ayırt edilemiyor; zperfd bu yükte fayda sağlamadı.
- A, B'den iyi: zram'a RAM'in %100'ü ayrılınca sayfa önbelleği küçülüyor, programların kod sayfaları yavaş diskten tekrar tekrar okunuyor. zram bunu engellemez.
- **Neden araştırıldı (B-M16):** zperfd'nin 5 sn'lik periyodik işi, kilitlenme boyunca beklenenin %5–60'ı kadar yapılabildi. Servis kendisi de takılıyordu. Ayrıca uyanınca süresi dolmuş tüm donmuş uygulamaları birden çözüyordu.
- **Düzeltme sonrası (B-M16 PR'ı):** 2. tur C ve D yeniden ölçülür (A ve B değişmez, tekrar gerekmez). Raporda üç aşama gösterilir: ilk sonuç → teşhis → düzeltme sonrası.

## 10. B-M16 düzeltmesi sonrası (29.11, yalnız C/D, 1400 MB)
| Senaryo | Toplam takılma (sn), ortalama (min–max) | B'ye göre | `periyodik` / beklenen |
|---|---|---|---|
| C | 184 (158–198) | +29% | 2–4 / 32–40 |
| D | 262 (230–293) | +83% | 4–6 / 46–60 |

- `mlockall` etkin (RSS 1,7 → 2,6 MB) ama servis yine çalışamıyor: neden servisin kendi sayfaları değil.
- Sıra tutarlı: A < B < C < D. Ne kadar çok reclaim, o kadar kötü. Hipotez (B-M17): sistem zaten zram'a takas ederken `memory.reclaim` ek sıkıştırma işi ve CPU yükü getiriyor (sanal makinede CPU sınırı %40); ayrıca yazım sürerken tek thread'li döngü bloke oluyor.
- **Teşhis turu:** E senaryosu (C ile aynı, `--no-reclaim`) ve zaman damgalı günlük. E, B'den iyiyse etki dondurmadan, zarar reclaim'den geliyor demektir.

## 11. Üçüncü tur: teşhis (29.11, 1400 MB, E ve C)
| Senaryo | Toplam takılma (sn) | Ortalama | `periyodik` / beklenen | En uzun reclaim yazımı |
|---|---|---|---|---|
| C | 94, 356 | 225 | 10 / 25, 2 / 72 | 300 ms |
| E (reclaim yok) | 155, 223, 316 | 231 | 2–3 / 32–64 | — |

- Reclaim bloke etmiyor ve farkın nedeni değil (B-M17 çürütüldü).
- Reclaim kapalıyken de servis çalışamıyor: kilitlenme sistem genelinde. Kullanıcı alanındaki bir servis bu sırada hiçbir şey yapamaz.
- Aynı ayarda C 94 ile 356 sn arasında: orta baskıda sonucu kilitlenmenin olup olmadığı ve süresi belirliyor.

**Ölçüm burada durduruldu** (teslim takvimi). Ek ölçüm yapılmaz; aşağıdaki özet rapora girer.

## 12. Nihai özet (rapor için)
**Toplam takılma (sn), çalıştırmalar ve ortalama.** Değerler `rapor/tur*/tablo.txt`'den.

| Düzenek | A | B | C | D | E |
|---|---|---|---|---|---|
| **Ağır, 1800 MB** (tur 1) | 228, 342, 380 → **316** | 258, 358, 316 → **311** | 114, 144, 215 → **158** | 145, 139, 230 → **171** | — |
| **Orta, 1400 MB** (tur 2) | 118, 119, 130 → **122** | 102, 160, 168 → **143** | 120, 126, 220 → **155** | 127, 173, 244 → **181** | — |
| Orta, B-M16 sonrası (tur 2b) | — | — | 158, 198, 198 → **184** | 230, 263, 293 → **262** | — |
| Orta, teşhis (tur 3) | — | — | 94, 356 → **225** | — | 155, 223, 316 → **231** |

**Anlamlılık (tur 1):** 6 C/D çalıştırmasının hepsi, 3 B çalıştırmasının hepsinden iyi. Mann-Whitney U = 0. Tek yönlü p = 1/C(9,3) = 1/84 ≈ 0,012. Yalnız C ya da yalnız D için (3'e 3) ulaşılabilecek en küçük p = 1/20 = 0,05. Diğer turlarda böyle bir ayrışma yok; fark iddia edilmez.

**Hedefler:**
| Hedef | Ağır baskı | Orta baskı |
|---|---|---|
| H1: toplam takılma B'den ≥%30 düşük | **Tuttu** (C −%49, D −%45) | **Tutmadı** (fark yok ya da daha kötü) |
| H2: OOM yok | Tuttu | Tuttu (35 geçerli çalıştırmanın hiçbirinde OOM yok) |
| H3: PSI B'den düşük | Ölçülemedi (toplayıcı aç kaldı) | Ayırt edilemez |
| H4: dönüş < 3 sn | Demoda elle ölçülecek | — |

**Yorum (rapordaki tartışma):**
1. Uzun süren ağır baskıda politika, tek bir 5 dakikalık donmayı birkaç kısa donmaya bölüyor; toplam ve en uzun takılma yarıya iniyor.
2. Orta baskıda her çalıştırmada tek, sistem genelinde bir kilitlenme var. Bellekte kilitli, yüksek öncelikli zperfd bile bu sırada çalışamıyor. Politika ancak kilitlenmeden **önce** davranabilirse etkili olabilir.
3. Disk takası (A) orta baskıda yalnız zram'dan (B) iyi: zram'a RAM'in %100'ünü ayırmak sayfa önbelleğini küçültüyor; kod sayfaları yavaş diskten yeniden okunuyor.
4. B-M16 sonrası C/D'nin önceki C/D'den kötü görünmesi bu dağılımla yorumlanamaz; "düzeltme zarar verdi" denmez.
5. Ölçüm aracı sorunları da bulgudur: tik başına yüzdelikler (B-M15) ve fork eden toplayıcı ağır baskıda yanıltıcı.

**Gelecek çalışma:** daha erken davranmak (I-03, `MemAvailable` tabanlı algılama ve öngörü), zram boyutunu küçültmek (RAM'in %50'si), gerçek eski donanım, her senaryo için ≥10 tekrar.
