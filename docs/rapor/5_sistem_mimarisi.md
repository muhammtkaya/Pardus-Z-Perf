# 5. Sistem Mimarisi

> **Taslak.** Kaynaklar: `src/zperfd/main.c`, `cgroup.h`,
> [ipc-protocol.md](../ipc-protocol.md). Şekiller [teknik_rapor_plani.md](../teknik_rapor_plani.md) §2'de.

## 5.1 Bileşenler

Sistem üç süreçten oluşur:

- **`zperfd` (C, root, systemd servisi):** Çekirdek arayüzlerine erişen çekirdek
  bileşen. Alt modülleri: `psi` (baskı izleme), `zram` (aygıt kurulumu/sökme),
  `cgroup` (taşıma, dondurma, reclaim), `policy` (kademe kararları, kurban seçimi),
  `applist` (yönetilen uygulama kaydı, LRU), `profile` (çalışma zamanı ayarları),
  `audio` (ses çalan uygulamayı atlama), `ipc` (soket sunucusu).
- **`zperf-agent` (Python, kullanıcı oturumu):** libwnck ile odaktaki pencereyi ve
  PID'i izler, her odak değişimini servise bildirir; servisten gelen dondurma/çözme
  olaylarını masaüstü bildirimine çevirir. Oturum açılışında otomatik başlar.
- **`zperf-gui` (Python + GTK 3, kullanıcı oturumu):** Bellek baskısını ve kademeyi,
  yönetilen uygulamaları gösterir; profil seçimi, aç/kapat, "asla dondurma" ve "Çöz"
  işlemlerini sunar.

**Şekil 1** bileşenleri ve çekirdek arayüzlerini gösterir (Aşama 1 önerisindeki
mimari şema `main` dalına göre güncellenerek). [Şekil 1: draw.io ile çizilecek.]

## 5.2 Bileşenler arası ilişki

```
Kullanıcı oturumu (normal kullanıcı)
  zperf-gui (durum, profiller)        zperf-agent (odaktaki pencere, libwnck)
        │                                   │
        └──────── /run/zperf.sock (satır JSON, SO_PEERCRED + polkit) ────────┘
                                   │
  zperfd (C, root, systemd)
   PSI izleyici · Politika motoru · cgroup yöneticisi · zram yapılandırıcı
        │                 │                │                  │
  Linux çekirdeği
   /proc/pressure/memory   /sys/fs/cgroup/.../ (freeze, reclaim)   /sys/block/zram0
```

İstemciler ve servis **aynı bağlantıdan** hem komut gönderir hem servisin ittiği
olayları (`frozen`/`thawed`) okur; bu yüzden istemci satır satır okumalı ve durum
yanıtını olay satırlarından ayırmalıdır (`ZperfClient.get_status`).

## 5.3 Uygulamaların gruplanması (Şekil 2)

XFCE / X11 oturumunda tüm uygulamalar başlangıçta oturumun tek cgroup'unda
(`session-N.scope`) çalışır. Tek bir uygulamayı dondurabilmek için servis, odak
bilgisinden gelen PID'in süreç ağacını **kullanıcının kendi dilimi altındaki** bir
alt ağaca (`user.slice/user-<uid>.slice/zperf/app-<ad>`) taşır.

Bu yerleşim, geliştirme sırasında bir bulgunun (B-M11) sonucudur: cgroup yolu yalnızca
kaynak denetimi değil, **oturum ve kimlik bilgisi** de taşır. Uygulamalar kök düzeydeki
bir dilime taşındığında logind/polkit oturumu bulamıyor, ayar komutları reddediliyordu.
Çözüm, uygulamaları kullanıcının kendi dilimi altında yönetmek ve bırakırken eski
yerlerine geri koymaktır.

Çok süreçli uygulamalar (tarayıcılar) tek birim olarak ele alınır; sekme bazında
yönetim kapsam dışıdır. Servis kapanırken veya çökerken donmuş uygulama kalmaması için
çıkışta tüm cgroup'lar çözülür; systemd, `ExecStopPost` ile `zperfd --cleanup`'ı
çalıştırarak `SIGKILL`/çökme durumunda da temizliği garanti eder.

[Şekil 2: `systemd-cgls` ekran görüntüsü veya çizim — PR #1 öncesi kök düzey hata ve
sonrası düzeltilmiş yerleşim.]
