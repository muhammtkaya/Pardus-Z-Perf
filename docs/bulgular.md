# Bulgular ve Riskler (uygulama dalı: `main`)

Bu doküman **yaşayan bir kayıttır**: `main` dalındaki *çalışan* gerçekleştirim
sırasında ve canlı masaüstü testlerinde ortaya çıkan somut bulguları toplar.
Teknik rapordaki "Gerçekleştirim: karşılaşılan problemler" ve "Sonuç ve kısıtlar"
bölümlerinin doğrudan kaynağıdır. (`Real` dalındaki `docs/08_riskler_ve_bulgular.md`
plan/iskelet aşamasının öngörülerini tutar; buradaki bulgular ise koşan koddan
elde edildi.)

**Durum değerleri:** *Doğrulandı* (kanıtı/çalışan kod var) · *Çıkarım* (mantıkla
varılan) · *Doldurulacak* (henüz ölçülmedi).

---

## 1. Gerçekleştirimden çıkan bulgular

| Kimlik | Bulgu | Kaynak / kanıt | Durum | Projeye etkisi |
|---|---|---|---|---|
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
| B-M12 | **Ölçüm betiği (`tests/measure/run.sh`) yükteki süreçleri servise bildirmiyor.** Servis bir uygulamayı yalnızca odak bilgisiyle yönetime alıyor (`policy_on_focus`); `run.sh` ajan başlatmıyor ve IPC ile odak göndermiyor. Bu haliyle C ve D'de politika hiçbir uygulamayı sıkıştırmaz veya dondurmaz; ölçüm C/D ile B arasındaki politika farkını gösteremez. | Kod incelemesi: `run.sh` ve `workload.sh` içinde odak/IPC çağrısı yok (yalnızca D'de `set_profile`); `applist_add` yalnızca `policy_on_focus`'tan çağrılıyor | Doğrulandı (kod incelemesi); **düzeltildi** (PR #3) | `workload.sh --start-delay/--pid-file`: her uygulama ayrı süreç, bellek ayırmadan önce bekler. `run.sh` C/D'de bu süreçleri bildirip odağı ön plan ölçerine verir, kaç uygulamanın yönetime alındığını `meta.txt`'ye yazar. Yük dört senaryoda da aynı biçimde başlar. Bkz. [olcum_plani.md](olcum_plani.md). |
| B-M16 | **Servis kilitlenme sırasında kendisi de çalışamıyordu; uyanınca donmuş uygulamaların hepsini birden çözüyordu.** zperfd bellekte kilitli değildi, öncelik ayarı yoktu; kod sayfaları da diskten bekleniyordu. Periyodik çözme baskıdan bağımsızdı: servis uzun bir duraklamadan dönünce süresi dolmuş tüm donmuş uygulamalar aynı anda çözülüyordu. | 29.11, iki turun 12 C/D çalıştırması: 5 sn'lik periyodik iş beklenenin yalnızca %5–60'ı kadar yapıldı (ör. 223 sn'lik çalıştırmada 44 yerine 2). Dondurulan uygulamaların neredeyse hepsi periyodik olarak çözüldü (dondur = periyodik_coz). Orta baskıda (1400 MB) C/D, B'den iyi değil. | Doğrulandı, **düzeltildi** (bu PR; yeniden ölçülecek) | [main.c](../src/zperfd/main.c) `harden_self`: `mlockall`, nice −10, `oom_score_adj` −900. [policy.c](../src/zperfd/policy.c) `policy_maintenance(tier)`: kademe 2 sürerken çözme ertelenir. |
| B-M15 | **Ağır baskıda M1 yüzdelikleri yanıltıcı ("coordinated omission").** Ölçer uzun bir takılma sırasında tik atamaz; 5 dakikalık tek takılma tek örnek olur. En çok takılan çalıştırmalar en az örneği üretir ve p95 iyimser çıkar. | İlk tam tur (29.11, 12 çalıştırma, `--mem-mb 1800`): 120 sn'de ~2400 örnek beklenirken n = 59–769; B'de max 256–318 sn, ama p95 16–161 ms. p95'e göre C, B'den kötü (148 / 88 ms); toplam takılmaya göre %49 iyi (158 / 311 sn). | Doğrulandı | [analyze.py](../tests/analysis/analyze.py): toplam takılma (sn), >1 sn takılma sayısı, ölçüm süresi ve senaryo özeti eklendi. H1 toplam takılma ve max ile değerlendirilir; p95 ek bilgi olarak verilir. |
| B-M14 | **Etkileşim ölçeri (M1) gecikmeyi biriktiriyordu.** Bir sonraki uyanma zamanı her turda sabit aralık eklenerek hesaplanıyor, geç kalınca sıfırlanmıyordu. Tek bir uzun takılma, takvim yakalanana kadar sonraki tüm turlara ekleniyordu. Ölçüm tek tek takılmaları değil birikmiş gecikmeyi gösteriyordu. | İlk Pardus C ölçümü (29.11): ortalama 7,7 sn, p50 = 7 sn, ~1260 yerine 513 örnek. WSL'de bilinçli 2 sn duraklatma: eski ölçer 500 ms'yi aşan **30** örnek (1955, 1905, 1855...), düzeltilmiş ölçer **1** örnek (1995 ms). | Doğrulandı, **düzeltildi** (PR #3) | [interaction_prober.c](../tests/prober/interaction_prober.c): geç kalınan turdan sonra takvim şimdiye eşitlenir; her takılma bir kez sayılır. Bu düzeltmeden önce alınan M1 değerleri kullanılmaz. |
| B-M13 | **`workload.sh --apps` Firefox'u `firefox` komutuyla açıyor;** Pardus'ta Firefox `firefox-esr` olarak kurulu. Komut bulunamazsa sessizce atlanır. | Kod incelemesi ([workload.sh](../tests/load/workload.sh)) | Çıkarım (`command -v firefox` sanal makinede kontrol edilmeli) | `--apps` kipi kullanılacaksa `firefox-esr` de denenmeli. |
| B-M10 | **"Sürücü" uygulamayı korumazsan test kendini yer:** test VSCode/terminalden sürülüyorsa ve o uygulama donarsa, kontrol ortamı da donar. | Canlı test (B-M01 ile aynı kök) | Doğrulandı | `ZPERF_PROTECT` ortam değişkeni: verilen adlar asla dondurulmaz (ayrıca hiç odak çalınmaz). Testte sürücü uygulama bununla korunur. |

---

## 2. İyileştirme listesi (koda eklenen `TODO(iyilestir)`'lerle eşleşir)

| Kimlik | İyileştirme | Dosya | Gerekçe |
|---|---|---|---|
| I-01 | `ExecStopPost` ile **thaw-all** güvenlik ağı + `OOMScoreAdjust=-900` | [systemd/zperfd.service](../systemd/zperfd.service) | Servis `SIGKILL`/çökme ile kapanırsa kendi cleanup'ı çalışmaz; donuk uygulama kalabilir (R-09). |
| I-02 | ~~**Açılışta thaw-all** (önceki çökmeden kalan donuk cgroup'ları çöz)~~ **Yapıldı (PR #1):** `cgroup_init` önceki çalışmadan kalan grupları çözüp süreçleri oturumlarına geri koyuyor. | [cgroup.c](../src/zperfd/cgroup.c) | Çökme sonrası temiz başlangıç. |
| I-03 | **`MemAvailable` tabanlı ek algılama** (yalnız PSI değil) | [policy.c](../src/zperfd/policy.c) | OOM'a yaklaşırken (M4) PSI geç kalabilir. |
| I-04 | Kurban seçiminde **LRU'yu ikincil ölçüt** olarak geri ekleme seçeneği | [policy.c](../src/zperfd/policy.c) | B-M07; öneriyle tam uyum isteniyorsa. |
| I-05 | Ses çalan uygulamayı atlama (TK-08) doğrulaması / `pactl` çıktısı | [audio.c](../src/zperfd/audio.c) | R-04/B-12 doldurulacak. |

---

## 3. Yeni bulgu ekleme şablonu
```markdown
| B-Mxx | (Ne gözlendi, tek cümle) | (log/commit/test kimliği) | Doğrulandı | (etkilenen karar/gereksinim/rapor bölümü) |
```
Her önemli bulgunun kanıtı `test-sonuc/` altında saklanır. Sözlü sunumda
"neler öğrendiniz?" sorusunun en iyi cevapları B-M01, B-M05 ve B-M11'dir (B-M11:
cgroup yolu yalnızca kaynak denetimi değil, kimlik ve oturum bilgisi de taşır).
