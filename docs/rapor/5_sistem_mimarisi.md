# 5. Sistem Mimarisi

## 5.1 Bileşenler

Sistem üç süreçten oluşur:

- **`zperfd` (C, root, systemd servisi):** Çekirdek arayüzlerine erişen çekirdek
  bileşen. Alt modülleri: `psi` (baskı izleme), `zram` (aygıt kurulumu/sökme),
  `cgroup` (taşıma, dondurma, reclaim), `policy` (kademe kararları, kurban seçimi),
  `applist` (yönetilen uygulama kaydı, LRU), `profile` (çalışma zamanı ayarları),
  `ipc` (soket sunucusu).
- **`zperf-agent` (Python, kullanıcı oturumu):** libwnck ile odaktaki pencereyi ve
  PID'i izler, her odak değişimini servise bildirir; servisten gelen dondurma/çözme
  olaylarını masaüstü bildirimine çevirir. Oturum açılışında otomatik başlar.
- **`zperf-gui` (Python + GTK 3, kullanıcı oturumu):** Bellek baskısını ve kademeyi,
  yönetilen uygulamaları gösterir; profil seçimi, aç/kapat, "asla dondurma" ve "Çöz"
  işlemlerini sunar.

**Şekil 1** bileşenleri ve çekirdek arayüzlerini gösterir (Aşama 1 önerisindeki
mimari şema `main` dalına göre güncellenmiştir). Şema kaynağı Mermaid olarak
[`sekil/sekil1_mimari.mmd`](sekil/sekil1_mimari.mmd) dosyasındadır; rapora eklemek için
<https://mermaid.live> veya draw.io'da açılıp `sekil1_mimari.png` olarak dışa aktarılır.

<!-- Raporda bu kod bloğu yerine render edilmiş sekil1_mimari.png konur. -->
```mermaid
flowchart TB
  subgraph US["Kullanıcı oturumu (normal kullanıcı, XFCE/X11)"]
    direction LR
    GUI["zperf-gui (Python, GTK 3)<br/>durum · profil · aç/kapat · Çöz"]
    AGENT["zperf-agent (Python, libwnck)<br/>odaktaki pencere + PID<br/>dondu/çözüldü bildirimi"]
  end
  SOCK["/run/zperf.sock<br/>tek satır JSON (SOCK_STREAM)<br/>yetki: SO_PEERCRED + polkit"]
  subgraph SVC["zperfd (C, root, systemd servisi)"]
    LOOP["epoll olay döngüsü (tek thread)"]
    subgraph SRC["Olay kaynakları"]
      direction LR
      PSIT["PSI tetikleyici"]
      SIG["signalfd<br/>SIGINT/SIGTERM"]
      TMR["timerfd<br/>5 sn durum + bakım"]
      SKT["Unix soketi (ipc)"]
    end
    subgraph MOD["Modüller"]
      direction LR
      POL["policy<br/>kademe + kurban seçimi"]
      CG["cgroup<br/>taşıma/freeze/reclaim"]
      ZR["zram<br/>aygıt kurulum/sökme"]
      PSIM["psi"]
      AL["applist (LRU)"]
      PR["profile"]
    end
  end
  subgraph KRN["Linux çekirdeği"]
    direction LR
    KPSI["/proc/pressure/memory"]
    KCG["/sys/fs/cgroup/...<br/>cgroup.freeze · memory.reclaim<br/>memory.current · cgroup.procs"]
    KZR["/sys/block/zram0<br/>/sys/class/zram-control"]
    KPROC["/proc/[pid]/..."]
  end
  GUI -->|komut / olay| SOCK
  AGENT -->|focus bildirimi| SOCK
  SOCK --> SKT
  SKT --> LOOP
  PSIT --> LOOP
  SIG --> LOOP
  TMR --> LOOP
  LOOP --> POL
  POL --> CG
  POL --> AL
  POL --> PR
  LOOP --> ZR
  PSIM --> PSIT
  PSIM --> KPSI
  CG --> KCG
  CG --> KPROC
  ZR --> KZR
```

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

<!-- Şekil 2: İki parça. (a) "Sonra/doğru" yerleşim: K4 adım 4'te çekilen
     sekil/sekil2_cgroup_sonra.png (systemd-cgls). (b) "Önce/hatalı" kök düzey
     zperf.slice yerleşimi (B-M11; artık üretilemez): basit bir ağaç çizimiyle
     gösterilecek. İkisi yan yana konur. -->
**Şekil 2**, uygulamanın cgroup yerleşimini B-M11 düzeltmesinden önce (kök düzeyde
`zperf.slice`, oturumdan kopuk) ve sonra (`user-<uid>.slice/zperf/app-<ad>`, oturum
içinde) karşılaştırır. "Sonra" durumu canlı `systemd-cgls` çıktısıdır (K4);
"önce" durumu B-M11 ile düzeldiği için çizimle gösterilir.
