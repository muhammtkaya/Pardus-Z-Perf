# 4. Teknik Yaklaşım

> **Taslak.** Kaynaklar: `src/zperfd/*.h`, [README](../../README.md),
> [ipc-protocol.md](../ipc-protocol.md).

## 4.1 Dil ve araç seçimleri

| Bileşen | Dil / araç | Gerekçe |
|---|---|---|
| Servis `zperfd` | **C11** (gcc, make) | Root yetkisiyle çekirdek arayüzlerine (sysfs, procfs, cgroupfs) doğrudan erişim; düşük bellek ayak izi (RSS 1,7–1,9 MB); ek C kütüphanesi gerektirmez. |
| Odak ajanı `zperf-agent` | **Python 3 + libwnck (PyGObject)** | Odaktaki pencereyi ve PID'i almak için libwnck en doğrudan yol; ajan kullanıcı oturumunda, yetkisiz çalışır. |
| Arayüz `zperf-gui` | **Python 3 + GTK 3** | Pardus'un masaüstü yığınıyla uyumlu; hızlı geliştirme. |
| Kurulum/test betikleri | **Bash** | Yalnızca kurulum ve ölçüm betiklerinde. |

Kodun tamamı **GPL-3.0-or-later** ile yayımlanmıştır; kullanılan kütüphanelerin
lisanslarıyla (LGPL, GPL-2.0+) uyumludur.

## 4.2 Kullanılan çekirdek arayüzleri

Proje, İşletim Sistemleri dersinin konularını doğrudan çekirdek arayüzleri üzerinden
uygular:

- **PSI (Pressure Stall Information)** — `/proc/pressure/memory`: bellek baskısını
  `some`/`full avg10` olarak okur; düşük eşikli bir tetikleyici yazıp `poll()`/`epoll`
  ile bekler, böylece baskı başladığı anda uyanır (sürekli yoklama yok).
- **zram** — `/sys/class/zram-control/hot_add`, `comp_algorithm`, `disksize` +
  `mkswap`/`swapon`: RAM içinde sıkıştırılmış takas aygıtı kurar.
- **cgroup v2** — `/sys/fs/cgroup/.../cgroup.freeze` (dondurma/çözme),
  `memory.reclaim` (sayfaları zram'e itme), `memory.current` (bellek okuma),
  `cgroup.procs` (süreç taşıma).
- **Süreç izleme** — `/proc` taranarak süreç ağacının taşınması; `/proc/<pid>/status`
  ile sahiplik (uid) denetimi.

## 4.3 Olay döngüsü ve eşzamanlılık

Servis tek thread'li, olay güdümlü bir `epoll` döngüsüdür; dört tür kaynağı birlikte bekler:
- **PSI tetikleyicisi:** baskı başlayınca uyandırır → `avg10` okunur, kademe hesaplanır.
- **`signalfd`:** `SIGINT`/`SIGTERM` ile temiz kapanış.
- **`timerfd`:** periyodik durum (her 5 sn) ve bakım işleri (periyodik çözme).
- **Unix soketi:** istemci bağlantıları ve komutları.

Tek thread tasarımı, çekirdek arayüzlerine yapılan yazımların sırasını basitleştirir;
getirdiği kısıtlar (donmuş cgroup'a senkron reclaim yazımının bloke olabilmesi) için
alınan önlemler Bölüm 6'da anlatılır.

## 4.4 IPC ve yetkilendirme

Bileşenler `/run/zperf.sock` Unix alan soketi üzerinden **satır tabanlı JSON** ile
konuşur (ayrıntı: [ipc-protocol.md](../ipc-protocol.md)). Soket `0666` izinle açılır;
yetki her bağlantı için `SO_PEERCRED` (uid/pid) ile denetlenir:

- `status`: herkes.
- `focus`: normal kullanıcı yalnızca **kendi** süreçlerinin PID'iyle (PID ≤ 1 her
  zaman reddedilir).
- Ayar komutları (`profile`, `enabled`, `never_freeze`, `thaw`): root veya polkit
  `org.pardus.zperf.manage` — etkin yerel oturuma parolasız izin.

`name` alanları cgroup dizin adına dönüştüğü için yalnızca `[A-Za-z0-9._-]` kabul
edilir (yol geçişi engeli).

## 4.5 Dağıtım

Pardus deposundaki paketlere dayanan bir **`.deb`** paketi (`debhelper`) ile kurulur;
systemd birimi, polkit eylemi, profil dosyaları, menü ve autostart kayıtları birlikte
kurulur. Kaynaktan `make && sudo make install` yolu da desteklenir.
