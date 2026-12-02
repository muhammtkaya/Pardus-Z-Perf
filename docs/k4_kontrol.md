# K4: Temiz Pardus'ta kurulum kontrol listesi

Amaç: Projeyi hiç görmemiş biri, temiz bir Pardus 25 XFCE'de **yalnızca
README'yi izleyerek** paketi kurup çalıştırabiliyor mu? (Aşama 2 planı K4;
teslim kontrol listesindeki "temiz Pardus" maddesi.)

Kural: README'de yazmayan hiçbir şeyi yapmayın. README'de olmayan bir şey
yapmak zorunda kaldıysanız, bu bir bulgudur. En alttaki tabloya yazın.

## 0. Hazırlık
- [ ] Ölçüm sanal makinesinin şu anki durumunun anlık görüntüsünü alın (örn. `k4-oncesi`). K4 bu makinede yapılmayacak.
- [ ] Temiz bir sanal makine hazırlayın: Pardus 25.2 XFCE, 2 GB RAM, internet bağlantısı. Projeyle ilgili hiçbir şey kurulu olmasın.
- [ ] Kurulum biter bitmez anlık görüntü alın (`temiz`). Bir adım bozulursa buraya dönersiniz.
- [ ] Mümkünse README'yi projeyi bilmeyen biri izlesin (Furkan ya da bir arkadaş); siz yalnızca not alın.
- [ ] Not için: Her adımda geçen süreyi ve takıldığınız yeri yazın.

## 1. Gereksinimler (README → Gereksinimler)
README'deki beş kontrol komutunu çalıştırın.

| Komut | Beklenen | Tamam |
|---|---|---|
| `grep VERSION_ID /etc/os-release` | `25.x` | [ ] |
| `uname -r` | `6.12...` | [ ] |
| `echo $XDG_SESSION_TYPE` | `x11` | [ ] |
| `ls /proc/pressure/memory` | dosya var | [ ] |
| `stat -fc %T /sys/fs/cgroup` | `cgroup2fs` | [ ] |

- [ ] `git` kurulu mu? Değilse `git clone` adımı çalışmaz; README bunu söylemiyor. Not edin.

## 1.1 Kurulumdan önce: taban durumun kaydı (rapor Bölüm 2.1 için)
**zperf'i kurmadan önce** çalıştırın (kurulumdan sonra zperfd kendi zram'ini kurar ve
sonuç bozulur). Tek komut:
```sh
grep VERSION_ID /etc/os-release; uname -r; echo "--- swaps"; cat /proc/swaps; \
echo "--- zram modulu"; lsmod | grep -w zram || echo "yuklu degil"; \
echo "--- swappiness"; cat /proc/sys/vm/swappiness; \
echo "--- zram/oom paketleri"; dpkg -l | grep -iE "zram|earlyoom|nohang" || echo "yok"; \
echo "--- systemd-oomd"; systemctl is-active systemd-oomd; echo "--- bellek"; free -m
```
Beklenen sonuç ve rapora etkisi:

| Çıktı | Beklenen | Rapor 2.1'e etkisi | Tamam |
|---|---|---|---|
| `/proc/swaps` | yalnızca disk takası (zram yok) | "zram kapalı" doğrulanır | [ ] |
| `lsmod \| grep zram` | `yuklu degil` | aynı sonucu destekler | [ ] |
| `vm.swappiness` | `60` | "vm.swappiness=60" doğrulanır | [ ] |
| `dpkg -l` (zram/oom) | `yok` | "zram-tools elle kurulabilir" doğru kalır | [ ] |

- [ ] **Sonuç beklendiği gibi çıktıysa:** Bölüm 2.1'deki "(Pardus 25.2 üzerinde
  doğrulandı)" ifadesini "temiz Pardus 25.2 kurulumunda (K4-1.1) /proc/swaps ve
  /proc/sys/vm/swappiness üzerinden doğrulandı" diye netleştirin (dosyadaki gizli not).
- [ ] **Çıkamadıysa / farklıysa:** 2.1'de "gözlemlendi" diye yumuşatın; farkı aşağıdaki
  Bulgular tablosuna yazın.
- [ ] Bu çıktının ekran görüntüsünü/metnini saklayın (raporda kaynak olarak kullanılabilir).

## 2. Kurulum, Yol A (`.deb`)
- [ ] `git clone ...` ve `cd Pardus-Z-Perf` çalıştı.
- [ ] `sudo apt install -y build-essential debhelper` hatasız bitti.
- [ ] `ln -sfn packaging/debian debian && dpkg-buildpackage -us -uc -b && rm debian` hatasız bitti. Bir üst klasörde `zperf_0.1.0_amd64.deb` var (`ls ../*.deb`).
  - Uyarı satırları normaldir; `dpkg-buildpackage: error` gördüyseniz durun ve çıktıyı kaydedin.
- [ ] `sudo apt install ../zperf_0.1.0_amd64.deb` bağımlılıkları da kurarak bitti.
- [ ] **Kontrol:** `systemctl is-active zperfd` kurulumdan hemen sonra ne diyor? Paketleme aracı servisi kendiliğinden etkinleştirip başlatıyor olabilir. Cevabı yazın: ______
- [ ] `sudo systemctl enable --now zperfd` hatasız bitti.

## 3. Servis (README → Çalıştırma)
| Kontrol | Beklenen | Tamam |
|---|---|---|
| `systemctl status zperfd` | `active (running)` | [ ] |
| `journalctl -u zperfd -b` | `Bellek kilitlendi (mlockall).` satırı | [ ] |
| aynı günlük | 5 sn'de bir `Periyodik durum ... -> KADEME 0` | [ ] |
| `cat /proc/swaps` | `/dev/zram0`, öncelik 100 | [ ] |
| `ls /etc/zperf/profiles/` | `dengeli`, `ofis`, `akilli-tahta` profilleri | [ ] |
| `which zperfd zperf-agent zperf-gui` | sırasıyla `/usr/sbin/...`, `/usr/bin/...`, `/usr/bin/...` | [ ] |

## 4. Ajanın otomatik başlaması
- [ ] Oturumu kapatıp açın.
- [ ] `pgrep -af agent/main.py` bir süreç gösteriyor (ajan `python3 .../agent/main.py` olarak çalışır; `pgrep zperf-agent` onu bulmaz).
- [ ] Mousepad'i açın ve pencereye tıklayın. `journalctl -u zperfd -n 20` çıktısında `Yonetime alindi: mousepad` satırı var.
- [ ] Panel menüsünü açıp kapatın. Günlükte `wrapper` adlı bir uygulama **görünmüyor** (B-M19).
- [ ] `ls /sys/fs/cgroup/user.slice/user-$(id -u).slice/zperf/` çıktısında `app-mousepad` var.
- [ ] **Şekil 2 (rapor Bölüm 5.3) için ekran görüntüsü:** Mousepad yönetime alındıktan
  sonra aşağıdakini çalıştırıp çıktının ekran görüntüsünü alın — uygulamanın
  kullanıcının kendi dilimi altında (`user-<uid>.slice/zperf/app-mousepad`) durduğunu
  gösterir (doğru/"sonra" yerleşim):
  ```sh
  systemd-cgls /sys/fs/cgroup/user.slice/user-$(id -u).slice
  ```
  Görüntüyü `docs/rapor/sekil/sekil2_cgroup_sonra.png` olarak saklayın. ("Önce/hatalı"
  kök düzey `zperf.slice` yerleşimi B-M11 ile düzeldiği için canlı üretilemez; o taraf
  raporda çizimle gösterilecek.)

## 5. Menü ve arayüz
- [ ] Menüde **Pardus Z-Performans** var (Sistem kategorisi). Tıklayınca arayüz açılıyor.
- [ ] Arayüzde baskı ve kademe görünüyor; uygulama listesinde mousepad var.
- [ ] Profili **Akıllı Tahta** yapın. Şifre **sorulmuyor** (polkit, etkin oturum). Günlükte `Profil degisti: akilli-tahta` satırı var.
- [ ] Mousepad için "asla dondurma"yı işaretleyip kaldırın; günlükte `Ayar: mousepad 'asla dondurma' = 1` ve `= 0` satırları var.
- [ ] Politikayı kapatıp yeniden açın. Günlükte `Yonetim kapatildi` ve `Yonetim acildi` satırları var.

## 6. Test senaryoları (README → Örnek kullanım)
### 6.1 Elle senaryo
- [ ] `stress-ng` kurulu mu? Değilse README'deki komut çalışmaz. (Gereksinimler tablosunda yazıyor ama senaryoda kurma komutu yok.) Not edin; kurun: `sudo apt install -y stress-ng`.
- [ ] Terminal için arayüzde "asla dondurma"yı işaretleyin (README ipucu).
- [ ] README'deki 1–6. adımları izleyin.
- [ ] Günlükte `sikistirildi ve donduruldu` satırı görünüyor.
- [ ] LibreOffice'e dönünce `Odak: libreoffice cozuldu` satırı görünüyor; yazdığınız metin yerinde. (Günlükteki ad farklıysa, örn. `libreoffice-writer`, gerçek adı yazın; README'yi düzeltiriz.)
- [ ] Video bütün senaryo boyunca aktı.
- [ ] "Çöz" düğmesi: Günlükte `Elle cozuldu: ... (60 sn yeniden dondurulmayacak)` satırı görünüyor.
- [ ] **H4 kronometre ölçümü** (rapordaki boşluk için): Donmuş uygulamaya tıkladığınız andan, uygulamanın tepki verdiği (yazdığınız harfin göründüğü) ana kadar geçen süreyi üç kez ölçün: ___ , ___ , ___ sn.
- [ ] stress-ng bitince (120 sn) birkaç dakika içinde kademe 0'a döndü; donuk uygulama kalmadı.

### 6.2 Otomatik uçtan uca test
- [ ] `make && sudo tests/load/pressure-e2e.sh` çalıştırın.
- [ ] **Beklenen sorun:** Betik, kurulu servis çalışırken `zperfd zaten calisiyor; once durdurun.` deyip çıkar. README bunu söylemiyor. Gördüyseniz not edin; sonra `sudo systemctl stop zperfd` ile durdurup yeniden deneyin.
- [ ] Çıktının başında `zperf-agent test suresince duraklatildi` notu var (ajan çalışıyorsa).
- [ ] Sonunda `SONUC: GECTI` yazıyor.
- [ ] `sudo systemctl start zperfd` ile servisi yeniden başlatın.

### 6.3 Birim testleri
- [ ] `tests/run-unit-tests.sh` geçti.
- [ ] `sudo tests/run-unit-tests.sh` geçti.
- [ ] `tests/test_agent_reconnect.py` geçti.

## 7. Çökme ve yeniden başlatma
- [ ] Bir uygulama donukken `sudo kill -9 $(systemctl show -p MainPID --value zperfd)` çalıştırın.
- [ ] Günlükte `--cleanup` satırı var; uygulama aynı saniyede çözülmüş (`cat /sys/fs/cgroup/user.slice/user-$(id -u).slice/zperf/app-*/cgroup.freeze` hep `0`).
- [ ] Servis 2 sn içinde yeniden başladı (`systemctl is-active zperfd`).
- [ ] Makineyi yeniden başlatın. Servis ve ajan kendiliğinden geldi; zram kurulu.

## 8. Kaldırma (README → Kaldırma)
- [ ] `sudo apt remove zperf` hatasız bitti.
- [ ] `systemctl status zperfd` artık servisi bulamıyor ya da `inactive` diyor.
- [ ] `cat /proc/swaps` içinde zram yok.
- [ ] `ls /sys/fs/cgroup/user.slice/user-$(id -u).slice/zperf/` ya yok ya boş; donuk uygulama kalmadı.
- [ ] **Kontrol:** `ls /etc/xdg/autostart/zperf-agent.desktop /etc/zperf` hâlâ var mı? `/etc` altındaki dosyalar `apt remove` sonrası kalabilir, `apt purge` gerekebilir. Cevabı yazın: ______
- [ ] Oturumu kapatıp açın; hata penceresi çıkmıyor.

## 9. Sonuç
- [ ] Toplam kurulum süresi (klondan servis çalışana kadar): ______ dk
- [ ] Projeyi görmemiş biri README'yi izleyerek tamamlayabildi: evet / hayır
- [ ] Bulgular README'ye işlendi (PR: ______)
- [ ] `docs/asama2_plani.md` K4 ve teslim kontrol listesi güncellendi.

## Bulgular
| # | Adım | Ne oldu | Beklenen | Çıktı / ekran görüntüsü |
|---|---|---|---|---|
| 1 | | | | |
| 2 | | | | |
| 3 | | | | |

## Sonuç (2 Aralık 2026)

Ortam: VirtualBox 7.2.20, temiz Pardus 25.2 XFCE kaydından bağlantılı klon, 2 GB RAM,
2 sanal çekirdek, CPU ve disk sınırı yok; çekirdek `6.12.111+deb13-amd64`.

| Aşama | Sonuç |
|---|---|
| 1. Gereksinimler | Geçti (25.2, 6.12, x11, PSI, cgroup2fs; `git` kurulu) |
| 1.1 Taban durumu | Doğrulandı: takas yalnız `/dev/sda5`, zram modülü yok, swappiness 60, zram/OOM paketi yok, `systemd-oomd` kapalı |
| 2. `.deb` derleme ve kurulum | Geçti; paket servisi kendiliğinden etkinleştirip başlattı |
| 3. Servis | Geçti (`mlockall`, `zram hazir ... oncelik=100`, `Aktif profil: Dengeli`, periyodik durum) |
| 4. Ajan | Geçti; oturumla başladı, panel menüsü yönetime alınmadı (B-M19) |
| 5. Menü ve arayüz | Geçti; Sistem kategorisinde, profil değişikliğinde şifre sorulmadı |
| 6.1 Elle senaryo | Geçti; video aktı, bildirim geldi, metin yerinde. H4: 1,58 / 1,91 / 2,01 sn |
| 6.2 Uçtan uca test | `SONUC: GECTI` (servis durdurulduktan sonra) |
| 6.3 Birim testleri | 4/4 (kullanıcı) + 6/6 (root); ajan yeniden bağlanma PASS |
| 7. Çökme | Geçti; `kill -9` sonrası `--cleanup` aynı saniyede, servis 2 sn sonra geri geldi |
| 7. Yeniden başlatma | Ortamdan kaynaklı takılma (B-M22); başarılı açılışlarda servis ve ajan kendiliğinden geldi |
| 8. Kaldırma | Geçti; `/etc` dosyaları için `purge` gerekiyor |

**Bulgular ve yapılanlar:**

| # | Bulgu | Yapılan |
|---|---|---|
| 1 | `git` her kurulumda olmayabilir | README: `git` yoksa kurma satırı |
| 2 | Paket servisi kendiliğinden başlatıyor; `_apt` notu | README: `enable --now` yerine doğrulama, not |
| 3 | Paket `-O2`/sertleştirme olmadan derleniyor | B-M25, kısıt olarak kaydedildi |
| 4 | Normal kullanıcı `journalctl -u zperfd` okuyamıyor | README ve video senaryosu: `sudo journalctl` |
| 5 | Grup listeleme komutu cgroup dosyalarını da basıyor | README: `ls -d .../zperf/app-*` |
| 6 | LibreOffice iki adla yönetiliyor | B-M23, README kısıtı |
| 7 | Uçtan uca test kurulu servis çalışırken başlamıyor | README: önce `systemctl stop`, sonra `start` |
| 8 | Root birim testleri çalışan servise karışıyor | B-M24; README; betik düzeltmesi ayrı PR |
| 9 | Açılışta başka servis takılınca zperfd başlamıyor | B-M22; birim dosyası düzeltmesi ayrı PR |
| 10 | `apt remove` `/etc` dosyalarını bırakıyor; ajan oturum sonuna kadar sürüyor | README: `apt purge`, oturumu kapatıp açma notu |

Alınamayan: Şekil 2 için `systemd-cgls` görüntüsü (paket kaldırıldıktan sonra fark
edildi); ölçüm makinesinde alınacak.
