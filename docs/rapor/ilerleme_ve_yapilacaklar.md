# İlerleme ve Yapılacaklar

**Tarih:** 2 Aralık 2026 · **Teslim:** 7 Aralık 2026 · **Hedef kitle:** ekip (Furkan, Melih)

Bu dosya, 2 Aralık'ta yapılan çalışmanın özetini ve demoya/teslime kadar kalan işleri
tutar. Her kalan işin yanında hangi rapor bölümünü beslediği ve önerilen sorumlu yazılı.

---

## 1. Bugün yapılanlar (2 Aralık)

### Rapor bölümleri (içerik olarak kapandı)
- **Bölüm 1 + Kapak:** TOBB ETÜ / Müh. Fak. / Bilgisayar Müh., BİL461, dersi veren
  Kemal Bıçakçı, "Aralık 2026", logosuz. Kapak bloğu dosyada yorum olarak hazır.
- **Bölüm 2:** Somut problem rakamı eklendi (A senaryosu: ağır baskıda ön plandaki
  uygulama toplam ort. 316 sn, en uzun tek takılma 279 sn, OOM yok). Taslak notu
  kaldırıldı. "zram kapalı / swappiness=60" doğrulaması K4 adım 1.1'e taşındı.
- **Bölüm 3:** Taslak notu kaldırıldı. `pick_victim` gerekçesi (tasarım kararı) yazıldı.
  Ses algılama satırı "özellik kaldırıldı" farkına dönüştürüldü.
- **Bölüm 4:** Taslak notu kaldırıldı. RSS `~2,6 MB (mlockall)` olarak düzeltildi. Tüm
  teknik iddialar kodla/protokolle doğrulandı (soket 0666, SO_PEERCRED, isim regex,
  PID≤1, zram arayüzleri).
- **Bölüm 5:** Taslak notu kaldırıldı. **Şekil 1** Mermaid olarak üretildi
  (`sekil/sekil1_mimari.mmd` + gömülü blok). **Şekil 2** K4'e bağlandı.
- **Bölüm 6:** Taslak notu kaldırıldı. "ses çalanlar" kalıntısı temizlendi.
  `pick_victim` gerekçesi dolduruldu. **B-M11 taslağı** yazıldı (Melih onaylayacak).
- **Bölüm 8:** İş bölümü git geçmişiyle karşılaştırıldı; yeni dağılıma göre yeniden
  yazıldı (Furkan = odak ajanı + arayüz; Melih = servis çekirdeği + test/ölçüm +
  polkit/B-M11 + paketleme; politika/cgroup ortak). Tablo 5, 8.1 ve 8.3'teki iki
  kişisel katkı paragrafı eklendi. Bölüm 1 rol tablosu da hizalandı.
- **Bölüm 9:** Taslak notu kaldırıldı. Başlık "Bilinen hatalar ve kısıtlar" yapıldı;
  "açık hata yok, B-M01–B-M20 düzeltildi" cümlesi eklendi. Rakamlar doğrulandı.
- **Bölüm 10:** Lisanslar dolduruldu (kmod, pycairo, libnotify, matplotlib). Kaynakça
  tamamlandı (OSTEP künyesi, çekirdek belge URL'leri + erişim tarihi). YZ kullanımı
  yeni dağılıma göre düzenlendi; **Furkan'ın YZ beyanı taslak** (araç + kapsam
  doğrulanacak).

### Kod / yapı değişiklikleri
- **Ses algılama özelliği tamamen kaldırıldı.** `src/zperfd/audio.c` ve `audio.h`
  silindi; `main.c`, `policy.c`, `policy.h` temizlendi; `packaging/debian/control`
  ve README'den ses bağımlılıkları çıkarıldı. Artık **odaktaki dışında her uygulama**
  (medya oynatsa bile) dondurulabilir. İlgili tüm dokümanlar güncellendi.
- **CHECKLIST tutarsızlığı düzeltildi:** `pick_victim` açıklaması koda uyduruldu
  (anlık `memory.current`; yaş/skor çarpanı yok).

> **Not:** Bu değişiklikler 2 Aralık'ta `main`'e commit edildi (`2e3f9dc`). Pardus'ta
> derleme + test henüz yapılmadı (aşağıda A). Repo hocaya verilmeyecek (karar alındı).

---

## 2. Demoya/teslime kadar yapılacaklar

### A. Kod: derleme + test (Pardus) — **yapıldı (2 Aralık)** · Sorumlu: Melih
Pardus 25.2 sanal makinesinde, `main` = `00becfd` (PR #19) üzerinde:
- [x] `make clean && make`: 10 dosya derlendi, uyarı yok; `audio.o` yok
- [x] `sudo tests/run-unit-tests.sh`: **6 geçti, 0 kaldı, 0 atlandı**
- [x] `sudo tests/load/pressure-e2e.sh` → **`SONUC: GECTI`** (ajan test süresince
  duraklatıldı; A 3. sn'de donduruldu, 300 → 85 MB; odaktaki B hiç dondurulmadı;
  kapanışta donmuş cgroup, zram ve soket kalmadı)
- [x] Yeni sürüm kuruldu (`sudo make install`), servis yeniden başlatıldı: `active`
- [ ] Ses çalan uygulamanın da artık dondurulabildiği elle doğrulanacak (davranış
  değişti; demo provasında arka planda müzik çalan bir pencereyle denenebilir)

### B. K4 — temiz Pardus kurulum testi — **yapıldı (2 Aralık)** · Sorumlu: Melih
`docs/k4_kontrol.md` izlenecek. Beslediği rapor alanları:
- [x] **Adım 1.1** zram/swappiness taban durumu → **Bölüm 2.1** netleştirildi
- [x] `systemd-cgls` çıktısı (ölçüm makinesinde alındı) → **Şekil 2** (`sekil2_cgroup.png`)
- [x] Çekirdek sürümü, VirtualBox sürümü, ana bilgisayar özellikleri → **Bölüm 7.1**
- [x] **H4 kronometre** ölçümü: 1,58 / 1,91 / 2,01 sn → **Bölüm 7.4**
- [ ] `tests/test_agent_ipc.py` çalıştırma sonucu → **Bölüm 7.2**
- [ ] Lisansların `/usr/share/doc/<paket>/copyright` ile teyidi → **Bölüm 10.1**
- [x] README'yi izleyerek kurulumun baştan sona çalıştığı (temiz makine); bulgular README'ye işlendi
- Not: Şekil 2 çıktısı K4'te alınamadı (paket kaldırıldı); 2.12'de ölçüm makinesinde alındı.

### C. Bölüm 7'yi kapatmak · Sorumlu: Melih (yorum: ikisi)
- [ ] K4'ten gelen `[...]` değerlerini yerleştir
- [ ] Taslak notunu kaldır, sayıları son bir kez kodla/ölçümle doğrula

### D. Şekiller · Sorumlu: Furkan (Şekil 1), Melih (Şekil 2)
- [ ] **Şekil 1:** `sekil1_mimari.mmd`'yi mermaid.live/draw.io'da aç, Türkçe karakter
      ve yerleşimi kontrol et, `sekil1_mimari.png` olarak dışa aktar
- [x] **Şekil 2:** K4'te alınan `systemd-cgls` görüntüsü + "önce/hatalı" ağaç çizimi

### E. Üyeye özel doğrulamalar
- [ ] **Furkan:** 8.3 paragrafını kendi cümlelerinle gözden geçir; 10.3'teki YZ
      aracını ve kapsamını doğru doldur; viva için `focus.py`, `window.py`, `ipc.py`
      kodunu açıklayabilecek düzeyde hazırlan
- [ ] **Melih:** Bölüm 6'daki **B-M11 taslağını** onayla/kendi cümlelerine çevir;
      viva için servis çekirdeğini (PSI, zram, cgroup, politika) açıklayabilecek
      düzeyde hazırlan

### F. Yumuşak tutarsızlıklar (karar + güncelleme)
- [ ] `docs/demo_ve_sunum.md` sunum rolleri eski dağılıma göre (Furkan mimariyi/B-M01
      anlatıyor) — yeni dağılıma göre güncellensin mi?
- [ ] `docs/teknik_rapor_plani.md` "Yazan" sütunu (4–6. bölümleri Furkan yazıyor) —
      güncellensin mi?

### G. Rapor → Word/PDF · Sorumlu: Melih
- [ ] `.md` bölümlerini Word'e aktar, başlık stilleri, otomatik içindekiler
- [ ] Şekilleri yerleştir (PNG'ler), künye/kapağı diz → `technical_report.pdf`

### H. Demo videosu (8–10 dk) · Sorumlu: ikisi
- [ ] Erken kaba prova kaydı (süre tut, B-M17 sürprizini erken gör)
- [ ] K4 sonrası gerçek kurulumla kaydet; baskıyı `MemoryHigh`-scope'lu `stress-ng`
      ile üret (masaüstü kilitlenmesin)
- [ ] Yedek: `pressure-e2e.sh` `SONUC: GECTI`; videoyu sözlü sunumda açık bulundur
- [ ] YouTube "liste dışı" yükle → `VIDEO_LINK.txt`

### I. Teslim paketi (son) · Sorumlu: Melih
- [ ] `main` temizken: `git archive --prefix=source_code/ HEAD` → `source_code/`
- [ ] `README.md`, `technical_report.pdf`, `VIDEO_LINK.txt` ekle → `Pardus_Z_Performans.zip`
- [ ] Zip'i boş klasöre açıp README'deki kurulumu oradan dene (packaging provası)
- [ ] UZAK sistemine yükle

---

## 3. Rapor bölüm durumu (özet)

| Bölüm | Durum |
|---|---|
| 1 Proje ve grup (+kapak) | ✅ Tamam |
| 2 Problem ve amaç | ✅ (K4-1.1 ile zram/swappiness ifadesi netleşecek) |
| 3 Kapsam ve katkı | ✅ Tamam |
| 4 Teknik yaklaşım | ✅ Tamam |
| 5 Sistem mimarisi | ✅ metin; Şekil 2 hazır; Şekil 1 render bekliyor |
| 6 Gerçekleştirim | ✅ (B-M11 Melih onayı bekliyor) |
| 7 Test ve değerlendirme | ⏳ K4 verileri bekliyor |
| 8 Grup çalışması | ✅ (üye paragrafları kişisel gözden geçirme bekliyor) |
| 9 Sonuç ve kısıtlar | ✅ Tamam |
| 10 Kaynaklar ve YZ | ✅ (Furkan YZ beyanı doğrulama bekliyor) |
