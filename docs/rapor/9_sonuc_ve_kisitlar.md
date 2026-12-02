# 9. Sonuç ve Kısıtlar

## 9.1 Projenin mevcut durumu

Z-Performans'ın temel işlevleri çalışır durumdadır ve Pardus 25.2 üzerinde uçtan uca
test edilmiştir:

- Servis, odak ajanı, GTK arayüzü, profiller ve polkit yetkilendirmesi hazır;
  `.deb` paketi üretiliyor.
- Birim testlerinin altısı da geçiyor (`sudo tests/run-unit-tests.sh`); uçtan uca
  test (`pressure-e2e.sh`) geçiyor.
- **Mekanizma doğru:** Uçtan uca testte odaktaki uygulama korundu, arka plandaki
  uygulama kademe 2'de önce sıkıştırıldı (300 MB → 70 MB) sonra donduruldu, kapanışta
  sistem temiz bırakıldı.
- **Etki (ölçüm):** Ağır baskıda (1800 MB) zperfd, ön plandaki toplam takılmayı yalnız
  zram'a göre yaklaşık yarıya indirdi (6 C/D çalıştırmasının hepsi 3 B çalıştırmasından
  iyi). Orta baskıda (1400 MB) ölçülebilir fayda görülmedi. 35 geçerli çalıştırmanın
  hiçbirinde OOM olmadı. Ayrıntı ve tartışma: Bölüm 7.

## 9.2 Bilinen hatalar ve kısıtlar

Temel işlevlerde bilinen açık bir hata yoktur: geliştirme ve testlerde ortaya çıkan
bulgular (B-M01–B-M24) düzeltilmiş ya da aşağıda kısıt olarak belirtilmiş ve izlenebilir biçimde [bulgular.md](../bulgular.md)'de
kaydedilmiştir. Aşağıdakiler bir hatadan çok, mevcut sürümün **tasarım ve ortam
kısıtlarıdır:**

- **Masaüstü:** Yalnızca **XFCE / X11**. Odak libwnck ile alınır; Wayland ve GNOME
  desteklenmez.
- **PID vermeyen pencereler** yönetilmez (B-M09).
- **Tarayıcılar** tek uygulama olarak yönetilir; sekme bazında yönetim yoktur.
- **Ajandan önce açılan uygulamaların** o ana kadar ayırdığı bellek, cgroup v2'nin
  bellek sahipliği kuralı yüzünden reclaim kapsamı dışında kalır (B-M05). Dondurma
  yine çalışır.
- **Ayarlar kalıcı değil:** "Asla dondurma" işaretleri ve profil seçimi servisin
  belleğinde tutulur; servis yeniden başlayınca varsayılana döner. Kalıcı koruma için
  `ZPERF_PROTECT` kullanılır.
- **Bir uygulama iki adla görünebilir (B-M23):** Uygulama adı pencere sınıfından gelir.
  LibreOffice'in başlangıç penceresi `soffice`, Writer penceresi `libreoffice-writer`
  adını taşır; süreç ikinci gruba taşınır ve ilki boş kalır. Gerçek grup doğru
  yönetilir, ama arayüzde iki satır görünür.
- **Paket derleme bayrakları (B-M25):** `.deb` paketi `-O2` ve sertleştirme bayrakları
  olmadan derleniyor; ölçümler `make` ile (`-O2`) derlenen ikiliyle yapıldı. İşlev
  etkilenmiyor (temiz kurulum testi geçti).
- **Ses çalan uygulama korunmaz:** Öneride yer alan "ses çalan uygulamayı dondurmama"
  özelliği kaldırıldı (Bölüm 3.4). Arka planda müzik veya video oynatan bir uygulama
  baskı altında dondurulabilir ve sesi kesilir; kullanıcı ona döndüğünde hemen çözülür.
  Korunması gereken uygulama "asla dondurma" ile işaretlenebilir.
- **Ani, sistem genelindeki kilitlenmeler:** Bu anlarda bellekte kilitli, yüksek
  öncelikli servis bile çalışamıyor (B-M17). Politika yalnızca kilitlenme
  başlamadan önce davranabildiğinde etkili.

## 9.3 Gelecekte yapılabilecek iyileştirmeler

1. **Daha erken davranmak:** PSI'ya ek olarak `MemAvailable` eğilimiyle öngörü (I-03);
   kilitlenme başlamadan önce müdahale.
2. **zram boyutunu küçültmek** (RAM'in %50'si) ve sayfa önbelleğine etkisini ölçmek
   (orta baskıda disk takasının zram'dan iyi çıkması bu etkiye işaret ediyor).
3. **Gerçek eski donanımda** (HDD, 2–4 GB RAM) ve her yapılandırma için en az 10
   tekrarla ölçüm.
4. **Wayland/GNOME desteği**, kademe 3 (kullanıcıya sorarak kapatma), zram writeback.
5. 2027 TEKNOFEST Pardus yarışmasına aday olarak geliştirmeyi sürdürmek.
