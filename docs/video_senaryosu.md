# Demo Videosu: Çekim Senaryosu

Hedef süre **9–9,5 dakika** (şart: 8–10 dk). Aşama 2 şartları: yazılım çalışırken
gösterilmeli (yalnız slayt değil), gerçek bir kullanım senaryosu üzerinden anlatılmalı,
temel işlevler ve katkı görülmeli.

Her sahne ayrı kaydedilir, sonra birleştirilir. Böylece bir sahne bozulursa yalnız o
yeniden çekilir. Konuşma metinleri öneridir; kendi cümlelerinizle söyleyin, ama
**rakamları değiştirmeyin** (kaynakları en altta).

## 1. Çekimden önce (bir kez)

### Ortam (VirtualBox sanal makinesi)
> Video, başka bir bilgisayarda **VirtualBox sanal makinesinde** çekilecek. VM'i ölçüm
> koşullarına yakın kurun: **2 GB RAM**. Böylece baskı gerçekçi olur; yine de RAM'i
> tümden doldurmayın — baskıyı **scope yöntemiyle** üretin (bkz. bölüm 3), aksi halde
> VM masaüstü kilitlenir ve kayıt bozulur. Denemeler arası `video-oncesi` **anlık
> görüntüsüne** dönün.

- [ ] **VirtualBox VM:** Pardus 25.2 XFCE/**X11** oturumu (giriş ekranında dişliden X11 seçin;
  Wayland desteklenmez). Bellek: Ayarlar → Sistem → Anakart → **2048 MB**. CPU: 1–2 çekirdek
  (eski donanımı taklit için "Execution Cap" düşürülebilir ama akıcı kayıt için %100 bırakın).
- [ ] **Guest Additions** kurulu (akıcı ekran, otomatik çözünürlük 1920×1080 ya da 1600×900) ve
  **paylaşılan pano çift yönlü** (komutları host'tan VM'e yapıştırmak için; alternatif: komutları
  VM içinde bir metin dosyasına koyun).
- [ ] Güncel sürüm kurulu (`main` ≥ `f230ba9`): `systemctl is-active zperfd` → `active`.
- [ ] Terminal kalıcı olarak korunur. Yoksa terminal donar ve demo durur:
  ```sh
  sudo systemctl edit zperfd
  ```
  Açılan dosyaya yazıp kaydedin, sonra yeniden başlatın:
  ```ini
  [Service]
  Environment=ZPERF_PROTECT=xfce4-terminal
  ```
  ```sh
  sudo systemctl restart zperfd
  ```
- [ ] Oturumu kapatıp açın (ajan temiz başlasın). `pgrep -af agent/main.py` bir satır gösterir.
- [ ] Firefox'ta oynatılacak video hazır: internet gerektirmeyen yerel bir dosya daha
  güvenli (ör. `~/Videolar/ders.mp4`, Firefox'a sürükleyin). Sesi açık olsun.
- [ ] LibreOffice Writer'da yazılacak kısa metin aklınızda olsun
  (ör. "2. Dönem Sınavı – Soru 1: ...").
- [ ] Masaüstünde gereksiz pencere yok; bildirimler açık (dondurma bildirimi görünsün).
- [ ] **Anlık görüntü alın:** `video-oncesi` (VirtualBox → Anlık Görüntüler → Al). Her deneme
  bundan başlar. (Anlık görüntü kullanmadıysanız denemeler arası [demo_prova.md](demo_prova.md)
  bölüm 4 ile sıfırlayın.)

### Kayıt
- OBS Studio, ana bilgisayarda; kaynak: sanal makine penceresi. 1080p, 30 fps, mikrofon
  ayrı iz. Sanal makine takılsa bile kayıt sürer.
- Terminal yazı tipi büyük (Ctrl + `+` birkaç kez), koyu tema; komutlar okunabilsin.
- Komutları kayıttan önce bir metin dosyasına yazın, kopyala-yapıştır yapın; yazım hatası
  ve bekleme olmasın.

### Pencere düzeni (sahne 4–7)
| Konum | Pencere |
|---|---|
| Sol, büyük | Firefox (video) |
| Sağ üst | Denetim arayüzü (`zperf-gui`) |
| Sağ alt | Terminal, iki sekme: (1) `sudo journalctl -fu zperfd`, (2) komutlar |
| Arkada | LibreOffice Writer, Mousepad |

## 2. Sahneler

| # | Süre | Sahne | Anlatan |
|---|---|---|---|
| 1 | 0:00–0:45 | Problem | Melih |
| 2 | 0:45–1:45 | Çözüm ve mimari | Furkan |
| 3 | 1:45–2:30 | Kurulum ve servis | Melih |
| 4 | 2:30–3:15 | Uygulamaların gruplanması | Furkan |
| 5 | 3:15–5:45 | Ana senaryo: baskı | Melih anlatır, Furkan günlüğü açıklar |
| 6 | 5:45–6:45 | Geri dönüş ve "Çöz" | Furkan |
| 7 | 6:45–7:45 | Güvenlik ve sağlamlık | Melih |
| 8 | 7:45–8:45 | Ölçüm sonuçları | Melih |
| 9 | 8:45–9:30 | Kısıtlar ve kapanış | Furkan |

### Sahne 1 — Problem (0:00–0:45)
**Ekranda:** Başlık kartı (proje adı, iki isim ve numara, BİL461), ardından Şekil 4
(`docs/rapor/sekil/sekil4_agir_baski.png`), "A" çubuğu vurgulu.

**Anlatım:**
> Okullardaki etkileşimli tahtalar ve kurumlardaki eski bilgisayarlar çoğu zaman 2–4 GB
> RAM'le çalışıyor. Birkaç uygulama ve tarayıcı sekmesi açılınca bellek doluyor, çekirdek
> sayfaları yavaş diske taşıyor ve sistem çökmeden dakikalarca donuyor. Kendi
> ölçümlerimizde, Pardus'un varsayılan yapılandırmasıyla ağır yük altında ön plandaki
> uygulama tek seferde ortalama 4,5 dakika yanıt vermedi. Kullanıcının yapabildiği tek
> şey cihazı kapatıp açmak; kaydedilmemiş iş kayboluyor.

### Sahne 2 — Çözüm ve mimari (0:45–1:45)
**Ekranda:** Şekil 1 (mimari). Söz edilen kutuyu imleçle gösterin.

**Anlatım:**
> Pardus Z-Performans, çekirdeğin üç mekanizmasını tek bir politika altında birleştiriyor.
> PSI ile bellek baskısını ölçüyoruz; baskı başladığı anda servis uyanıyor. zram ile
> takası RAM içinde sıkıştırıyoruz. cgroup v2 ile her uygulamayı kendi grubuna alıp
> belleğini geri kazandırabiliyor ve onu dondurabiliyoruz.
> Mevcut araçlar ya yalnızca zram'i açıyor ya da bellek dolunca bir süreci öldürüyor.
> Biz hiçbir uygulamayı kapatmıyoruz: kullanıcının o an kullanmadığı uygulamayı önce
> sıkıştırıyor, gerekirse donduruyoruz; kullanıcı ona döndüğünde hemen çözüyoruz.
> Bileşenler: C ile yazılmış root servis `zperfd`, odaktaki pencereyi bildiren Python
> ajanı ve GTK denetim arayüzü. Aralarında yetkisi denetlenen bir Unix soketi var.

### Sahne 3 — Kurulum ve servis (1:45–2:30)
**Ekranda:** Terminal (sekme 2). Komutlar sırayla:
```sh
dpkg -l zperf | tail -1
systemctl status zperfd --no-pager | head -5
cat /proc/swaps
sudo journalctl -u zperfd -b --no-pager | grep -E "mlockall|zram hazir|Aktif profil"
```
Sonra menü → **Pardus Z-Performans** ile arayüzü açın.

**Anlatım:**
> Proje bir `.deb` paketi olarak kuruluyor; servis açılışta kendiliğinden başlıyor.
> Servis RAM boyutunda, lz4 ile sıkıştırılan bir zram takası kurdu; öncelik 100 olduğu
> için diskteki takastan önce kullanılıyor. Servis kendini de koruyor: belleğini kilitliyor,
> önceliğini yükseltiyor ve OOM öldürücüsüne karşı işaretliyor. Odak ajanı oturum
> açılınca kendiliğinden başlıyor; arayüz menüde.

### Sahne 4 — Uygulamaların gruplanması (2:30–3:15)
**Ekranda:** LibreOffice Writer'ı açın, birkaç satır yazın (**kaydetmeyin**). Mousepad'i
açıp tıklayın. Firefox'ta videoyu başlatın. Arayüzde liste dolar. Terminalde:
```sh
ls /sys/fs/cgroup/user.slice/user-$(id -u).slice/zperf/
sudo journalctl -u zperfd -n 20 --no-pager | grep "Yonetime alindi"
```
Arayüzde profili **Akıllı Tahta** yapın; şifre sorulmadığını gösterin.

Not: Grup adları pencerenin sınıf adından gelir; Pardus'ta `app-libreoffice-writer`,
`app-firefox-esr` gibi görünebilir. Prova sırasında gerçek adları not edin ve anlatımda
onları söyleyin; aşağıdaki günlük satırları da bu adlarla düşer.

**Anlatım:**
> Ajan her odak değişikliğini servise bildiriyor. Servis her uygulamayı ilk odakta,
> kullanıcının kendi dilimi altında ayrı bir cgroup'a alıyor: `app-libreoffice`,
> `app-mousepad`, `app-firefox`. Uygulamayı erken gruplamak önemli; cgroup v2'de taşınan
> sürecin eski sayfaları yeni gruba geçmiyor. Kullanıcının kendi diliminde kalmak da
> önemli; ilk denememizde kök düzeye taşıdığımız uygulamalar oturumdan kopuyor ve
> polkit yetkileri bozuluyordu. Profili değiştirdim; etkin oturumdaki kullanıcıya polkit
> şifresiz izin veriyor.

### Sahne 5 — Ana senaryo: baskı (3:15–5:45)
**Hazırlık:** Odak Firefox'ta, video oynuyor. Sekme 1'de `sudo journalctl -fu zperfd` açık.

**Ekranda:** Terminal sekme 2'de baskıyı başlatın, **hemen Firefox'a tıklayın**:
```sh
sudo systemd-run --scope -p MemoryHigh=400M -p MemorySwapMax=infinity stress-ng --vm 2 --vm-bytes 1G --vm-keep --timeout 120s
```
Sonra yalnızca izleyin: arayüzde baskı ve kademe yükselir; günlükte `>> BASKI OLAYI` ve
`Kademe 2: libreoffice sikistirildi ve donduruldu` satırları düşer; masaüstü bildirimi
gelir; arayüzde LibreOffice "donuk" olur. Video akmaya devam eder.

**Anlatım (Melih):**
> Şimdi gerçek bir bellek baskısı üretiyorum: stress-ng iki gigabayt ayırmaya çalışıyor.
> Masaüstünü tamamen kilitlememek için onu belleği sınırlı bir systemd scope'unda
> çalıştırıyoruz; oluşan baskı yine de bütün sisteme yansıyor.
> Arayüzde baskının yükseldiğini görüyorsunuz. Birinci kademede servis, odakta olmayan
> uygulamaların soğuk sayfalarını zram'e itiyor. Baskı sürünce ikinci kademeye geçiyor.

**Anlatım (Furkan, günlük üzerinden):**
> Günlükte "BASKI OLAYI" satırları PSI tetikleyicisinden geliyor. Kademe 2'de servis,
> odakta olmayan uygulamalar arasından o an en çok belleği tutanı seçti: LibreOffice.
> Önce canlıyken sıkıştırdı, sonra dondurdu. Sıra önemli: donmuş bir gruba geri kazanım
> yazmak çekirdekte takılıp servisi kilitleyebiliyordu. Odaktaki video ve korunan
> terminal dondurulmuyor; video akmaya devam ediyor.

### Sahne 6 — Geri dönüş ve "Çöz" (5:45–6:45)
**Ekranda:**
1. Görev çubuğundan LibreOffice'e tıklayın. Uygulama hemen yanıt verir; yazdığınız metin
   yerinde. Günlükte `Odak: libreoffice cozuldu`.
2. Baskı sürüyorsa bir süre sonra artık arka plandaki Firefox (ya da Mousepad) donabilir.
   Arayüzde onun satırındaki **Çöz**'e basın. Günlükte
   `Elle cozuldu: ... (60 sn yeniden dondurulmayacak)`.
3. stress-ng 120 sn sonunda biter; arayüzde kademe 0'a iner.

**Anlatım:**
> LibreOffice'e geri döndüm: servis odak bildirimini aldığı anda uygulamayı çözdü.
> Pardus'ta ölçtüğümüz çözme süresi 0 ile 4 milisaniye arası. Yazdığım metin yerinde;
> hiçbir uygulama kapatılmadı.
> Baskı sürdüğü için şimdi arka planda kalan Firefox donmuş olabilir. Kullanıcı
> arayüzdeki "Çöz" düğmesiyle onu elle çözebilir; elle çözülen uygulama 60 saniye
> boyunca yeniden dondurulmuyor. Bu süreyi, testte düğmenin baskı altında bir saniye
> içinde etkisiz kaldığını görünce ekledik.

### Sahne 7 — Güvenlik ve sağlamlık (6:45–7:45)

**7a — Arayüzü baskı altında kapat (servis ayakta kalır).**
Baskı sürerken (bir uygulama donmuşken) sağ üstteki `zperf-gui` penceresini kapatın.
Terminalde:
```sh
systemctl is-active zperfd                       # -> active (aynı süreç)
systemctl show -p NRestarts --value zperfd       # -> değişmez
```

**Anlatım (Furkan):**
> Koruma, arayüz açık olsun olmasın çalışır. Burada tam baskı altında, bir uygulama
> donmuşken denetim arayüzünü kapatıyorum. Servis tam o anda "donduruldu" bildirimini
> yayınlarken karşı taraf kapanırsa, eskiden servisin kendisi SIGPIPE sinyaliyle
> ölebilirdi; bunu yakaladık ve servisi bu sinyale karşı bağışık yaptık. Gördüğünüz gibi
> servis aynı süreç olarak çalışmaya devam ediyor, yeniden başlama sayısı değişmedi.

**7b — Servis çökse bile donmuş uygulama kalmaz.**
Bir uygulama donukken (gerekirse baskıyı yeniden başlatın):
```sh
sudo kill -9 $(systemctl show -p MainPID --value zperfd)
sudo journalctl -u zperfd -n 15 --no-pager | grep -E "cleanup|Started|temizlendi"
systemctl is-active zperfd
```
Arayüzde uygulamanın çözüldüğünü gösterin.

**Anlatım (Melih):**
> Servis çökse bile donmuş uygulama kalmamalı. Servisi `kill -9` ile öldürüyorum: systemd,
> `ExecStopPost` ile `zperfd --cleanup` çalıştırdı ve donmuş uygulama aynı saniyede
> çözüldü; ardından servis kendiliğinden yeniden başladı.
> Soket herkese açık ama her bağlantının kimliği çekirdekten alınıyor: kullanıcı yalnızca
> kendi süreçleri için odak bildirebiliyor, ayar değiştirmek polkit izni istiyor.

### Sahne 8 — Ölçüm sonuçları (7:45–8:45)
**Ekranda:** Şekil 3, ardından Şekil 4 ve Şekil 5 (`docs/rapor/sekil/`).

**Anlatım:**
> Mekanizmayı otomatik bir uçtan uca testle doğruladık: arka plandaki A sıkıştırılıp
> donduruldu, odaktaki B hiç dondurulmadı, kapanışta sistem temiz kaldı. (Şekil 3)
> Kullanıcıya etkisini ölçmek için 2 GB RAM'li, CPU'su ve diski eski donanım gibi
> kısıtlanmış bir sanal makinede dört senaryoyu karşılaştırdık: zram yok, yalnız zram,
> ve iki profilimizle zperfd. Ölçüt, ön plandaki uygulamanın toplam takılma süresi.
> Ağır baskıda zperfd toplam takılmayı yalnız zram'a göre yaklaşık yarıya indirdi:
> Dengeli profilde yüzde 49, Akıllı Tahta'da yüzde 45. Altı zperfd çalıştırmasının hepsi
> üç "yalnız zram" çalıştırmasından iyiydi. (Şekil 4)
> Orta baskıda ise ölçülebilir bir fayda görmedik; bunu raporda olduğu gibi verdik ve
> nedenini teşhis ettik. (Şekil 5) 35 geçerli çalıştırmanın hiçbirinde süreç öldürülmedi.

### Sahne 9 — Kısıtlar ve kapanış (8:45–9:30)
**Ekranda:** README "Bilinen kısıtlar" bölümü; sonra kapanış kartı.

**Anlatım:**
> Kısıtlarımız: yalnızca XFCE ve X11 destekleniyor; tarayıcılar sekme bazında değil, tek
> uygulama olarak yönetiliyor; ses çalan bir arka plan uygulaması da dondurulabiliyor.
> Ölçümlerde, sistemin her yerde birden kilitlendiği anlarda servisin de çalışamadığını
> gördük; politika ancak kilitlenme başlamadan davranabildiğinde etkili.
> Gelecekte boş bellek eğilimine bakarak daha erken davranmayı ve gerçek eski donanımda,
> daha çok tekrarla ölçmeyi planlıyoruz. Dinlediğiniz için teşekkürler.

## 3. Test senaryoları (VirtualBox, 2 GB)

Video, ölçümlerdekine yakın bir **VirtualBox VM'inde** (Pardus 25, **2 GB RAM**) çekilecek.
Düşük RAM baskıyı gerçekçi yapar; ama canlı çekimde baskıyı **tüm RAM'i doldurarak**
üretmeyin — VM masaüstü dakikalarca kilitlenir, OOM devreye girebilir ve kayıt bozulur.
Bunun yerine test betiklerinin de kullandığı yöntemi kullanın:

**Baskıyı bellek-sınırlı bir systemd scope'unda üret.** `stress-ng`'yi `MemoryHigh` ile
sınırlı geçici bir scope içinde çalıştırınca stall o scope'ta oluşur ama **sistem geneli
PSI'ye (`/proc/pressure/memory`) yansır** ve zperfd'yi uyandırır. Böylece masaüstü yanıt
verir durumda kalırken (terminal `ZPERF_PROTECT` ile korunur) mekanizma net görünür ve
deneme **tekrarlanabilir** olur.

> Not: "zperfd olmasa sistem dakikalarca donardı" baseline'ını canlı yeniden üretmeye
> çalışmayın (VM'i kilitler). Onu ölçüm figürüyle gösteriyoruz (Şekil 4, Sahne 8). Videoda
> canlı gösterilen şey **mekanizmanın gerçek uygulamalar üzerinde çalışması**: arka plandaki
> uygulama donuyor, ön plan korunuyor, odağa dönünce anında çözülüyor.

Çekimde üç test senaryosu kullanılır. Tam, kopyala-yapıştır komut dizisi:
[demo_prova.md](demo_prova.md).

### Senaryo 1 — Otomatik uçtan uca test (çekimden önce, yedek kanıt)
Scope yöntemiyle çalışır; `SONUC: GECTI` beklenir.
```sh
make && sudo systemctl stop zperfd && sudo tests/load/pressure-e2e.sh; sudo systemctl start zperfd
```
Çıktı `pressure-sonuc/` altında (timeline.csv, events.log). Canlı demo bozulursa bu loga
veya önceden çekilmiş kayda geçilir. (Sahne 8'de bu testin Şekil 3'ü gösterilir.)

### Senaryo 2 — Canlı etkileşimli baskı (ana sahne, Sahne 5)
Gerçek uygulamalarla (Firefox'ta video + LibreOffice + Mousepad). Baskıyı scope ile üretin:
```sh
sudo systemd-run --scope -p MemoryHigh=400M -p MemorySwapMax=infinity \
  stress-ng --vm 2 --vm-bytes 1G --vm-keep --timeout 120s
```
`MemoryHigh` baskının şiddetini belirler. 2 GB'lık VM'de `400M` çoğunlukla kademe 2'ye
çıkarır; çıkmaz/arka plandaki uygulama donmazsa `MemoryHigh`'ı düşürün (400M → 300M → 250M)
ya da `--vm-bytes`'ı artırın. En kolay kademe 2, eşikleri en düşük olan **Akıllı Tahta**
profiliyle görülür. Provada bu VM için çalışan değeri bulup not edin, anlık görüntüyü ona
göre alın.

### Senaryo 3 — Sağlamlık (Sahne 7)
- Arayüzü **baskı altında kapat** → servis ayakta kalır (`NRestarts` değişmez; SIGPIPE'a bağışık).
- `kill -9` → `ExecStopPost` kalan grupları çözer, servis ~2 sn'de geri gelir.

**Ölçüm (A–E) senaryoları canlı çekilmez:** Bunlar ayrı, kısıtlı bir ölçüm VM'inde (2 GB,
CPU/disk sınırlı) sabit `--mem-mb` yüküyle yapıldı (`tests/measure/run.sh`). Sonuçları
Sahne 8'de figür olarak gösterin, çekim sırasında yeniden koşturmayın.

### Hazırlık (VM'de bir kez)
Güncel ikiliyle çalış, terminali `ZPERF_PROTECT` ile koru, servis + ajan çalışıyor olsun —
adım adım: [demo_prova.md](demo_prova.md) bölüm 1.

## 4. Bir şey ters giderse

| Sorun | Çözüm |
|---|---|
| Kademe 2'ye çıkılmıyor, hiçbir uygulama donmuyor | Profilin Akıllı Tahta olduğunu kontrol edin; `--vm-bytes 1G` yerine `1500M` deneyin. |
| LibreOffice yerine başka bir uygulama donuyor | Normal: kurban o an en çok belleği tutan. Anlatımı o uygulamaya göre söyleyin ya da LibreOffice'te daha büyük bir belge açın. |
| Terminal donuyor | `ZPERF_PROTECT` ayarı yapılmamış (bölüm 1). Anlık görüntüye dönüp ayarlayın. |
| Video takılıyor | Sanal makinenin CPU sınırını kaldırın; videoyu yerel dosyadan oynatın. |
| Sanal makine dakikalarca kilitleniyor | Baskı fazla; `--vm-bytes`'ı düşürün. Kaydı durdurup anlık görüntüye dönün. |
| Bildirim gelmiyor | `gir1.2-notify-0.7` kurulu mu bakın; bildirimsiz de çekilebilir, arayüz ve günlük yeter. |

## 5. Kurgu ve yükleme
- Sahneleri birleştirin; beklemeleri hızlandırın (ör. baskının yükselmesi 2× hız), ama
  hızlandırılan yerde ekrana "2×" yazın.
- Rakam söylenen yerlerde rakamı ekrana da yazın (279 sn, %49, 0–4 ms).
- Toplam süre 8:00–10:00 arasında olmalı.
- YouTube'a **liste dışı** yükleyin; bağlantıyı çıkış yapılmış bir tarayıcıda deneyin.
- `VIDEO_LINK.txt`:
  ```
  Pardus Z-Performans: Demo Videosu (9 dk 30 sn)
  https://youtu.be/...
  ```

## 6. Rakamların kaynakları
| Rakam | Kaynak |
|---|---|
| En uzun takılma ~4,5 dk (279 sn), varsayılan yapılandırma | [olcum_plani.md](olcum_plani.md) §8, A senaryosu |
| Toplam takılma −%49 (C), −%45 (D); 6/6 C/D < 3/3 B | olcum_plani.md §8, §12; rapor Tablo 4 |
| Orta baskıda fayda yok | olcum_plani.md §9; rapor 7.4 |
| 35 geçerli çalıştırma, OOM 0 | olcum_plani.md §12 |
| Çözme süresi 0–4 ms | [bulgular.md](bulgular.md) B-M20 (K8 testi) |
| Elle çözmede 60 sn koruma | `policy.c` `MANUAL_THAW_GRACE_MS`; B-M20 |
| Kill -9 sonrası aynı saniyede temizlik | bulgular.md B-M18; I-01 |
