# Test, Ölçüm ve Bulgular (birleşik)

Bu dosya; önceki `bulgular.md`, `olcum_plani.md` ve `k4_kontrol.md` dosyalarının birleştirilmiş halidir. İçerik (tüm test sonuçları, tablolar ve bulgular dahil) olduğu gibi korunmuştur; yalnızca silinen dosyalara giden bağlantılar düz metne çevrilmiştir.

- [1. Bulgular ve riskler](#bulgular)
- [2. Ölçüm planı ve sonuçları](#olcum)
- [3. K4 temiz kurulum testi](#k4)


---

<a id="bulgular"></a>

## 1. Bulgular ve Riskler

Bu doküman **yaşayan bir kayıttır**: `main` dalındaki *çalışan* gerçekleştirim
sırasında ve canlı masaüstü testlerinde ortaya çıkan somut bulguları toplar.
Teknik rapordaki "Gerçekleştirim: karşılaşılan problemler" ve "Sonuç ve kısıtlar"
bölümlerinin doğrudan kaynağıdır. (`Real` dalındaki `docs/08_riskler_ve_bulgular.md`
plan/iskelet aşamasının öngörülerini tutar; buradaki bulgular ise koşan koddan
elde edildi.)

**Durum değerleri:** *Doğrulandı* (kanıtı/çalışan kod var) · *Çıkarım* (mantıkla
varılan) · *Doldurulacak* (henüz ölçülmedi).

---

### 1. Gerçekleştirimden çıkan bulgular

| Kimlik | Bulgu | Kaynak / kanıt | Durum | Projeye etkisi |
|---|---|---|---|---|
| B-M25 | **`.deb` paketi `-O2` ve sertleştirme bayrakları olmadan derleniyor.** `debian/rules`'taki `override_dh_auto_build` `make`'i çağırıyor, ama `dpkg-buildflags` değerleri Makefile'a geçmiyor; derleme satırlarında yalnız `-std=c11 -D_GNU_SOURCE` var. | K4 (2.12): `dpkg-buildpackage` çıktısı; `dwz: .debug_info section not present`. | Açık (kısıt) | Servis doğru çalışıyor (K4'ün tüm aşamaları geçti), ama paketteki ikili ölçülen (`make`, `-O2`) ikiliyle aynı değil ve sertleştirilmemiş. Kod dondurmadan sonra derlemeyi bozma riski nedeniyle bu sürümde değiştirilmedi. |
| B-M24 | **Root ile çalışan birim testleri çalışan servise karışıyor.** `test_cgroup`/`test_policy`, `cgroup_init` ve `cgroup_cleanup_all` ile `zperf/` altındaki bütün uygulama gruplarını temizliyor; kurulu servis çalışırken bunlar servisin gruplarını da siliyor. | K4 (2.12): `sudo tests/run-unit-tests.sh` çıktısında `Kalmis uygulama cgroup'u temizleniyor: .../app-xfce4-terminal` ve `Tum uygulama cgroup'lari cozuldu ve temizlendi`. | Düzeltme ayrı PR'da | Servis uygulamaları yönettiğini sanır ama grupları yoktur (servis yeniden başlayana kadar). README'de root testlerinden önce servis durdurulur; test betiği servis açıkken root testlerini atlar. |
| B-M23 | **LibreOffice iki ad altında yönetiliyor.** Uygulama adı pencere sınıfından gelir: başlangıç penceresi `soffice`, Writer penceresi `libreoffice-writer`. İkisi aynı süreç (pid 3489); ikinci ad gelince süreç yeni gruba taşınır, `app-soffice` boş kalır. | K4 (2.12): `Yonetime alindi: soffice (pid 3489)` ve `Yonetime alindi: libreoffice-writer (pid 3489)`; `Kademe 2: soffice ... donduruldu` ve `Elle cozuldu: soffice` boş grup üzerinde. | Açık (kısıt) | Arayüzde LibreOffice iki satır görünür; boş grubu dondurmak/çözmek etkisizdir. Gerçek grup (`libreoffice-writer`) doğru dondurulup çözülür. B-M19'a benzer bir pencere adı sorunu; düzeltme (ör. aynı pid'i tek ada bağlamak) kod dondurmadan sonra yapılmadı. |
| B-M22 | **zperfd, açılışta takılan başka bir servis yüzünden hiç başlamayabiliyor.** Birim dosyasında `After=multi-user.target` var: servis, açılıştaki bütün işler bitmeden başlamaz. | K4 (2.12): temiz klonda yeniden başlatmada `systemctl list-jobs`: `zperfd.service start waiting`, `multi-user.target start waiting`; `colord`, `upower`, `systemd-hostnamed` vb. dakikalarca `running`; çekirdek: `blocked for more than 120 seconds` (bağlama işlemleri). Aynı takılma `systemd.mask=zperfd.service` ile de oldu; kök neden sanal makine ortamı, zperfd değil. | Düzeltme ayrı PR'da | Kök neden zperfd değil, ama bellek baskısı tam da sistemin zorlandığı anlarda gelir; başka bir servisin takılması zperfd'yi durdurmamalı. `After=multi-user.target` kaldırılır; servis yalnız `/sys`, `/proc` ve dosya sistemlerine ihtiyaç duyar. |
| B-M21 | **Uçtan uca test (`pressure-e2e.sh`) iki yüzden yanlış sonuç verebiliyordu.** (1) Örnekleyici her örnekte ~10 süreç açıyordu; ağır baskıda 40 sn'de yalnız 2 örnek alındı, A'nın donması kaçırıldı ve `t` sütunu gerçek zamanı değil örnek sayısını gösteriyordu (B-M15'in aynısı). (2) Masaüstündeki gerçek `zperf-agent`, testin başlattığı zperfd'ye yeniden bağlanıp kendi son odağını (`xfce4-terminal`) bildirdi; servis için odaktaki uygulama artık B olmadığından **B kurban seçilip donduruldu**. Kasım'daki çalıştırmalarda ajan kurulu değildi. | 1.12 test çıktıları: 2 örnek ve `kademe 2'ye cikildi ama A donmadi` (oysa `frozen appa` olayı yayınlanmıştı); sonra `Yonetime alindi: xfce4-terminal` (2,788 sn), `Kademe 2: appb ... donduruldu` (5,142 sn). | Düzeltildi | Test düzeneği hatası; servisin politikası doğru çalıştı (odak terminaldeydi). Örnekleyici süreç açmaz, `t` gerçek süredir; A'nın donması `frozen` olayından da anlaşılır; ajan test süresince duraklatılır (SIGSTOP/SIGCONT). Ajanın süreç adı `python3 .../agent/main.py`'dir; `pgrep zperf-agent` onu bulmaz. |
| B-M01 | **Servis kendini dondurabiliyor.** `zperfd`, odaktaki uygulamanın bir alt süreci olduğunda (ör. test o uygulamanın terminalinden başlatılınca), o uygulamanın süreç ağacını cgroup'a taşırken **kendini de taşıyıp** cgroup donunca kendini dondurur ve tüm olay döngüsü (IPC/bakım/odak) kilitlenir. | Canlı test: `zperfd` `/zperf.slice/app-com-microsoft-vscode` içinde `freeze=1` bulundu | Doğrulandı | Kritik. `cgroup_app_move_tree` artık `getpid()`'i hiçbir uygulama cgroup'una taşımaz ([cgroup.c](../src/zperfd/cgroup.c)). B-07/TK-02'nin somut tezahürü. |
| B-M02 | **Donmuş cgroup'a `memory.reclaim` yazmak olay döngüsünü bloke edebilir** (tek thread'li, senkron yazım). | Canlı test: daemon reclaim yazımında takıldı | Doğrulandı | Tier-1 donmuş cgroup'a reclaim yazmaz; tier-2'de **önce canlıyken sıkıştır, sonra dondur** ([policy.c](../src/zperfd/policy.c)). |
| B-M03 | **polkit `allow_active`, kök-başlatılan GUI ile sağlanamıyor.** Hem `sudo -u` hem `systemd-run --user --scope` süreci logind `session-N.scope` dışına (user@.service/app.slice) koyar; polkit "active oturum" görmez → profil/çöz/asla-dondurma reddedilir. | Test logu: `polkit org.pardus.zperf.manage ... reddedildi` | Doğrulandı | B-05/B-11 doğrulandı. Test için `ZPERF_TRUST_UID` güven-kapısı; **üretimde** (menüden açılan GUI, gerçek oturum) `allow_active=yes` zaten çalışır. **Güncelleme (29.11):** bu varsayım eksikti; servisin yönetime aldığı bir uygulamadan (ör. terminal) açılan her şey de reddediliyordu (B-M11, PR #1 ile düzeldi). |
| B-M04 | **PSI tetikleyici eşiği, pencere süresinin en fazla ~%10'u olabilir;** daha yükseği `EINVAL` verir. Bu yüzden tetikleyici yüksek kademeyi ifade edemez. | Çekirdek kısıtı; kodda doğrulandı ([main.c](../src/zperfd/main.c) PSI kurulumu) | Doğrulandı | Çözüm: düşük eşikli bir "uyandırma" tetikleyicisi kurulur; uyanınca `avg10` okunup kademe hesaplanır. |
| B-M05 | **cgroup v2'de taşınan sürecin eski sayfaları yeni grupta hemen görünmez;** bu yüzden `memory.reclaim` en iyi, uygulama **erken (ilk odakta)** gruplanınca çalışır. Dondurma her koşulda çalışır. | Çekirdek belgesi + kod notu ([policy.c](../src/zperfd/policy.c) `policy_on_focus`) | Çıkarım (B-07) | TK-03: uygulamalar ilk görüldükleri an gruplanır. |
| B-M06 | **Geliştirme makinesinde (15 GB RAM) doğal baskı kademelere ulaşmıyor;** PSI `some/full avg10=0` kalır. | `free -h`, `/proc/pressure/memory` | Doğrulandı | Baskı yapay üretilir: `stress-ng` 400 MB'lık bir cgroup'a (`systemd-run --scope -p MemoryHigh=400M`) hapsedilir. Ölçüm için sanal makine (2 GB) şart (öneri Test düzeneği). |
| B-M07 | **Kurban seçimi "en çok bellek tüketen"e çevrildi** (güncel `memory.current`). Öneri "en uzun süredir odaksız **ve** en çok bellek kullanan" diyordu (LRU+bellek skoru). | Tasarım kararı ([policy.c](../src/zperfd/policy.c) `pick_victim`) | Doğrulandı | **Öneriden sapma** (bilinçli). Raporda gerekçelendirilmeli; istenirse LRU ikincil ölçüt olarak geri eklenebilir. |
| B-M08 | **Arayüzden odak çalma:** eylemler "o an odaktaki uygulama"ya göre yapılırsa, paneli tıklamak odağı GUI'ye alır ve yanlış uygulama hedeflenir. | Canlı test: "asla dondurma" GUI'yi koruyordu | Doğrulandı | Panel **isimle** işlem yapar; servis kendi penceresini (`zperf-gui`) yönetmez/odak saymaz ([window.py](../src/gui/zperf_gui/window.py), [policy.c](../src/zperfd/policy.c)). |
| B-M09 | **`libwnck` bazı pencereler için PID vermez** (`get_pid()==0`). | [focus.py](../src/agent/zperf_agent/focus.py) `_on_active_window_changed` | Çıkarım (R-08/B-13) | Bu pencereler yönetilmez (atlanır); raporda kısıt olarak listelenir. |
| B-M11 | **Kök düzeydeki `zperf.slice`'a taşınan uygulama oturumdan kopuyor, polkit onu reddediyor.** logind ve polkit sürecin kullanıcısını ve oturumunu cgroup yolundan çıkarır; `/zperf.slice/app-*` yolunda ikisi de yok. Ajanın yönetime aldığı terminalden açılan arayüzün ayar komutları `yetki-yok` ile reddediliyordu. Ayrıca kapanışta süreçler kök cgroup'a taşındığı için sorun servis durduktan sonra da sürüyordu. Etki yalnızca arayüzle sınırlı değil: taşınan her uygulamada polkit isteyen işlemler (USB bağlama, yönetici şifresi) bozulabilir. | Melih, 29.11, Pardus 25.2 VM. Taşınan terminal: `0::/zperf.slice/app-xfce4-terminal`; `GetSessionByPID` → "does not belong to any known session"; `pkcheck` → 1. Aynı oturumda taşınmamış xfce4-panel: `pkcheck` → 0. Elle deney: `user-1000.slice` altına taşınan Mousepad için `pkcheck` → 0, dondurma ve `memory.reclaim` çalışıyor; `session-2.scope`'a geri taşınınca yine 0. | Doğrulandı, düzeltildi (PR #1) | [cgroup.c](../src/zperfd/cgroup.c): gruplar sahibin dilimi altında (`user-<uid>.slice/zperf/app-<ad>`), bırakılırken süreçler eski cgroup'larına döner, açılışta kalanlar çözülür. Gerileme kontrolü: `tests/unit/test_cgroup_path.c`, `pressure-e2e.sh` ("A kullanıcı dilimi altında"). Raporda "karşılaşılan problemler" örneği. |
| B-M12 | **Ölçüm betiği (`tests/measure/run.sh`) yükteki süreçleri servise bildirmiyor.** Servis bir uygulamayı yalnızca odak bilgisiyle yönetime alıyor (`policy_on_focus`); `run.sh` ajan başlatmıyor ve IPC ile odak göndermiyor. Bu haliyle C ve D'de politika hiçbir uygulamayı sıkıştırmaz veya dondurmaz; ölçüm C/D ile B arasındaki politika farkını gösteremez. | Kod incelemesi: `run.sh` ve `workload.sh` içinde odak/IPC çağrısı yok (yalnızca D'de `set_profile`); `applist_add` yalnızca `policy_on_focus`'tan çağrılıyor | Doğrulandı (kod incelemesi); **düzeltildi** (PR #3) | `workload.sh --start-delay/--pid-file`: her uygulama ayrı süreç, bellek ayırmadan önce bekler. `run.sh` C/D'de bu süreçleri bildirip odağı ön plan ölçerine verir, kaç uygulamanın yönetime alındığını `meta.txt`'ye yazar. Yük dört senaryoda da aynı biçimde başlar. Bkz. olcum_plani.md. |
| B-M20 | **Arayüzdeki "Çöz" düğmesi baskı altında etkisizdi.** Elle çözülen uygulama odakta olmadığı ve en çok belleği kullandığı için bir sonraki politika adımında yeniden kurban seçiliyordu. | 29.11 K8 testi: 6 "Elle cozuldu" satırının her birinden 0,1–1 sn sonra "Kademe 2: mousepad ... donduruldu" (ör. 531,807 → 531,998). Odakla çözme ise 0–4 ms (440,180 → 440,180). | Doğrulandı, **düzeltildi** (PR #12; Pardus'ta doğrulandı: elle çözme 128,6 sn, sonraki dondurma 189,6 sn) | [policy.c](../src/zperfd/policy.c): elle çözülen uygulama 60 sn boyunca kurban seçilmez (`grace_until_ms`). |
| B-M19 | **Aynı adla açılan yeni süreç gruba taşınmıyordu; panel eklentisi uygulama sanılıyordu.** (1) Bir uygulama kapatılıp yeniden açılınca servis yalnız pid'i güncelliyordu: yeni süreç eski yerinde kalıyor, uygulamanın grubu boş kalıyor, dondurma hiçbir şeyi durdurmuyordu. (2) Panel menüsüne tıklamak, xfce4-panel eklenti sürecini (`wrapper-2.0`) yönetime alıyordu; menüden açılan uygulamalar da onun grubunu miras alıyordu. Bu grup dondurulsaydı panel eklentisi ve oradan açılan tüm uygulamalar birlikte donardı. | 29.11 K5 testi: `app-mousepad` donukken Mousepad'e yazılabildi. `app-mousepad/cgroup.procs` boş; Mousepad (pid 12403) `zperf/app-wrapper-2-0` içinde; günlükte `odak bildirimi: mousepad (pid 12403)` var ama `Yonetime alindi` yok (eski pid 11987). | Doğrulandı, **düzeltildi** (PR #11; Pardus'ta doğrulandı: `Yeni surec gruba alindi: mousepad (pid 12871)`, `wrapper-2-0` artık bildirilmiyor) | [policy.c](../src/zperfd/policy.c) `policy_on_focus`: pid değişince yeni süreç ağacı da gruba taşınır. [focus.py](../src/agent/zperf_agent/focus.py): görev çubuğunda görünmeyen ve masaüstü/panel/menü tipindeki pencereler bildirilmez. Ölçümler etkilenmez: `run.sh` her çalıştırmada servisi yeniden başlatıp yeni adlar kullanıyor. |
| B-M18 | **`systemctl kill` güvenlik ağını da öldürür.** `systemctl kill -s KILL` varsayılan olarak servisin bütün cgroup'unu hedefler. systemd `ExecStopPost` sürecini aynı cgroup'ta başlattığı için (`CLONE_INTO_CGROUP`) `--cleanup` da ilk satırını yazamadan SIGKILL ile ölüyor; temizliği 2 sn sonra yeniden başlayan servis yapıyor. | 29.11 debug günlüğü: `Forked /usr/sbin/zperfd as 12228 (via CLONE_INTO_CGROUP)` → `Control process exited, code=killed, status=9/KILL`. Ana süreç `kill -9 <MainPID>` ile öldürülünce: `--cleanup` (pid 12255) aynı saniyede iki grubu temizledi. | Doğrulandı | Gerçek çökmede (segfault, OOM, tek sürece SIGKILL) yalnız ana süreç ölür; güvenlik ağı çalışır. Test yöntemi: `kill -9 $(systemctl show -p MainPID --value zperfd)`. Sözlü sunum için iyi örnek: test aracının kendisi sonucu değiştirebilir. |
| B-M17 | **Geri kazanım (memory.reclaim) bu düzenekte zararlı olabilir; zperfd'nin tek thread'li döngüsü reclaim yazarken bloke oluyor olabilir.** B-M16 düzeltmesinden sonra da servis 5 sn'lik işini beklenenin %5–15'i kadar yapabildi; yani neden kendi sayfaları değil. Sonuçlar reclaim miktarıyla aynı sırada kötüleşiyor: A (takas diske) < B (zram) < C (reclaim 16–32/128 MB) < D (reclaim 64/192 MB). | 29.11, 1400 MB: 2. tur B 143 / C 155 / D 181 sn; düzeltme sonrası C 184 / D 262 sn toplam takılma. `periyodik` 2–6 (beklenen 32–60). M6 RSS 1,7 → 2,6 MB (mlockall etkin). **3. tur (E senaryosu):** en uzun reclaim yazımı 300 ms, 500 ms'yi aşan politika adımı yok; reclaim'siz E (231 sn) C kadar kötü (225 sn); E'de de `periyodik` 2–3. | **Çürütüldü.** Reclaim ne bloke ediyor ne de farkın nedeni. Kilitlenme sistem genelinde: bellekte kilitli, yüksek öncelikli, bekleyen çağrısı olmayan süreç bile dakikalarca çalışamıyor. | Günlüğe monoton zaman damgası; 200 ms'yi aşan reclaim yazımı ve 500 ms'yi aşan politika adımı günlüğe yazılır. `--no-reclaim` seçeneği ve **E** senaryosu (C, reclaim olmadan; yalnız dondurma). Teşhis kodu kalır (zaman damgalı günlük kalıcı olarak yararlı). |
| B-M16 | **Servis kilitlenme sırasında kendisi de çalışamıyordu; uyanınca donmuş uygulamaların hepsini birden çözüyordu.** zperfd bellekte kilitli değildi, öncelik ayarı yoktu; kod sayfaları da diskten bekleniyordu. Periyodik çözme baskıdan bağımsızdı: servis uzun bir duraklamadan dönünce süresi dolmuş tüm donmuş uygulamalar aynı anda çözülüyordu. | 29.11, iki turun 12 C/D çalıştırması: 5 sn'lik periyodik iş beklenenin yalnızca %5–60'ı kadar yapıldı (ör. 223 sn'lik çalıştırmada 44 yerine 2). Dondurulan uygulamaların neredeyse hepsi periyodik olarak çözüldü (dondur = periyodik_coz). Orta baskıda (1400 MB) C/D, B'den iyi değil. | İlk kısım doğrulandı (periyodik çözme). `mlockall` sonrası servis yine çalışamadı; asıl neden B-M17 ile araştırılıyor. | [main.c](../src/zperfd/main.c) `harden_self`: `mlockall`, nice −10, `oom_score_adj` −900. [policy.c](../src/zperfd/policy.c) `policy_maintenance(tier)`: kademe 2 sürerken çözme ertelenir. |
| B-M15 | **Ağır baskıda M1 yüzdelikleri yanıltıcı ("coordinated omission").** Ölçer uzun bir takılma sırasında tik atamaz; 5 dakikalık tek takılma tek örnek olur. En çok takılan çalıştırmalar en az örneği üretir ve p95 iyimser çıkar. | İlk tam tur (29.11, 12 çalıştırma, `--mem-mb 1800`): 120 sn'de ~2400 örnek beklenirken n = 59–769; B'de max 256–318 sn, ama p95 16–161 ms. p95'e göre C, B'den kötü (148 / 88 ms); toplam takılmaya göre %49 iyi (158 / 311 sn). | Doğrulandı | [analyze.py](../tests/analysis/analyze.py): toplam takılma (sn), >1 sn takılma sayısı, ölçüm süresi ve senaryo özeti eklendi. H1 toplam takılma ve max ile değerlendirilir; p95 ek bilgi olarak verilir. |
| B-M14 | **Etkileşim ölçeri (M1) gecikmeyi biriktiriyordu.** Bir sonraki uyanma zamanı her turda sabit aralık eklenerek hesaplanıyor, geç kalınca sıfırlanmıyordu. Tek bir uzun takılma, takvim yakalanana kadar sonraki tüm turlara ekleniyordu. Ölçüm tek tek takılmaları değil birikmiş gecikmeyi gösteriyordu. | İlk Pardus C ölçümü (29.11): ortalama 7,7 sn, p50 = 7 sn, ~1260 yerine 513 örnek. WSL'de bilinçli 2 sn duraklatma: eski ölçer 500 ms'yi aşan **30** örnek (1955, 1905, 1855...), düzeltilmiş ölçer **1** örnek (1995 ms). | Doğrulandı, **düzeltildi** (PR #3) | [interaction_prober.c](../tests/prober/interaction_prober.c): geç kalınan turdan sonra takvim şimdiye eşitlenir; her takılma bir kez sayılır. Bu düzeltmeden önce alınan M1 değerleri kullanılmaz. |
| B-M13 | **`workload.sh --apps` Firefox'u `firefox` komutuyla açıyor;** Pardus'ta Firefox `firefox-esr` olarak kurulu. Komut bulunamazsa sessizce atlanır. | Kod incelemesi ([workload.sh](../tests/load/workload.sh)) | Çıkarım (`command -v firefox` sanal makinede kontrol edilmeli) | `--apps` kipi kullanılacaksa `firefox-esr` de denenmeli. |
| B-M10 | **"Sürücü" uygulamayı korumazsan test kendini yer:** test VSCode/terminalden sürülüyorsa ve o uygulama donarsa, kontrol ortamı da donar. | Canlı test (B-M01 ile aynı kök) | Doğrulandı | `ZPERF_PROTECT` ortam değişkeni: verilen adlar asla dondurulmaz (ayrıca hiç odak çalınmaz). Testte sürücü uygulama bununla korunur. |

---

### 2. İyileştirme listesi (koda eklenen `TODO(iyilestir)`'lerle eşleşir)

| Kimlik | İyileştirme | Dosya | Gerekçe |
|---|---|---|---|
| I-01 | ~~`ExecStopPost` ile **thaw-all** güvenlik ağı + `OOMScoreAdjust=-900`~~ **Yapıldı:** `ExecStopPost=-/usr/sbin/zperfd --cleanup`, `OOMScoreAdjust=-900` (servis de `oom_score_adj`'i kendisi ayarlar, B-M16). Pardus'ta `kill -9 <MainPID>` ile doğrulandı (29.11, B-M18). | [systemd/zperfd.service](../systemd/zperfd.service) | Servis `SIGKILL`/çökme ile kapanırsa kendi cleanup'ı çalışmaz; donuk uygulama kalabilir (R-09). |
| I-02 | ~~**Açılışta thaw-all** (önceki çökmeden kalan donuk cgroup'ları çöz)~~ **Yapıldı (PR #1):** `cgroup_init` önceki çalışmadan kalan grupları çözüp süreçleri oturumlarına geri koyuyor. | [cgroup.c](../src/zperfd/cgroup.c) | Çökme sonrası temiz başlangıç. |
| I-03 | **`MemAvailable` tabanlı ek algılama** (yalnız PSI değil) | [policy.c](../src/zperfd/policy.c) | OOM'a yaklaşırken (M4) PSI geç kalabilir. |
| I-04 | Kurban seçiminde **LRU'yu ikincil ölçüt** olarak geri ekleme seçeneği | [policy.c](../src/zperfd/policy.c) | B-M07; öneriyle tam uyum isteniyorsa. |
| I-05 | ~~Ses çalan uygulamayı atlama (TK-08) doğrulaması~~ **Kaldırıldı:** ses algılama özelliği tamamen çıkarıldı (`audio.c` silindi). | — | Odaktaki dışında her uygulama dondurulabilir. |

---

### 3. Yeni bulgu ekleme şablonu
```markdown
| B-Mxx | (Ne gözlendi, tek cümle) | (log/commit/test kimliği) | Doğrulandı | (etkilenen karar/gereksinim/rapor bölümü) |
```
Her önemli bulgunun kanıtı `test-sonuc/` altında saklanır. Sözlü sunumda
"neler öğrendiniz?" sorusunun en iyi cevapları B-M01, B-M05 ve B-M11'dir (B-M11:
cgroup yolu yalnızca kaynak denetimi değil, kimlik ve oturum bilgisi de taşır).


---

<a id="olcum"></a>

## 2. Ölçüm Planı ve Sonuçları

**Karar (29.11):** Ölçümler `main`'deki araçların (`tests/measure/run.sh`, `tests/analysis/analyze.py`) tanımlarıyla yapılır. Aşama 1 önerisindeki tanımlardan farklar teknik raporda bu dokümandaki eşleştirme tablolarıyla açıklanır. Aşama 2 dokümanı, temel amaç ve özgün katkı korunduğu sürece kapsamın güncellenmesine izin veriyor.

### 1. Uygulamaların servise bildirilmesi (B-M12, düzeltildi)
**Durum:** Aşağıdaki değişiklik `workload.sh` (`--start-delay`, `--pid-file`) ve `run.sh` içinde yapıldı. Her C/D çalıştırmasından sonra `meta.txt`'de `zperfd yonetime aldi: 7 uygulama` (6 yük + ölçer) ve `kademe 2 dondurma sayisi` satırlarını kontrol edin. `UYARI: ... gecersiz` satırı çıkarsa o çalıştırma kullanılmaz.

Sorun neydi: `run.sh` yükteki süreçleri servise bildirmiyordu. Servis bir uygulamayı yalnızca odak bilgisiyle yönetime alıyor (`policy_on_focus`). Bu haliyle C ve D'de politika hiçbir uygulamaya dokunmaz ve sonuç B'den farklı çıkmaz. Raporun asıl kanıtı (politikanın etkisi) bu yüzden ortaya çıkmaz.

**Yapılan değişiklik:** C ve D'de, `pressure-e2e.sh`'deki yöntemle. Adil karşılaştırma için yük dört senaryoda da aynı biçimde (ayrı süreçler, 3 sn gecikme) başlatılır.
1. Yük başladıktan sonra `workload.sh`'nin başlattığı her "uygulama" sürecini ayrı bir adla servise odak olarak bildir (`ZperfClient.send_focus(ad, pid)`). Bu süreçler yönetime alınır ve kendi cgroup'larına taşınır.
2. En son odağı ön plan ölçerine (`interaction_prober`, örneğin "onplan" adıyla) ver. Yük süreçleri arka planda kalır; kademe 1'de sıkıştırılır, kademe 2'de dondurulur. Ön plandaki ölçer korunur. Bu, önerideki "ön plandaki uygulama korunur" senaryosunun karşılığıdır.
3. Süreçler bellek ayırmaya başlamadan önce bildirilir. cgroup v2'de sayfalar taşınmaz (B-M05); yük `--start-delay 3` ile bellek ayırmayı 3 sn geciktirir, ölçer bu süreyi de kapsar.
4. **Kontrol:** `run.sh` bunu otomatik olarak `meta.txt`'ye yazar (yukarıdaki "Durum").

**M1 ölçeri düzeltmesi (B-M14):** Ölçer eskiden gecikmeyi biriktiriyordu; düzeltildi. Bu düzeltmeden önce alınmış ölçümler kullanılmaz.

### 2. Senaryolar ve öneriyle eşleştirme
| `main` | Tanım (`run.sh`) | Öneride karşılığı | Not |
|---|---|---|---|
| **A** | zram yok, zperfd yok (disk takası) | B "Disk takası" | Pardus varsayılanı |
| **B** | Yalnız zram: RAM'in %100'ü, lz4, öncelik 100; politika yok | C "zram-tools varsayılanı" | zram-tools varsayılanı RAM'in %50'sini ayırır. `main`'in B'si daha **güçlü** bir karşılaştırma noktası: C/D, B'yi geçerse bu temkinli bir sonuçtur. |
| **C** | zperfd, "Dengeli" | D "Z-Performans" | zperfd de varsayılan olarak RAM'in %100'ü kadar zram kurar; **B ile aynı zram**. C ile B arasındaki fark yalnızca politikadan gelir. |
| **D** | zperfd, "Akıllı Tahta" | (öneride yok) | Profil karşılaştırması: ek kazanç |
| — | — | A "Takas yok" | `main`'de yok. Gerekirse `swapoff -a` ile elle eklenebilir; asıl karşılaştırma için gerekli değil. |

**Asıl karşılaştırma:** C ve D'nin B'ye göre farkı. Önerideki "D'nin C'ye göre" ifadesinin karşılığı budur.

### 3. Ölçütler ve öneriyle eşleştirme
| Öneride | `analyze.py`'de | Durum |
|---|---|---|
| M1 Ön plandaki takılma süresi | **M1** Etkileşim takılması (ort/p95/p99/max, ms) | Doğrudan karşılık |
| M2 Ağır baskı süresi (`full avg10 > 10`) | **M3** PSI (some/full ortalaması, `some > %20` süresi) | Benzer; eşik farklı, raporda belirtilir |
| M3 Tepkisizliğe kadar açılabilen sekme sayısı | — | **Ölçülmüyor.** Yük sabit boyutlu ve sentetik. Raporda kapsam değişikliği olarak yazılır. |
| M4 OOM ile kapanan süreç | **M5** OOM / kill sayısı | Doğrudan karşılık |
| M5 Maliyet (CPU, takas trafiği, sıkıştırma) | **M2** pswpin, **M4** zram verimi, **M6** servis CPU/RSS | Daha ayrıntılı karşılık |
| M6 Donmuş uygulamanın dönüş süresi | — | **Otomatik ölçülmüyor.** Demo sırasında elle (kronometre) ya da `zperfd.log` zaman damgalarıyla ölçülür. |

**Başarı hedeflerinin yeniden ifadesi** (öneri: "M1'de en az %30 azalma, M3'te %20 artış, M4 = 0, M6 < 3 sn"):

| Hedef | Ölçüt | Durum |
|---|---|---|
| H1 | C'nin (ve D'nin) **M1 toplam takılma** süresi B'ninkinden en az %30 düşük (max ve p95 ek bilgi) | Önerinin M1 hedefi. Ağır baskıda p95 yanıltıcı (B-M15, §8). |
| H2 | C/D'de **M5 = 0** (OOM yok) | Önerinin M4 hedefi |
| H3 | C/D'de PSI (M3) B'den düşük | Ek |
| H4 | Donmuş uygulamanın dönüşü < 3 sn | Önerinin M6 hedefi; elle ölçülür |
| — | Önerinin M3 (sekme sayısı) hedefi | Ölçülmedi; raporda gerekçesiyle yazılır |

Hedef tutmazsa sonuç **olduğu gibi** raporlanır ve nedeni tartışılır.

### 4. Test düzeneği
- **Sanal makine:** Pardus 25.2 XFCE, **2 GB RAM, 2 sanal çekirdek**, VirtualBox CPU kullanım sınırı %40, disk bant genişliği 20 MB/s. Gerekirse ana bilgisayarda (makine kapalıyken), önce bellek ve CPU:
  ```bash
  VBoxManage modifyvm "Pardus25-XFCE" --memory 2048 --cpus 2 --cpuexecutioncap 40
  ```
  Sonra disk bant genişliği için bir grup oluşturun:
  ```bash
  VBoxManage bandwidthctl "Pardus25-XFCE" add HDD --type disk --limit 20M
  ```
  ve diski bu gruba bağlayın (`<VDI yolu>` yerine sanal diskin tam yolunu yazın):
  ```bash
  VBoxManage storageattach "Pardus25-XFCE" --storagectl "SATA" --port 0 --device 0 --type hdd --medium "<VDI yolu>" --bandwidthgroup HDD
  ```
- **Hazırlık:** Ölçümden önce anlık görüntü ("olcum-temel") alınır. Derleme bir kez yapılır:
  ```bash
  make && make prober
  ```
- **Parametreler:**
  - `--duration 120 --procs 6`
  - `--mem-mb` değeri, ilk denemede B'de belirgin baskı (PSI `some` > %20) oluşacak şekilde seçilir (2 GB için başlangıç: 1800).
  - Seçilen değer **sabitlenir** ve raporda yazılır.

### 5. Yürütme
1. **Tekrar ve sıra:** Her senaryo **en az 3 kez**. Sıra karıştırılır: `A B C D`, `B C D A`, `C D A B`. Toplam 12 çalıştırma, yaklaşık 45 dakika.
2. **Çalıştırmalar arasında:** Mümkünse makineyi yeniden başlatın (ya da anlık görüntüye dönün). Değilse en azından takası boşaltın:
   ```bash
   sudo swapoff -a && sudo swapon -a
   ```
   ve sistemin durulması için 60 sn bekleyin.
3. **Her çalıştırma:**
   ```bash
   sudo tests/measure/run.sh C --duration 120 --mem-mb 1800 --procs 6
   ```
   Çıktı `tests/measure/data/<senaryo>-<zaman>/` klasörüne yazılır. Bu klasör depoya **konmaz** (ham veri büyük). Yalnızca özet tablo ve grafikler rapora girer.
4. **Analiz:**
   ```bash
   mkdir -p rapor && tests/analysis/analyze.py --out rapor/ tests/measure/data/*/ | tee rapor/tablo.txt
   ```
   Grafikler: `rapor/psi_some.png`, `m1_stall.png`, `m1_cdf.png`.

### 6. Tamamlayıcı kanıt: `pressure-e2e.sh`
Uçtan uca test, politikanın mekanizmasını tek bir çalıştırmada gösteriyor (29.11, Pardus 25.2):
- Odaktaki B'ye hiç dokunulmadı.
- Arka plandaki A, kademe 2'de dondurulup 300 MB'tan 140 MB'a sıkıştırıldı.
- Kapanış temiz.

`pressure-sonuc/timeline.csv` dosyasından çizilecek bir zaman serisi grafiği (A ve B bellek, PSI, dondurma anı) raporda "mekanizma" şekli olarak kullanılabilir. A–D ölçümü ise "etki" kanıtıdır.

### 7. Geçerliliği tehdit eden etkenler (raporda yazılacak)
- Sanal makine gerçek eski donanım değildir. Disk sınırı hızı taklit eder ama HDD arama gecikmesini taklit etmez.
- Yük sentetiktir. Gerçek uygulamaların bellek erişim deseni farklıdır (`--apps` kipi gerçek uygulamalarla denenebilir; B-M13'e dikkat).
- 3 tekrar istatistiksel olarak zayıftır. Küçük farklarda "anlamlı fark" iddiası yapılmaz.
- Ana bilgisayarın arka plan yükü ölçümleri etkileyebilir.
- Disk sınırı 20 MB/s ayarlandı; ölçülen yazma hızı 11,6 MB/s (`dd`, `oflag=direct`, `$HOME`'a).
- 6 `stress-ng` işçisi CPU'yu da yükler (CPU sınırı %40). Takılmanın bir kısmı bellekten değil CPU'dan gelebilir; bu etki dört senaryoda aynıdır.

### 8. İlk tam tur (29.11, `--duration 120 --mem-mb 1800 --procs 6`)
12 çalıştırmanın hepsi geçerli: C/D'de 7/7 uygulama yönetime alındı, hiçbir senaryoda OOM yok. Değerler `run.sh` özetinden (toplam takılma = n × ortalama).

| Senaryo | Toplam takılma (sn), 3 çalıştırma | Ortalama | B'ye göre | Max takılma (sn), ortalama | p95 (ms), ortalama | Kademe 2 dondurma |
|---|---|---|---|---|---|---|
| A | 228, 342, 380 | 316 | +2% | 279 | 204 | — |
| B | 258, 358, 316 | 311 | — | 297 | 88 | — |
| C | 114, 144, 215 | 158 | **−49%** | 135 | 148 | 8, 0, 3 |
| D | 145, 139, 230 | 171 | **−45%** | 154 | 86 | 0, 0, 6 |

**Yorum:**
- Bu yük düzeyinde sistem her senaryoda dakikalarca yanıt vermiyor. Ölçer 120 sn'lik ölçümü 3–7 dakikada bitirebildi.
- zperfd toplam takılmayı ve en uzun takılmayı yaklaşık yarıya indiriyor. H1 (≥%30) toplam takılmaya göre tutuyor. H2 (OOM yok) tutuyor.
- p95 bu karşılaştırmada kullanılamaz (B-M15): en çok takılan çalıştırma en az örneği üretiyor.
- Yalnız zram (B) disk takasına (A) göre kazanç sağlamıyor. Fark politikadan geliyor. Bu, önerinin ana savını destekler.
- Kademe 2'nin hiç dondurmadığı çalıştırmalarda da kazanç var; etki büyük ölçüde kademe 1 geri kazanımından geliyor olabilir. Raporda iddia buna göre sınırlanır.
- Çalıştırmalar arası fark büyük (C: 114–215 sn). 3 tekrarla "yaklaşık yarıya" demek doğru; kesin yüzde vermek yanlış olur.

**İkinci tur (önerilen):** Orta baskı düzeyinde (`--mem-mb 1400`), aynı sıra ve tekrar sayısıyla. Sistem orada kilitlenmezse p95 de anlamlı olur ve rapor iki baskı düzeyini gösterir.

**Toplayıcı verisi (29.11 turu) güvenilir değil.** PSI, pswpin ve zram değerleri bu turda kullanılmaz:
- A ve B'de PSI ortalaması 0–0,4 çıktı, tek bir B çalıştırmasında pswpin 0. Sistem kilitliyken bu değerler olamaz. Toplayıcı her saniye ~10 süreç (`date`, `awk`, `sleep`...) başlatıyordu; ağır baskıda bunlar diskten sayfa beklediği için dakikalarca örnek alınamadı. Grafikte "düz çizgi" olarak görünen yerler bu boşluklardır.
- zram oranı her senaryoda 64x çıktı: toplayıcı etkin aygıtı değil ilk zram aygıtını okuyordu. Önceki çalıştırmadan kalan boş `zram0` A'da bile okunuyordu.
- **Düzeltme:** Toplayıcı artık yalnız bash yerleşikleriyle çalışıyor (döngüde fork yok). zram'ı `/proc/swaps`'taki etkin aygıttan okuyor. `analyze.py` 16 MB altındaki zram örneklerini saymıyor ve grafikte örnek olmayan aralıkları boş bırakıyor.
- M1 (ölçerin kendi verisi) bu sorundan etkilenmez; §8 tablosu geçerli.

### 9. İkinci tur (29.11, `--mem-mb 1400`, yeni toplayıcı)
12 çalıştırma geçerli (C/D 7/7, OOM 0). Toplayıcı bu kez yeterli örnek aldı.

| Senaryo | Toplam takılma (sn), ortalama (min–max) | B'ye göre | Max takılma (sn) | Süre (sn) |
|---|---|---|---|---|
| A | 122 (118–130) | −15% | 89 | 133 |
| B | 143 (102–168) | — | 135 | 153 |
| C | 155 (120–220) | +8% | 152 | 161 |
| D | 181 (127–244) | +27% | 156 | 190 |

- Orta baskıda da her çalıştırmada tek bir uzun kilitlenme (54–242 sn) var; toplam takılmanın neredeyse tamamı bu. 3 tekrarla B/C/D farkı ayırt edilemiyor; zperfd bu yükte fayda sağlamadı.
- A, B'den iyi: zram'a RAM'in %100'ü ayrılınca sayfa önbelleği küçülüyor, programların kod sayfaları yavaş diskten tekrar tekrar okunuyor. zram bunu engellemez.
- **Neden araştırıldı (B-M16):** zperfd'nin 5 sn'lik periyodik işi, kilitlenme boyunca beklenenin %5–60'ı kadar yapılabildi. Servis kendisi de takılıyordu. Ayrıca uyanınca süresi dolmuş tüm donmuş uygulamaları birden çözüyordu.
- **Düzeltme sonrası (B-M16 PR'ı):** 2. tur C ve D yeniden ölçülür (A ve B değişmez, tekrar gerekmez). Raporda üç aşama gösterilir: ilk sonuç → teşhis → düzeltme sonrası.

### 10. B-M16 düzeltmesi sonrası (29.11, yalnız C/D, 1400 MB)
| Senaryo | Toplam takılma (sn), ortalama (min–max) | B'ye göre | `periyodik` / beklenen |
|---|---|---|---|
| C | 184 (158–198) | +29% | 2–4 / 32–40 |
| D | 262 (230–293) | +83% | 4–6 / 46–60 |

- `mlockall` etkin (RSS 1,7 → 2,6 MB) ama servis yine çalışamıyor: neden servisin kendi sayfaları değil.
- Sıra tutarlı: A < B < C < D. Ne kadar çok reclaim, o kadar kötü. Hipotez (B-M17): sistem zaten zram'a takas ederken `memory.reclaim` ek sıkıştırma işi ve CPU yükü getiriyor (sanal makinede CPU sınırı %40); ayrıca yazım sürerken tek thread'li döngü bloke oluyor.
- **Teşhis turu:** E senaryosu (C ile aynı, `--no-reclaim`) ve zaman damgalı günlük. E, B'den iyiyse etki dondurmadan, zarar reclaim'den geliyor demektir.

### 11. Üçüncü tur: teşhis (29.11, 1400 MB, E ve C)
| Senaryo | Toplam takılma (sn) | Ortalama | `periyodik` / beklenen | En uzun reclaim yazımı |
|---|---|---|---|---|
| C | 94, 356 | 225 | 10 / 25, 2 / 72 | 300 ms |
| E (reclaim yok) | 155, 223, 316 | 231 | 2–3 / 32–64 | — |

- Reclaim bloke etmiyor ve farkın nedeni değil (B-M17 çürütüldü).
- Reclaim kapalıyken de servis çalışamıyor: kilitlenme sistem genelinde. Kullanıcı alanındaki bir servis bu sırada hiçbir şey yapamaz.
- Aynı ayarda C 94 ile 356 sn arasında: orta baskıda sonucu kilitlenmenin olup olmadığı ve süresi belirliyor.

**Ölçüm burada durduruldu** (teslim takvimi). Ek ölçüm yapılmaz; aşağıdaki özet rapora girer.

### 12. Nihai özet (rapor için)
**Toplam takılma (sn), çalıştırmalar ve ortalama.** Değerler `rapor/tur*/tablo.txt`'den.

| Düzenek | A | B | C | D | E |
|---|---|---|---|---|---|
| **Ağır, 1800 MB** (tur 1) | 228, 342, 380 → **316** | 258, 358, 316 → **311** | 114, 144, 215 → **158** | 145, 139, 230 → **171** | — |
| **Orta, 1400 MB** (tur 2) | 118, 119, 130 → **122** | 102, 160, 168 → **143** | 120, 126, 220 → **155** | 127, 173, 244 → **181** | — |
| Orta, B-M16 sonrası (tur 2b) | — | — | 158, 198, 198 → **184** | 230, 263, 293 → **262** | — |
| Orta, teşhis (tur 3) | — | — | 94, 356 → **225** | — | 155, 223, 316 → **231** |

**Anlamlılık (tur 1):** 6 C/D çalıştırmasının hepsi, 3 B çalıştırmasının hepsinden iyi. Mann-Whitney U = 0. Tek yönlü p = 1/C(9,3) = 1/84 ≈ 0,012. Yalnız C ya da yalnız D için (3'e 3) ulaşılabilecek en küçük p = 1/20 = 0,05. Diğer turlarda böyle bir ayrışma yok; fark iddia edilmez.

**Hedefler:**
| Hedef | Ağır baskı | Orta baskı |
|---|---|---|
| H1: toplam takılma B'den ≥%30 düşük | **Tuttu** (C −%49, D −%45) | **Tutmadı** (fark yok ya da daha kötü) |
| H2: OOM yok | Tuttu | Tuttu (35 geçerli çalıştırmanın hiçbirinde OOM yok) |
| H3: PSI B'den düşük | Ölçülemedi (toplayıcı aç kaldı) | Ayırt edilemez |
| H4: dönüş < 3 sn | Demoda elle ölçülecek | — |

**Yorum (rapordaki tartışma):**
1. Uzun süren ağır baskıda politika, tek bir 5 dakikalık donmayı birkaç kısa donmaya bölüyor; toplam ve en uzun takılma yarıya iniyor.
2. Orta baskıda her çalıştırmada tek, sistem genelinde bir kilitlenme var. Bellekte kilitli, yüksek öncelikli zperfd bile bu sırada çalışamıyor. Politika ancak kilitlenmeden **önce** davranabilirse etkili olabilir.
3. Disk takası (A) orta baskıda yalnız zram'dan (B) iyi: zram'a RAM'in %100'ünü ayırmak sayfa önbelleğini küçültüyor; kod sayfaları yavaş diskten yeniden okunuyor.
4. B-M16 sonrası C/D'nin önceki C/D'den kötü görünmesi bu dağılımla yorumlanamaz; "düzeltme zarar verdi" denmez.
5. Ölçüm aracı sorunları da bulgudur: tik başına yüzdelikler (B-M15) ve fork eden toplayıcı ağır baskıda yanıltıcı.

**Gelecek çalışma:** daha erken davranmak (I-03, `MemAvailable` tabanlı algılama ve öngörü), zram boyutunu küçültmek (RAM'in %50'si), gerçek eski donanım, her senaryo için ≥10 tekrar.


---

<a id="k4"></a>

## 3. K4 Temiz Kurulum Testi

Amaç: Projeyi hiç görmemiş biri, temiz bir Pardus 25 XFCE'de **yalnızca
README'yi izleyerek** paketi kurup çalıştırabiliyor mu? (Aşama 2 planı K4;
teslim kontrol listesindeki "temiz Pardus" maddesi.)

Kural: README'de yazmayan hiçbir şeyi yapmayın. README'de olmayan bir şey
yapmak zorunda kaldıysanız, bu bir bulgudur. En alttaki tabloya yazın.

### 0. Hazırlık
- [ ] Ölçüm sanal makinesinin şu anki durumunun anlık görüntüsünü alın (örn. `k4-oncesi`). K4 bu makinede yapılmayacak.
- [ ] Temiz bir sanal makine hazırlayın: Pardus 25.2 XFCE, 2 GB RAM, internet bağlantısı. Projeyle ilgili hiçbir şey kurulu olmasın.
- [ ] Kurulum biter bitmez anlık görüntü alın (`temiz`). Bir adım bozulursa buraya dönersiniz.
- [ ] Mümkünse README'yi projeyi bilmeyen biri izlesin (Furkan ya da bir arkadaş); siz yalnızca not alın.
- [ ] Not için: Her adımda geçen süreyi ve takıldığınız yeri yazın.

### 1. Gereksinimler (README → Gereksinimler)
README'deki beş kontrol komutunu çalıştırın.

| Komut | Beklenen | Tamam |
|---|---|---|
| `grep VERSION_ID /etc/os-release` | `25.x` | [ ] |
| `uname -r` | `6.12...` | [ ] |
| `echo $XDG_SESSION_TYPE` | `x11` | [ ] |
| `ls /proc/pressure/memory` | dosya var | [ ] |
| `stat -fc %T /sys/fs/cgroup` | `cgroup2fs` | [ ] |

- [ ] `git` kurulu mu? Değilse `git clone` adımı çalışmaz; README bunu söylemiyor. Not edin.

### 1.1 Kurulumdan önce: taban durumun kaydı (rapor Bölüm 2.1 için)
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

### 2. Kurulum, Yol A (`.deb`)
- [ ] `git clone ...` ve `cd Pardus-Z-Perf` çalıştı.
- [ ] `sudo apt install -y build-essential debhelper` hatasız bitti.
- [ ] `ln -sfn packaging/debian debian && dpkg-buildpackage -us -uc -b && rm debian` hatasız bitti. Bir üst klasörde `zperf_0.1.0_amd64.deb` var (`ls ../*.deb`).
  - Uyarı satırları normaldir; `dpkg-buildpackage: error` gördüyseniz durun ve çıktıyı kaydedin.
- [ ] `sudo apt install ../zperf_0.1.0_amd64.deb` bağımlılıkları da kurarak bitti.
- [ ] **Kontrol:** `systemctl is-active zperfd` kurulumdan hemen sonra ne diyor? Paketleme aracı servisi kendiliğinden etkinleştirip başlatıyor olabilir. Cevabı yazın: ______
- [ ] `sudo systemctl enable --now zperfd` hatasız bitti.

### 3. Servis (README → Çalıştırma)
| Kontrol | Beklenen | Tamam |
|---|---|---|
| `systemctl status zperfd` | `active (running)` | [ ] |
| `journalctl -u zperfd -b` | `Bellek kilitlendi (mlockall).` satırı | [ ] |
| aynı günlük | 5 sn'de bir `Periyodik durum ... -> KADEME 0` | [ ] |
| `cat /proc/swaps` | `/dev/zram0`, öncelik 100 | [ ] |
| `ls /etc/zperf/profiles/` | `dengeli`, `ofis`, `akilli-tahta` profilleri | [ ] |
| `which zperfd zperf-agent zperf-gui` | sırasıyla `/usr/sbin/...`, `/usr/bin/...`, `/usr/bin/...` | [ ] |

### 4. Ajanın otomatik başlaması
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

### 5. Menü ve arayüz
- [ ] Menüde **Pardus Z-Performans** var (Sistem kategorisi). Tıklayınca arayüz açılıyor.
- [ ] Arayüzde baskı ve kademe görünüyor; uygulama listesinde mousepad var.
- [ ] Profili **Akıllı Tahta** yapın. Şifre **sorulmuyor** (polkit, etkin oturum). Günlükte `Profil degisti: akilli-tahta` satırı var.
- [ ] Mousepad için "asla dondurma"yı işaretleyip kaldırın; günlükte `Ayar: mousepad 'asla dondurma' = 1` ve `= 0` satırları var.
- [ ] Politikayı kapatıp yeniden açın. Günlükte `Yonetim kapatildi` ve `Yonetim acildi` satırları var.

### 6. Test senaryoları (README → Örnek kullanım)
#### 6.1 Elle senaryo
- [ ] `stress-ng` kurulu mu? Değilse README'deki komut çalışmaz. (Gereksinimler tablosunda yazıyor ama senaryoda kurma komutu yok.) Not edin; kurun: `sudo apt install -y stress-ng`.
- [ ] Terminal için arayüzde "asla dondurma"yı işaretleyin (README ipucu).
- [ ] README'deki 1–6. adımları izleyin.
- [ ] Günlükte `sikistirildi ve donduruldu` satırı görünüyor.
- [ ] LibreOffice'e dönünce `Odak: libreoffice cozuldu` satırı görünüyor; yazdığınız metin yerinde. (Günlükteki ad farklıysa, örn. `libreoffice-writer`, gerçek adı yazın; README'yi düzeltiriz.)
- [ ] Video bütün senaryo boyunca aktı.
- [ ] "Çöz" düğmesi: Günlükte `Elle cozuldu: ... (60 sn yeniden dondurulmayacak)` satırı görünüyor.
- [ ] **H4 kronometre ölçümü** (rapordaki boşluk için): Donmuş uygulamaya tıkladığınız andan, uygulamanın tepki verdiği (yazdığınız harfin göründüğü) ana kadar geçen süreyi üç kez ölçün: ___ , ___ , ___ sn.
- [ ] stress-ng bitince (120 sn) birkaç dakika içinde kademe 0'a döndü; donuk uygulama kalmadı.

#### 6.2 Otomatik uçtan uca test
- [ ] `make && sudo tests/load/pressure-e2e.sh` çalıştırın.
- [ ] **Beklenen sorun:** Betik, kurulu servis çalışırken `zperfd zaten calisiyor; once durdurun.` deyip çıkar. README bunu söylemiyor. Gördüyseniz not edin; sonra `sudo systemctl stop zperfd` ile durdurup yeniden deneyin.
- [ ] Çıktının başında `zperf-agent test suresince duraklatildi` notu var (ajan çalışıyorsa).
- [ ] Sonunda `SONUC: GECTI` yazıyor.
- [ ] `sudo systemctl start zperfd` ile servisi yeniden başlatın.

#### 6.3 Birim testleri
- [ ] `tests/run-unit-tests.sh` geçti.
- [ ] `sudo tests/run-unit-tests.sh` geçti.
- [ ] `tests/test_agent_reconnect.py` geçti.

### 7. Çökme ve yeniden başlatma
- [ ] Bir uygulama donukken `sudo kill -9 $(systemctl show -p MainPID --value zperfd)` çalıştırın.
- [ ] Günlükte `--cleanup` satırı var; uygulama aynı saniyede çözülmüş (`cat /sys/fs/cgroup/user.slice/user-$(id -u).slice/zperf/app-*/cgroup.freeze` hep `0`).
- [ ] Servis 2 sn içinde yeniden başladı (`systemctl is-active zperfd`).
- [ ] Makineyi yeniden başlatın. Servis ve ajan kendiliğinden geldi; zram kurulu.

### 8. Kaldırma (README → Kaldırma)
- [ ] `sudo apt remove zperf` hatasız bitti.
- [ ] `systemctl status zperfd` artık servisi bulamıyor ya da `inactive` diyor.
- [ ] `cat /proc/swaps` içinde zram yok.
- [ ] `ls /sys/fs/cgroup/user.slice/user-$(id -u).slice/zperf/` ya yok ya boş; donuk uygulama kalmadı.
- [ ] **Kontrol:** `ls /etc/xdg/autostart/zperf-agent.desktop /etc/zperf` hâlâ var mı? `/etc` altındaki dosyalar `apt remove` sonrası kalabilir, `apt purge` gerekebilir. Cevabı yazın: ______
- [ ] Oturumu kapatıp açın; hata penceresi çıkmıyor.

### 9. Sonuç
- [ ] Toplam kurulum süresi (klondan servis çalışana kadar): ______ dk
- [ ] Projeyi görmemiş biri README'yi izleyerek tamamlayabildi: evet / hayır
- [ ] Bulgular README'ye işlendi (PR: ______)
- [ ] `docs/asama2_plani.md` K4 ve teslim kontrol listesi güncellendi.

### Bulgular
| # | Adım | Ne oldu | Beklenen | Çıktı / ekran görüntüsü |
|---|---|---|---|---|
| 1 | | | | |
| 2 | | | | |
| 3 | | | | |

### Sonuç (2 Aralık 2026)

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
