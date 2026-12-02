# 6. Gerçekleştirim

## 6.1 Baskının sınıflandırılması

Servis, `/proc/pressure/memory` dosyasına düşük eşikli bir PSI tetikleyicisi yazıp
`epoll` ile bekler. Baskı tetikleyiciyi aşınca uyanır, `avg10` değerlerini okur ve
profildeki eşiklere göre kademe belirler (0: normal, 1: proaktif sıkıştırma, 2:
dondur ve sıkıştır).

**Karşılaşılan problem (B-M04).** PSI tetikleyici eşiği, pencere süresinin en fazla
~%10'u olabilir; daha yükseği `EINVAL` verir. Bu yüzden "avg10 ≥ %25" gibi yüksek bir
kademe **doğrudan bir tetikleyici olarak ifade edilemez.** Çözüm: düşük eşikli bir
"uyandırma" tetikleyicisi kurulur; servis uyanınca `avg10` okunup kademe hesaplanır.

## 6.2 Politika motoru

- **Kademe 1:** Odakta olmayan uygulamaların cgroup'larına küçük adımlarla
  `memory.reclaim` yazılır; çekirdek LRU listelerinden soğuk sayfaları seçip zram'e
  taşır. senpai'nin sunucularda uyguladığı yaklaşımın masaüstü uyarlamasıdır.
- **Kademe 2:** En uygun kurban seçilir; **önce canlıyken sıkıştırılır, sonra
  dondurulur.** Odaktaki uygulama ve "asla dondurma" işaretliler atlanır.
- **Çözme:** Kullanıcı bir uygulamaya döndüğünde (odak bildirimi) uygulama hemen
  çözülür. Uzun süre donuk kalan uygulama, profildeki süre dolunca ve baskı kademe
  2'nin altına inince periyodik olarak çözülür. Arayüzdeki "Çöz" düğmesiyle elle
  çözülen uygulama 60 sn boyunca yeniden kurban seçilmez.

**Periyodik çözmenin ertelenmesi (B-M16).** İlk sürümde periyodik çözme baskıdan
bağımsızdı. Ölçümlerde ağır baskı altında servis dakikalarca çalışamadı; uyandığında
süresi çoktan dolmuş tüm donmuş uygulamaları birden çözüyor, bu da sistemi yeniden
kilitliyordu. Düzeltme: kademe 2 sürerken periyodik çözme yapılmaz, baskı düşünce
yapılır (`policy_maintenance`). Bu düzeltme toplu çözmeyi önledi, ama orta baskıdaki
ölçüm sonucunu iyileştirmedi (Bölüm 7.5).

**Elle çözme koruması (B-M20).** Elle senaryo testinde (K8), "Çöz" düğmesiyle
çözülen uygulama baskı sürdüğü için 0,1–1 sn içinde yeniden donduruluyordu; düğme
işe yaramaz görünüyordu. Düzeltme: elle çözülen uygulamaya 60 sn'lik bir koruma
süresi verilir (`grace_until_ms`); bu sürede `pick_victim` onu atlar. Pardus'ta
doğrulandı.

**Kurban seçimi (B-M07).** `pick_victim`, adaylar arasında **o an en çok bellek
kullananı** seçer; bellek (`memory.current`) her çağrıda yeniden okunur. Aday
olmayanlar: odaktaki uygulama, donmuş olanlar, "asla dondurma" işaretliler ve
`ZPERF_PROTECT` listesindekiler, elle çözüldükten sonraki 60 sn içindekiler. Odak
geçmişi (LRU) seçimde kullanılmaz; bellek eşitse yönetim listesinde önce gelen
seçilir. Öneri "en uzun süredir odaksız **ve** en çok bellek kullanan" diyordu; bu
bilinçli bir tasarım kararıdır: odak geçmişini tutmak ek durum ve zamanlayıcı
gerektirir, baskıyı en hızlı düşüren seçim ise o an en çok bellek tutan adaydır. Bu
nedenle politika basitlik lehine yalnızca `memory.current`'a göre sadeleştirildi.

## 6.3 cgroup yönetimi ve karşılaşılan problemler

**Erken gruplama gerekli (B-M05).** cgroup v2'de bir süreç taşındığında, önceden
ayırdığı sayfalar yeni cgroup'a yüklenmez; `memory.current` 0 görünür ve reclaim işe
yaramaz. Bu yüzden uygulama, belleğini ayırmadan **önce** (ilk odakta) cgroup'una
konur. Dondurma her koşulda çalışır; etkilenen yalnızca reclaim'in kapsamıdır.

**Servisin kendini dondurması (B-M01).** zperfd, odaktaki uygulamanın bir alt süreci
olarak başlatıldığında (ör. o uygulamanın terminalinden), o uygulamanın süreç ağacını
taşırken kendini de taşıyıp cgroup donunca kendini donduruyor ve tüm olay döngüsü
kilitleniyordu. Düzeltme: `cgroup_app_move_tree` artık `getpid()`'i hiçbir uygulama
cgroup'una taşımaz.

**Donmuş cgroup'a reclaim (B-M02).** Donmuş bir cgroup'a senkron `memory.reclaim`
yazmak tek thread'li olay döngüsünü bloke edebilir. Bu yüzden kademe 2'de sıra
**önce (canlıyken) sıkıştır, sonra dondur** biçimindedir; donmuş cgroup'a reclaim
yazılmaz.

**Yeniden açılan uygulama ve panel (B-M19).** Pencere yöneticisi testinde (K5)
donmuş görünen bir uygulamaya hâlâ yazılabildiği görüldü. İki neden vardı:
- Uygulama kapatılıp yeniden açılınca servis yalnızca kayıtlı PID'i güncelliyordu.
  Yeni süreç eski yerinde kalıyor, uygulamanın grubu boş kalıyordu; grubu dondurmak
  hiçbir şeyi durdurmuyordu.
- Panel menüsüne tıklamak, panel eklenti süreci (`wrapper-2.0`) bir uygulama gibi
  yönetime alınıyordu. Menüden açılan uygulamalar da onun grubunu miras alıyordu;
  panel grubu donunca bu uygulamalar da donuyordu.

Düzeltme iki taraflıdır. Servis, aynı adla yeni bir PID gelince yeni süreç ağacını
da uygulamanın grubuna taşır. Ajan ise görev çubuğunda görünmeyen pencereleri ve
masaüstü, panel, menü ve açılış ekranı tipindeki pencereleri bildirmez (`focus.py`).
Pardus'ta doğrulandı.

<!-- B-M11 taslağı: PR #1'i yapan üye (Melih) okuyup kendi cümleleriyle onaylasın. -->
**Oturum ve kimlik (B-M11).** İlk tasarımda uygulamalar kök düzeyde bir `zperf.slice`
altına taşınıyordu (Aşama 1 önerisindeki yerleşim). Pardus'ta denendiğinde, taşınan
uygulamadan gelen yetki istekleri (arayüzden profil değiştirme gibi polkit işlemleri)
reddedilmeye başladı. Neden: logind ve polkit, bir sürecin hangi oturuma ait olduğunu
cgroup yolundan belirler; `user-<uid>.slice` ağacının dışına, kök düzeydeki bir dilime
taşınan süreç etkin kullanıcı oturumundan kopuyor ve "etkin yerel oturum" sayılmıyordu.
Çözüm: uygulamalar kullanıcının kendi dilimi altında
(`user.slice/user-<uid>.slice/zperf/app-<ad>`) yönetilir; serbest bırakılırken de
taşındıkları eski oturum cgroup'una geri konur. Böylece oturum kimliği korunur ve
polkit'in etkin yerel oturuma verdiği parolasız izin çalışmaya devam eder. Düzeltme
(PR #1) önce sanal makinede `pkcheck` ile elle, sonra birim ve uçtan uca testlerle
Pardus'ta doğrulandı.

## 6.4 Profiller

Profiller; kademe eşiklerinin, reclaim adım boyutlarının, en uzun donukluk süresinin
ve (Akıllı Tahta'da) daha agresif koruma değerlerinin birer birleşimidir. Gömülü
varsayılanlar `src/zperfd/profile.c` içinde; kuruluysa `/etc/zperf/profiles/<slug>.conf`
ile geçersiz kılınır. Çalışma zamanında `profile` IPC komutuyla değiştirilir.

## 6.5 Güvenlik ve sağlamlık

- **Kendini dondurmama** (B-M01) ve test ortamını koruma: `ZPERF_PROTECT` ortam
  değişkenindeki adlar hiçbir zaman dondurulmaz (B-M10).
- **PID sahipliği:** `focus` komutu yalnızca istemcinin kendi süreçleri için kabul
  edilir; başkasının sürecini dondurtma engellenir.
- **Temiz kapanış:** Çıkışta tüm donmuş uygulamalar çözülür ve eski oturum
  cgroup'larına geri konur. `SIGKILL`/çökme için systemd `ExecStopPost` ile
  `--cleanup` çalıştırır (I-01, B-M18).
- **Açılışta temizlik:** Önceki çökmeden kalan donmuş cgroup'lar açılışta çözülür (I-02).
- **Kendini koruma:** `mlockall`, nice −10 ve `oom_score_adj` −900 ile servis baskı
  altında mümkün olduğunca ayakta kalır (earlyoom/nohang ile aynı yöntem). Ölçümde
  bu önlemler yetmedi: sistem genelindeki kilitlenmelerde servis yine dakikalarca
  çalışamadı (B-M17, Bölüm 7.5).
