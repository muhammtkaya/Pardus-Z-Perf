# Demo Prova / Komut Kağıdı

Canlı demo ve çekim sırasında **terminal başında** takip edilecek, kopyala-yapıştır
komut dizisi. Anlatım metinleri ve sahne süreleri ayrı: [video_senaryosu.md](video_senaryosu.md).
Hazırlık kontrol listesi: [demo_ve_sunum.md](demo_ve_sunum.md).

> Tüm komutlar **Pardus 25 XFCE/X11 VM'inde**, **normal bir terminalden** (editörün
> gömülü terminalinden değil) çalıştırılır.

---

## 0. Uçtan uca prova (çekimden bir gün önce, bir kez)

Tüm akışı otomatik testle doğrula; `SONUC: GECTI` görülmeli:
```sh
make && sudo systemctl stop zperfd && sudo tests/load/pressure-e2e.sh; sudo systemctl start zperfd
```
Çıktı `pressure-sonuc/` altında kalır → canlı demo bozulursa yedek kanıt.

---

## 1. Ön hazırlık (her çekim gününde, bir kez)

```sh
# (a) Güncel ikiliyle çalış — bayat build/ tuzağına düşme
make && sudo make install && sudo systemctl restart zperfd

# (b) Terminali kalıcı koru (yoksa demo ortasında terminal donar)
sudo systemctl edit zperfd      # [Service] / Environment=ZPERF_PROTECT=xfce4-terminal
sudo systemctl restart zperfd

# (c) Servis ve zram sağlıklı mı?
systemctl is-active zperfd                      # -> active
cat /proc/swaps | grep zram                     # -> zram0 satırı
sudo journalctl -u zperfd -b --no-pager | grep -E "mlockall|zram hazir|Aktif profil"
```
Sonra **oturumu kapatıp aç** (ajan temiz başlasın) ve doğrula:
```sh
pgrep -af agent/main.py                         # -> bir satır
```
VM'de **`video-oncesi`** anlık görüntüsü al; her deneme bundan başlar.

---

## 2. Pencere düzeni

| Konum | Pencere |
|---|---|
| Sol, büyük | Firefox (yerel video, sesi açık) |
| Sağ üst | `zperf-gui` (menü → Pardus Z-Performans) |
| Sağ alt, sekme 1 | `sudo journalctl -fu zperfd` |
| Sağ alt, sekme 2 | Komut girişi (bu kağıt) |
| Arkada | LibreOffice Writer, Mousepad |

---

## 3. Canlı demo komutları (sırayla)

### 3.1 Gruplama (Sahne 4)
LibreOffice Writer aç → birkaç satır yaz (**KAYDETME**) → Mousepad aç, tıkla →
Firefox'ta videoyu başlat. Sonra:
```sh
ls /sys/fs/cgroup/user.slice/user-$(id -u).slice/zperf/
sudo journalctl -u zperfd -n 20 --no-pager | grep "Yonetime alindi"
```
Arayüzde profili **Akıllı Tahta** yap (şifre sorulmaz — etkin oturum).
> Prova sırasında gerçek grup adlarını not al (`app-libreoffice-writer`, `app-firefox-esr` gibi).

### 3.2 Baskı → sıkıştır → dondur (Sahne 5) — ana sahne
Odağı **Firefox'ta (video) bırak**, sekme 1'de canlı günlük açık. Baskıyı başlat:
```sh
sudo systemd-run --scope -p MemoryHigh=400M -p MemorySwapMax=infinity \
  stress-ng --vm 2 --vm-bytes 1G --vm-keep --timeout 120s
```
**İzle (yapma, sadece göster):**
- Arayüz: baskı yüzdesi ve kademe yükselir.
- Günlük: `>> BASKI OLAYI` → `Kademe 2: <ad> sikistirildi ve donduruldu`.
- Masaüstü bildirimi gelir; arayüzde o uygulama **Donuk**.
- **Video akmaya devam eder** (ön plan korunur).

### 3.3 Geri dönüş + Çöz (Sahne 6)
- Görev çubuğundan **LibreOffice'e tıkla** → anında yanıt verir, metin yerinde.
  Günlük: `Odak: <ad> cozuldu`.
- Arka planda donan başka bir uygulama için arayüzde **Çöz**'e bas.
  Günlük: `Elle cozuldu: ... (60 sn yeniden dondurulmayacak)`.

### 3.4 Sağlamlık (Sahne 7)
Bir uygulama **donukken** (gerekirse 3.2'yi tekrar başlat):

**(a) Arayüzü baskı altında kapat — servis ayakta kalır.**
`zperf-gui` penceresini kapat; günlükte çökme/yeniden başlama **olmaması** gerekir:
```sh
systemctl is-active zperfd                      # -> active (hâlâ aynı süreç)
systemctl show -p NRestarts --value zperfd      # -> prova başındaki sayıyla aynı
```
> Not: Olay yayını (dondu/çözüldü) tam baskı anında kapanmış bir arayüze yazılırsa
> eskiden servis SIGPIPE ile düşerdi; `signal(SIGPIPE, SIG_IGN)` ile artık güvenli
> (bkz. `main.c` `harden_self`).

**(b) Servis çökse bile donmuş uygulama kalmaz.**
```sh
sudo kill -9 $(systemctl show -p MainPID --value zperfd)
sudo journalctl -u zperfd -n 15 --no-pager | grep -E "cleanup|temizlendi|Started"
systemctl is-active zperfd                       # -> 2 sn sonra tekrar active
```
Arayüzde uygulamanın çözüldüğünü göster.

---

## 4. Denemeler arası sıfırlama

```sh
# Kalan baskıyı/scope'u durdur
systemctl stop "run-*.scope" 2>/dev/null; pkill -f stress-ng
# Donmuş uygulama kaldıysa servisi tazele (kapanışta hepsini çözer)
sudo systemctl restart zperfd
```
Bozulursa VM'de **`video-oncesi`** anlık görüntüsüne dön.

---

## 5. Bir şey ters giderse

| Sorun | Çözüm |
|---|---|
| Kademe 2'ye çıkmıyor | Profil **Akıllı Tahta** mı? `--vm-bytes 1G` → `1500M` dene. |
| Beklenenden başka uygulama donuyor | Normal: kurban o an **en çok belleği** tutan. Anlatımı ona göre söyle. |
| Terminal donuyor | `ZPERF_PROTECT` ayarlı değil (bölüm 1-b). Anlık görüntüye dön. |
| VM dakikalarca kilitleniyor | Baskı fazla; `--vm-bytes` düşür, kaydı durdur, anlık görüntüye dön. |
| Canlı demo tümden bozuldu | Bölüm 0'daki `pressure-e2e.sh` çıktısına / önceden çekilmiş videoya geç. |
