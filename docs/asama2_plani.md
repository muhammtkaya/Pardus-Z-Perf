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
| K3 | `zperfd.service`: `ExecStopPost` + `OOMScoreAdjust` (I-01). **Kod yazıldı** (`zperfd --cleanup`); kalan: Pardus'ta `kill -9` testi | Servis `SIGKILL` ile ölürse donmuş uygulamalar hemen çözülür | Melih (test) |
| K4 | `.deb`'i temiz Pardus'a kurup servis, autostart ve menüyü doğrulamak | README ve demo bu yolu kullanacak | Melih |
| K5 | X11'de dondurmanın compositor'ı kilitlemediğini test etmek | Kullanıcı deneyimi riski | Melih |
| K6 | `audio.c`'nin PipeWire ile çalışması (I-05) | Servis root; kullanıcının ses sunucusuna erişemeyebilir | Furkan |
| K8 | Donmuş uygulamanın dönüş süresi (H4, < 3 sn) | Önerinin M6 hedefi; otomatik ölçülmüyor | Melih (K7 sırasında kronometreyle) |
| K9 | README'ye son değişiklikler: `--cleanup`, `--no-reclaim`, E senaryosu, zaman damgalı günlük, `mlockall` | README güncel olmalı | Melih (K4 ile birlikte) |
| K7 | Arayüz ve ajanın elle kontrolü: odak, bildirim, "asla dondurma" düğmesi | CHECKLIST satır 132 | Melih |

**Kapsam daraltma sırası (gecikme olursa):** Önce K6 (ses) kısıt olarak raporlanır, sonra K5. **K1 ve K2 kesilmez.**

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
- [ ] Projeyi daha önce görmemiş biri, temiz bir Pardus'ta README'yi izleyerek çalıştırabildi (K4 ile birlikte)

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
Deponun kökünde, `main` güncel ve temizken (`git status` boş):
```bash
rm -rf teslim && mkdir teslim
git archive --format=tar --prefix=source_code/ HEAD | tar -x -C teslim
cp README.md teslim/
cp /yol/technical_report.pdf teslim/
cp /yol/VIDEO_LINK.txt teslim/
(cd teslim && zip -r ../Pardus_Z_Performans.zip .)
```
- `git archive` yalnızca depoya işlenmiş dosyaları alır; `build/`, ölçüm verisi ve `.deb` gibi izlenmeyen dosyalar otomatik olarak dışarıda kalır.
- **Son kontrol:** Zip'i boş bir klasöre açın ve README'deki kurulum adımlarını oradan deneyin.
