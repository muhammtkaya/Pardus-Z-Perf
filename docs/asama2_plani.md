# Aşama 2 Teslim Planı

**Nihai teslim:** 7 Aralık 2026 Pazartesi. UZAK sistemine tek bir zip yüklenir; ardından sözlü sunum yapılır.

**Grup:** Muhammed Furkan Kaya (231101014), Melih Türker (231101023).

**Kaynak:** `BIL461-Proje-Asama2.pdf` (Aşama 2 dokümanı) ve teslim edilen Aşama 1 önerisi (17 Kasım).

## 1. Durum (29 Kasım akşamı)
| Aşama 2 şartı | Durum |
|---|---|
| Temel işlevler çalışıyor | Servis, ajan, arayüz, profiller, polkit hazır. Pardus 25.2'de birim testleri 6/6, `pressure-e2e.sh` GEÇTİ. polkit/oturum hatası PR #1 ile düzeldi (B-M11). |
| Pardus üzerinde test edildi | Sanal makinede ve Furkan'ın kurulu Pardus'unda. Kalan doğrulamalar: aşağıda §2. |
| Bilinen hata ve kısıtlar belirtildi | `docs/bulgular.md` var; README'de "Bilinen kısıtlar" bölümü eklendi. |
| Görev ve sorumluluklar somut | Raporda yazılacak (§3, [teknik rapor planı](teknik_rapor_plani.md)). |
| Kaynak kod ve bağımlılıklar | Depo hazır. Zip yapısı: §5. |
| README | Aşama 2'nin istediği başlıklara göre güncellendi (bu dal). Temiz makinede denenmesi gerekiyor. |
| Ölçümler | **Tamamlandı** (K1, K2). Sonuç ve teşhis: [olcum_plani.md](olcum_plani.md) §8–12. |
| Teknik rapor | Bölüm 7 taslağı hazır ([rapor/7_test_ve_degerlendirme.md](rapor/7_test_ve_degerlendirme.md)); diğer bölümler başlanmadı. Plan: [teknik_rapor_plani.md](teknik_rapor_plani.md) |
| 8–10 dakikalık demo videosu ve `VIDEO_LINK.txt` | **Başlanmadı.** Senaryo: [demo_ve_sunum.md](demo_ve_sunum.md) |

## 2. Kalan teknik işler
| # | İş | Neden | Önerilen sorumlu |
|---|---|---|---|
| K1 | ~~`run.sh`'nin yük süreçlerini servise bildirmesi (B-M12)~~ **Yapıldı** (PR #3) | | |
| K2 | ~~A–D ölçümleri ve analiz~~ **Yapıldı** (29.11; PR #4–#7). Furkan: sonuçları ve rapor bölüm 7'yi okuyup yoruma katılmalı. | Raporun "Test ve değerlendirme" bölümü | Melih, Furkan (yorum) |
| K3 | ~~`zperfd.service`: `ExecStopPost` + `OOMScoreAdjust` (I-01)~~ **Yapıldı ve doğrulandı** (PR #9; 29.11 `kill -9` testi, B-M18) | | |
| K4 | ~~`.deb`'i temiz Pardus'a kurup servis, autostart ve menüyü doğrulamak~~ **Yapıldı (2.12)**; sonuçlar ve bulgular: [k4_kontrol.md](k4_kontrol.md) "Sonuç" | README ve demo bu yolu kullanacak | Melih |
| K5 | ~~X11'de dondurmanın compositor'ı kilitlemediği~~ **Yapıldı** (29.11; B-M19 bulundu ve düzeltildi) | | |
| K6 | ~~`audio.c`'nin PipeWire ile çalışması (I-05)~~ **İptal:** ses algılama özelliği tamamen kaldırıldı (`audio.c` silindi); odaktaki dışında her uygulama dondurulabilir. | | |
| K8 | ~~Donmuş uygulamanın dönüş süresi (H4)~~ **Yapıldı**: servis 0–4 ms. Kalan: kronometre ölçümlerini rapora yazmak | | Melih |
| K9 | ~~README'ye son değişiklikler~~ **Yapıldı** (seçenekler, günlük, ExecStopPost, ZPERF_PROTECT kalıcı ayarı, E senaryosu, sonuç özeti, yeni kısıtlar). K4 ile temiz makinede denenecek. | | |
| K7 | ~~Arayüz ve ajanın elle kontrolü~~ **Yapıldı** (29.11; B-M20 bulundu ve düzeltildi) | | |

**Kapsam daraltma sırası (gecikme olursa):** K5. (K6/ses algılama özelliği tamamen kaldırıldı.) **K1 ve K2 kesilmez.**

## 3. Takvim
| Gün | Tarih | Furkan | Melih | Günün sonunda |
|---|---|---|---|---|
| 1 | 29 Kas Paz | K1 (`run.sh`) | PR #1 birleştirildi ✓; sanal makineyi ölçüm ayarlarına alma, "olcum-temel" anlık görüntüsü | Ölçüme hazır |
| 2 | 30 Kas Pzt | K3, K6 | K2: A–D ölçümleri | Ham veri tamam |
| 3 | 1 Ara Sal | Ölçüm sonuçlarını yorumlama; rapor bölüm 4–5 | K2 analiz; K4, K5, K7 | Tablo ve grafikler; doğrulamalar |
| 4 | 2 Ara Çar | **Kod dondurma** (yalnızca hata düzeltme); rapor bölüm 6 | README son hali; rapor bölüm 2, 3, 7 | Kod son hali |
| 5 | 3 Ara Per | Rapor bölüm 8 (kendi satırı), 9 | Rapor bölüm 8 (kendi satırı), 10; şekiller | Rapor taslağı |
| 6 | 4 Ara Cum | Melih'in bölümlerini okuma; temiz makinede README testi | Furkan'ın bölümlerini okuma; video provası | Rapor son taslak; README doğrulandı |
| 7 | 5 Ara Cmt | Video kaydı: servis bölümleri | Video kaydı ve kurgu | Video ham hali |
| 8 | 6 Ara Paz | Raporun PDF'i, kaynakça, yapay zekâ bölümü | Videoyu yükleme, `VIDEO_LINK.txt`, zip (§5), son kontrol (§4) | Teslim paketi hazır |
| 9 | 7 Ara Pzt | **Teslim (sabah).** Gün tampon olarak ayrıldı. | | UZAK'a yüklendi |

Sorumluluk dağılımı önerinin iş bölümüne göre önerilmiştir (Üye 1: servis; Üye 2: ajan, arayüz, test, ölçüm, paket). Ekip olarak netleştirin.

## 4. Teslim kontrol listesi (Aşama 2 dokümanına göre)

**Kaynak kod (2.1)**
- [ ] Çalışma için gereken kaynak kod, yapılandırma dosyaları ve kaynaklar `source_code/` içinde
- [ ] Üçüncü taraf kütüphaneler ve bağımlılıklar belirtilmiş (README "Bağımlılıklar ve lisanslar")
- [ ] Geçici dosya, derleme çıktısı (`build/`, `.deb`), `__pycache__`, ham ölçüm verisi (`tests/measure/data/`, `pressure-sonuc/`) **yok**

**README (2.2)**
- [ ] Hedef Pardus sürümü ve sistem gereksinimleri
- [ ] Gerekli yazılım ve kütüphaneler
- [ ] Kurulum adımları
- [ ] Çalıştırma komutları
- [ ] Temel işlevlerin kullanımı
- [ ] Örnek kullanım veya test senaryosu
- [x] Temiz bir Pardus'ta README'yi izleyerek kurulum, kullanım ve kaldırma çalıştı (K4, 2.12; README düzeltmeleri işlendi)

**Teknik rapor (2.3):** [teknik_rapor_plani.md](teknik_rapor_plani.md) içindeki 10 başlığın hepsi var; dosya `technical_report.pdf`.

**Video (2.4)**
- [ ] 8–10 dakika
- [ ] Yazılımın çalışması gösteriliyor (yalnızca slayt değil)
- [ ] Gerçek kullanım senaryosu üzerinden anlatım
- [ ] YouTube'a "liste dışı" yüklendi; bağlantı çıkış yapılmış bir tarayıcıda açılıyor
- [ ] `VIDEO_LINK.txt` içinde bağlantı var

**Özgünlük (6)**
- [ ] Açık kaynak bileşenler ve lisansları belirtilmiş
- [ ] Grubun özgün katkısı ayrılmış
- [ ] Yapay zekâ kullanımı amaçlarıyla birlikte raporda
- [ ] Her üye kodun tamamını ve kendi katkısını açıklayabiliyor ([sunum soruları](demo_ve_sunum.md))

## 5. Zip'in hazırlanması
Aşama 2'nin istediği yapı:
```
Pardus_Z_Performans.zip
├── source_code/          (deponun içeriği)
├── README.md
├── technical_report.pdf
└── VIDEO_LINK.txt
```
Deponun kökünde, `main` güncel ve temizken betikle hazırlanır:
```bash
./teslim-hazirla.sh --pdf docs/rapor/cikti/technical_report.pdf --video-link https://youtu.be/XXXXXXXX --sure "9 dk 30 sn"
```
Betik git durumunu, PDF'i ve video bağlantısını denetler; `git archive` ile yalnızca depoya işlenmiş dosyaları alır (`build/`, ölçüm verisi, `.deb` dışarıda kalır; eski taslak PDF ve ekip içi yapılacaklar listesi de dışlanır), zip'i boş bir klasöre açıp kaynağı derler ve birim testlerini çalıştırır. Çıktı: `Pardus_Z_Performans.zip` (git dışı).
- **Son kontrol:** Zip'i boş bir klasöre açın ve README'deki kurulum adımlarını oradan deneyin.
