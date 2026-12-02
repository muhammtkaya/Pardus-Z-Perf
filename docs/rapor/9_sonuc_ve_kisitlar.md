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
