# 5. Sistem Mimarisi

## 5.1 Bileşenler

Sistem üç süreçten oluşur:

- **`zperfd` (C, root, systemd servisi):** Çekirdek arayüzlerine erişen çekirdek
  bileşen. Alt modülleri: `psi` (baskı izleme), `zram` (aygıt kurulumu/sökme),
  `cgroup` (taşıma, dondurma, reclaim), `policy` (kademe kararları, kurban seçimi),
  `applist` (yönetilen uygulama kaydı), `profile` (çalışma zamanı ayarları),
  `ipc` (soket sunucusu).
- **`zperf-agent` (Python, kullanıcı oturumu):** libwnck ile odaktaki pencereyi ve
  PID'i izler, her odak değişimini servise bildirir; servisten gelen dondurma/çözme
  olaylarını masaüstü bildirimine çevirir. Oturum açılışında otomatik başlar.
- **`zperf-gui` (Python + GTK 3, kullanıcı oturumu):** Bellek baskısını ve kademeyi,
  yönetilen uygulamaları gösterir; profil seçimi, aç/kapat, "asla dondurma" ve "Çöz"
  işlemlerini sunar.

**Şekil 1** bileşenleri ve eriştikleri çekirdek arayüzlerini gösterir.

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
      AL["applist"]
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

**Şekil 1.** Sistem mimarisi. Kullanıcı oturumundaki ajan ve arayüz, tek satırlık
JSON ile Unix soketi üzerinden root servise bağlanır; servis tek thread'li bir `epoll`
döngüsüyle PSI, sinyal, zamanlayıcı ve soket olaylarını birlikte bekler ve çekirdek
arayüzlerine (cgroup, zram, /proc) erişir.

## 5.2 Bileşenler arası ilişki

İstemciler (ajan ve arayüz) ile servis **aynı bağlantıdan** hem komut gönderir hem
servisin ittiği olayları (`frozen`/`thawed`) okur. Odak ajanı odak değişimlerini,
arayüz ise kullanıcı komutlarını (profil, aç/kapat, "asla dondurma", "Çöz") gönderir;
servis durum ve olay yanıtlarını geri yazar.

## 5.3 Uygulamaların gruplanması

XFCE / X11 oturumunda tüm uygulamalar başlangıçta oturumun tek cgroup'unda çalışır.
Tek bir uygulamayı ayrı ölçüp dondurabilmek için servis, odak bilgisinden gelen
sürecin ağacını **kullanıcının kendi dilimi altındaki** bir gruba
(`user.slice/user-<uid>.slice/zperf/app-<ad>`) taşır; uygulama bırakılırken eski
oturum grubuna geri konur. Bu yerleşimin önemi Bölüm 6.2'de anlatılmıştır: cgroup
yolu oturum ve kimlik bilgisi de taşıdığı için, uygulamalar kullanıcının kendi dilimi
dışına taşınmamalıdır.

Çok süreçli uygulamalar (tarayıcılar) tek birim olarak ele alınır; sekme bazında
yönetim kapsam dışıdır. **Şekil 2**, uygulamanın cgroup yerleşimini ilk (hatalı,
oturumdan kopuk) tasarımla düzeltilmiş hâlini karşılaştırır.

![Şekil 2](sekil/sekil2_cgroup.png)

**Şekil 2.** Uygulamaların cgroup yerleşimi. (a) İlk tasarımda uygulamalar kök
düzeydeki bir dilime taşınıyor ve kullanıcının oturumundan kopuyordu. (b) Düzeltmeden
sonra uygulamalar kullanıcının kendi dilimi altında (`user-1000.slice/zperf/app-<ad>`)
yönetiliyor; masaüstü süreçleri, panel eklentileri ve odak ajanı oturumun kendi
grubunda (`session-N.scope`) kalıyor. (b), ölçüm makinesinde alınan canlı
`systemd-cgls` çıktısıdır; kısaltılan yerler "…" ile belirtilmiştir.

## 5.4 Arka planda çalışma (yaşam döngüsü)

Sistem, kullanıcının elle bir şey açmasını veya baskı anında müdahale etmesini
gerektirmez; her üç bileşen de kendiliğinden, farklı zamanlarda başlar:

- **`zperfd`**, bilgisayar her açıldığında (systemd servisi, `multi-user.target`),
  oturum açılmadan önce root olarak başlar; zram'i kurar ve PSI'yi sürekli izler.
- **`zperf-agent`**, kullanıcı oturum açtığında (masaüstü autostart kaydı) penceresiz
  başlar ve odaktaki uygulamayı servise bildirir.
- **`zperf-gui`** yalnızca kullanıcı menüden açarsa çalışır; izleme ve ayar içindir.
  Koruma, arayüz hiç açılmasa da işler.

Çalışma zamanında akış tümüyle otomatiktir: servis arka planda baskıyı izlerken ajan
odağı güncel tutar; baskı yükselince servis kademe 1 ve 2'yi uygular ve odaktaki
uygulamayı korur; kullanıcı donmuş bir uygulamaya döndüğünde ajan yeni odağı bildirir
ve servis onu anında çözer. Servis çökerse systemd onu yeniden başlatır
(`Restart=on-failure`); kapanışta kalan donmuş uygulamalar çözülür ve süreçler eski
oturum gruplarına geri konur. Kurulumda servisi açılışta başlatmak tek seferlik bir
işlemdir (`sudo systemctl enable --now zperfd`); sonrasında her yeniden başlatmada
otomatik gelir.
