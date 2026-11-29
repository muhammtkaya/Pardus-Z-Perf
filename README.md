# Pardus Z-Performans

Düşük RAM'li Pardus cihazlarında bellek baskısına uyarlanan bellek yöneticisi.
Linux çekirdeğinin üç mekanizmasını (zram, PSI, cgroup v2) tek bir politika
altında birleştirir: sistem baskı altına girdiğinde kullanıcının o an
kullanmadığı uygulamaların belleğini zram'e sıkıştırır, gerekirse bunları
dondurur; kullanıcı uygulamaya döndüğünde çözer. Hiçbir uygulamayı kapatmaz.

BİL461 İşletim Sistemleri dersi projesi.
- Muhammed Furkan Kaya (231101014)
- Melih Türker (231101023)

Lisans: GPL-3.0-or-later.

## İçindekiler
1. [Gereksinimler](#gereksinimler)
2. [Kurulum](#kurulum)
3. [Çalıştırma](#çalıştırma)
4. [Kullanım](#kullanım)
5. [Örnek kullanım ve test senaryosu](#örnek-kullanım-ve-test-senaryosu)
6. [Testler ve ölçümler](#testler-ve-ölçümler)
7. [Kaldırma](#kaldırma)
8. [Bilinen kısıtlar](#bilinen-kısıtlar)
9. [Bağımlılıklar ve lisanslar](#bağımlılıklar-ve-lisanslar)
10. [Proje yapısı ve belgeler](#proje-yapısı-ve-belgeler)

## Gereksinimler

### Hedef sistem
| | |
|---|---|
| İşletim sistemi | **Pardus 25 XFCE**; Pardus 25.2 üzerinde test edildi |
| Çekirdek | Linux 6.12 (Pardus 25 varsayılanı). Gerekenler: PSI (`/proc/pressure/memory`), cgroup v2, `memory.reclaim` (Linux ≥ 5.19), zram modülü |
| Masaüstü | XFCE, **X11** oturumu. Odak takibi libwnck ile yapılır; Wayland desteklenmez. |
| Donanım | x86_64; en az 2 GB RAM (proje düşük RAM'li cihazlar için) |
| Yetki | Kurulum ve servis için `sudo` |

Sisteminizin uygun olduğunu kontrol edin:
```sh
grep VERSION_ID /etc/os-release     # "25.x"
uname -r                            # 6.12...
echo $XDG_SESSION_TYPE              # x11
ls /proc/pressure/memory            # dosya var
stat -fc %T /sys/fs/cgroup          # cgroup2fs
```

### Gerekli yazılım ve kütüphaneler
| Amaç | Paketler |
|---|---|
| Derleme | `build-essential` (gcc, make) |
| Çalışma (paketin bağımlılıkları) | `python3`, `python3-gi`, `python3-gi-cairo`, `gir1.2-gtk-3.0`, `gir1.2-wnck-3.0`, `polkitd`, `kmod`, `util-linux` |
| Önerilen | `gir1.2-notify-0.7` (masaüstü bildirimleri), `pipewire-bin` veya `pulseaudio-utils` (ses çalan uygulamayı dondurmama) |
| Testler ve ölçüm | `stress-ng`, `python3-matplotlib` |
| Paket üretimi | `debhelper` |

Hepsi Pardus 25 deposunda bulunur. Servis ek bir C kütüphanesi gerektirmez.

## Kurulum
Depoyu indirin ve klasöre girin:
```sh
git clone https://github.com/muhammtkaya/Pardus-Z-Perf.git
cd Pardus-Z-Perf
```

### Yol A: `.deb` paketi (önerilen)
Önce derleme araçlarını kurun:
```sh
sudo apt install -y build-essential debhelper
```
Paketi üretin; paket bir üst klasöre yazılır:
```sh
ln -sfn packaging/debian debian && dpkg-buildpackage -us -uc -b && rm debian
```
Paketi kurun:
```sh
sudo apt install ../zperf_0.1.0_amd64.deb
```
Servisi açılışta başlayacak şekilde etkinleştirin ve hemen başlatın:
```sh
sudo systemctl enable --now zperfd
```
Ardından **oturumu kapatıp açın**: odak ajanı (`zperf-agent`) oturum açılışında kendiliğinden başlar.

### Yol B: Kaynaktan
Bağımlılıkları kurun:
```sh
sudo apt install -y build-essential python3-gi python3-gi-cairo gir1.2-gtk-3.0 gir1.2-wnck-3.0 gir1.2-notify-0.7
```
Derleyip kurun:
```sh
make && sudo make install
```
Servisi etkinleştirip başlatın:
```sh
sudo systemctl daemon-reload && sudo systemctl enable --now zperfd
```
Ardından oturumu kapatıp açın.

`make install` şunları kurar:
- `/usr/sbin/zperfd` ve systemd birimi,
- polkit eylemi (`org.pardus.zperf.manage`),
- arayüzün menü kaydı ve ajanın autostart kaydı,
- profil dosyaları (`/etc/zperf/profiles/`),
- ajan ve arayüz (`/usr/share/zperf`) ile `zperf-agent` ve `zperf-gui` komutları.

## Çalıştırma
| Ne | Komut |
|---|---|
| Servisin durumu | `systemctl status zperfd` |
| Servis günlüğü (canlı) | `journalctl -u zperfd -f` |
| zram takası | `swapon --show` |
| Denetim arayüzü | Menü → **Pardus Z-Performans**, ya da `zperf-gui` |
| Odak ajanı (elle) | `zperf-agent` (normalde oturumla otomatik başlar) |

### Geliştirme kipi (kurmadan)
Derleyin:
```sh
make
```
Servis çekirdek arayüzlerine eriştiği için **root** gerektirir:
```sh
sudo ./build/zperfd --debug
```
Ayrı terminallerde, **normal kullanıcı** olarak ajan ve arayüz:
```sh
python3 src/agent/main.py
```
```sh
PYTHONPATH=src/agent python3 src/gui/main.py
```
Profil ve aç/kapat komutları polkit ister. Kurulum yapmadıysanız polkit eylemini elle kopyalayın:
```sh
sudo cp polkit/org.pardus.zperf.policy /usr/share/polkit-1/actions/
```

Servisin beklenen davranışı:
- Açılışta bir zram takas aygıtı kurulur (`/proc/swaps` içinde görünür).
- Her 5 saniyede bir `some`/`full` baskı yüzdeleri günlüğe yazılır.
- Baskı yükseldiğinde `>> BASKI OLAYI: kademe N` satırları düşer.
- `Ctrl+C` (SIGINT) ile kapanınca tüm uygulamalar çözülür ve kendi oturum cgroup'larına geri konur; zram aygıtı sökülür.

Servis seçenekleri:

| Seçenek | Açıklama | Varsayılan |
|---|---|---|
| `--algorithm <ad>` | zram sıkıştırma algoritması (lz4, zstd…) | `lz4` |
| `--ram-percent <n>` | zram boyutu = RAM'in %n'i | `100` |
| `--swap-prio <n>` | zram takas önceliği | `100` |
| `--no-zram` | zram kurmadan yalnızca PSI izle | — |
| `--debug` | ayrıntılı günlük | — |

Ortam değişkeni `ZPERF_PROTECT="ad1 ad2"`: Bu adlardaki uygulamalar hiçbir zaman dondurulmaz. Örnek kullanım: testi sürdüren terminali veya editörü korumak.

## Kullanım
**Nasıl çalışır:**
1. **Gruplama:** Ajan, odaktaki pencereyi servise bildirir. Servis her uygulamayı ilk odakta kendi cgroup'una alır (`user-<uid>.slice/zperf/app-<ad>`).
2. **Kademe 1:** Bellek baskısı (PSI) yükselince odakta olmayan uygulamaların soğuk sayfaları zram'e sıkıştırılır.
3. **Kademe 2:** Baskı sürerse odakta olmayan bir uygulama önce sıkıştırılır, sonra dondurulur. Odaktaki uygulamaya, "asla dondurma" olarak işaretlenenlere ve ses çalanlara dokunulmaz.
4. **Geri dönüş:** Donmuş uygulamaya tıkladığınızda veya Alt+Tab ile geçtiğinizde hemen çözülür. Uzun süre donuk kalan uygulama da profildeki süre dolunca periyodik olarak çözülür.

**Profiller** (`/etc/zperf/profiles/*.conf`, arayüzden seçilir):

| Profil | Kademe 1 | Kademe 2 | Reclaim adımı (K1/K2) | En uzun donukluk |
|---|---|---|---|---|
| Dengeli (varsayılan) | some ≥ %10 | some ≥ %25 veya full ≥ %5 | 32 / 128 MB | 45 sn |
| Akıllı Tahta | some ≥ %7 | some ≥ %18 veya full ≥ %4 | 64 / 192 MB | 30 sn |
| Ofis | some ≥ %15 | some ≥ %35 veya full ≥ %8 | 16 / 96 MB | 90 sn |

**Denetim arayüzü:**
- bellek baskısı ve kademe,
- yönetilen uygulamalar ve durumları,
- profil seçimi,
- politikayı açma/kapatma,
- uygulama başına "asla dondurma".

Ayar değişiklikleri polkit ister; masaüstündeki etkin oturuma şifresiz izin verilir.

## Örnek kullanım ve test senaryosu

### 1. Otomatik uçtan uca test
Proje klasöründe çalıştırın:
```sh
make && sudo tests/load/pressure-e2e.sh
```
- **Ne yapar:**
  - Servisi başlatır.
  - İki "uygulama" (A ve B, 300'er MB) yönetime alır; odak B'dedir.
  - stress-ng'yi bellek sınırlı bir systemd scope'unda çalıştırır; bu yöntem masaüstünü kilitlemeden gerçek baskı üretir.
- **Beklenen:**
  - Odaktaki B'ye hiç dokunulmaz.
  - A kademe 2'de sıkıştırılıp dondurulur.
  - Servis kapanınca donmuş grup, zram ve soket kalmaz.
  - En sonda `SONUC: GECTI` yazar. Çıktılar `pressure-sonuc/` klasörüne yazılır.

### 2. Elle senaryo (2 GB RAM'li bir makine veya sanal makine)
1. Servis ve ajan çalışırken arayüzü açın, profili **Akıllı Tahta** yapın.
2. LibreOffice Writer'da bir belge açıp birkaç satır yazın (kaydetmeyin). Mousepad'i ve Firefox'u açıp her birine bir kez tıklayın (ajan onları yönetime alır). Son olarak Firefox'ta bir video oynatın ve onu ön planda bırakın.
3. Bellek baskısı oluşturun:
   ```sh
   sudo systemd-run --scope -p MemoryHigh=400M -p MemorySwapMax=infinity stress-ng --vm 2 --vm-bytes 2G --vm-keep --timeout 60s
   ```
4. **Gözleyin:**
   - Arayüzde kademe yükselir.
   - Arka plandaki uygulamaların belleği azalır, biri "donuk" olur.
   - Video akmaya devam eder.
   - `journalctl -u zperfd -f` çıktısında `sikistirildi ve donduruldu` satırı görünür.
5. **Geri dönün:** LibreOffice'e geçin. Uygulama çözülür ve yazdığınız metin yerindedir.

## Testler ve ölçümler
Root gerektirmeyen birim testleri (psi, applist, ipc, cgroup yol ayrıştırma):
```sh
tests/run-unit-tests.sh
```
Gerçek cgroup v2 gerektiren testlerle birlikte (cgroup, policy):
```sh
sudo tests/run-unit-tests.sh
```
Ajan istemcisi ve yeniden bağlanma (sahte servisle):
```sh
tests/test_agent_reconnect.py
```
Uçtan uca test (yukarıda):
```sh
sudo tests/load/pressure-e2e.sh
```

Karşılaştırmalı ölçüm için örnek bir çalıştırma; senaryolar şunlar:
- **A:** zram yok,
- **B:** yalnız zram,
- **C:** zperfd, Dengeli,
- **D:** zperfd, Akıllı Tahta.

```sh
sudo tests/measure/run.sh C --duration 120 --mem-mb 1800
```
Ardından analiz:
```sh
tests/analysis/analyze.py --out rapor/ tests/measure/data/*/
```
Ölçüm yöntemi ve Aşama 1 önerisiyle eşleştirme: [docs/olcum_plani.md](docs/olcum_plani.md).

## Kaldırma
Paketle kurulduysa:
```sh
sudo apt remove zperf
```
Kaynaktan (`make install`) kurulduysa önce servisi durdurun:
```sh
sudo systemctl disable --now zperfd
```
Sonra kurulan dosyaları silin:
```sh
sudo rm -rf /usr/sbin/zperfd /lib/systemd/system/zperfd.service \
  /usr/share/polkit-1/actions/org.pardus.zperf.policy \
  /usr/share/applications/zperf-gui.desktop /etc/xdg/autostart/zperf-agent.desktop \
  /usr/share/zperf /usr/bin/zperf-agent /usr/bin/zperf-gui /etc/zperf
```
Son olarak systemd'yi yenileyin:
```sh
sudo systemctl daemon-reload
```
Servis durunca zram takası sökülür ve tüm uygulamalar çözülür.

## Bilinen kısıtlar
- **Masaüstü:** Yalnızca **XFCE / X11** desteklenir. Odak libwnck ile alınır; Wayland ve GNOME desteklenmez.
- **PID vermeyen pencereler:** libwnck'in PID bildirmediği pencereler yönetilmez (`docs/bulgular.md` B-M09).
- **Tarayıcılar:** Tek uygulama olarak yönetilir; sekme bazında yönetim yoktur.
- **Ajandan önce açılan uygulamalar:** Ajan başlamadan önce açılmış bir uygulamanın o ana kadar ayırdığı bellek, cgroup v2'nin bellek sahipliği kuralı yüzünden geri kazanımın kapsamı dışında kalır (B-M05). Dondurma yine çalışır.
- **Ses algılama:** Ses çalan uygulamayı dondurmama özelliği (`pactl`) PipeWire ile henüz doğrulanmadı.
- **Servis çökerse:** Servis `SIGKILL` ile sonlanırsa donmuş uygulamalar, systemd servisi yeniden başlatıp servis açılışta kalan grupları çözene kadar donuk kalır (birkaç saniye).
- **Ölçümler:** Sanal makinede (2 GB RAM, sınırlı CPU ve disk) yapılmıştır.

## Bağımlılıklar ve lisanslar
Projenin kodu **GPL-3.0-or-later** lisanslıdır.

| Bileşen | Kullanım | Lisans |
|---|---|---|
| GTK 3 | Denetim arayüzü | LGPL-2.0+ / LGPL-2.1+ |
| PyGObject | Python'dan GTK ve libwnck | LGPL-2.1+ |
| libwnck 3 | Odaktaki pencere | LGPL-2.0+ |
| polkit (`pkcheck`) | Ayar komutlarının yetkilendirilmesi | LGPL-2.0+ |
| util-linux (`mkswap`, `swapon`) | zram takası | GPL-2.0+ |
| stress-ng | Yalnızca testlerde yük | GPL-2.0+ |
| kmod, pycairo, libnotify, matplotlib | Modül yükleme, çizim, bildirim, ölçüm grafikleri | Doğrulanacak |

Tasarımda fikir kaynağı olarak yararlanılan ama kodu kullanılmayan projeler: Meta senpai/TMO, Android lmkd.

## Proje yapısı ve belgeler
| Yol | İçerik |
|---|---|
| `src/zperfd/` | Servis (C): olay döngüsü, PSI, zram, cgroup, politika, profiller, IPC |
| `src/agent/` | Odak ajanı (Python, libwnck) |
| `src/gui/` | Denetim arayüzü (Python, GTK 3) |
| `config/profiles/` | Profil dosyaları |
| `systemd/`, `polkit/`, `data/`, `packaging/` | Kurulum dosyaları |
| `tests/` | Birim, uçtan uca ve ölçüm araçları |
| [CHECKLIST.md](CHECKLIST.md) | Ayrıntılı geliştirme durumu |
| [docs/bulgular.md](docs/bulgular.md) | Geliştirme ve testte karşılaşılan problemler |
| [docs/ipc-protocol.md](docs/ipc-protocol.md) | Servis ↔ ajan/arayüz protokolü |
| [docs/asama2_plani.md](docs/asama2_plani.md) | Aşama 2 teslim planı |
