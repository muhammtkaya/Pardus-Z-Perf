# Demo Videosu ve Sözlü Sunum

## 1. Video (8–10 dakika)
**Aşama 2 şartları:**
- Yazılımın çalışması gösterilmeli; yalnızca slayt olmamalı.
- Gerçek bir kullanım senaryosu üzerinden anlatılmalı.
- Temel işlevler ve katkı gösterilmeli.

Bağlantı `VIDEO_LINK.txt` dosyasına yazılır.

**Hazırlık:**
- **Kayıt:** OBS Studio ile ana bilgisayardan; sanal makine penceresi tam ekran. Sanal makine ölçüm ayarlarında (2 GB RAM).
- **Paket:** Demodan önce `.deb` kurulu (K4).
- **Baskı:** Masaüstünü kilitlemeden gerçek baskı üretmek için `pressure-e2e.sh`'deki yöntem kullanılır: stress-ng, `MemoryHigh` ile sınırlanmış bir scope'ta. Gerçek uygulamalarla da bir kez prova edilir.
- **Prova:** Bir prova yapılır; süre tutulur.

**Senaryo:**
| Süre | Bölüm | Ekranda | Anlatan |
|---|---|---|---|
| 0:00–0:45 | Problem | Servis kapalıyken baskı altında sistemin takılması (yoklayıcı veya fare tepkisi) | Melih |
| 0:45–1:45 | Çözüm ve katkı | Mimari şema (Şekil 1); "diğer araçlar ya yalnız zram açar ya süreç öldürür; biz önce sıkıştırıp donduruyoruz, kullanıcı dönünce çözüyoruz" | Furkan |
| 1:45–2:30 | Kurulum | `sudo apt install ./zperf_0.1.0_amd64.deb`, `systemctl status zperfd`, `swapon --show` (zram), menüden arayüz | Melih |
| 2:30–3:15 | Uygulamaların gruplanması | Firefox, LibreOffice ve Mousepad açılır; `systemd-cgls` veya `cat /proc/<pid>/cgroup` ile `user-1000.slice/zperf/app-*` gösterilir | Furkan |
| 3:15–6:00 | **Ana senaryo** | Ön planda video; arka planda LibreOffice (kaydedilmemiş metin) ve sekmeler; baskı başlar. Arayüzde kademe yükselir, arka plandaki uygulama sıkıştırılır, sonra "donuk" olur, bildirim gelir; ön plandaki video akmaya devam eder. Yan pencerede `journalctl -fu zperfd` | Melih anlatır, Furkan günlüğü açıklar |
| 6:00–6:45 | Geri dönüş | LibreOffice'e geçilir: çözülür, metin yerinde; hiçbir uygulama öldürülmedi | Furkan |
| 6:45–7:30 | Güvenlik | Profil değiştirme (polkit, şifresiz, etkin oturum); "asla dondurma" düğmesi; servis durdurulunca hiçbir uygulama donuk kalmıyor ve uygulamalar oturuma dönüyor | Melih |
| 7:30–8:45 | Sonuçlar | Uçtan uca test zaman serisi (Şekil 3), A–D tablosu ve grafikleri; hedefler tuttu mu, maliyet | Melih |
| 8:45–9:30 | Kısıtlar ve kapanış | README "Bilinen kısıtlar"; gelecek çalışmalar | Furkan |

**Yükleme:**
- YouTube'a "liste dışı" (unlisted) yüklenir; bağlantı çıkış yapılmış bir tarayıcıda denenir.
- `VIDEO_LINK.txt` içeriği:
  ```
  Pardus Z-Performans: Demo Videosu (9 dk 30 sn)
  https://youtu.be/...
  ```

## 2. Sözlü sunum akışı (10–12 dakika + sorular)
Aşama 2: "Her grup üyesi kendi katkısını ve projeye ilişkin teknik detayları açıklayabilmelidir."

1. **Problem ve amaç** (Melih, 1 dk)
2. **Mimari ve teknik yaklaşım** (Furkan, 2–3 dk)
3. **Katkı** (Furkan, 1 dk)
4. **Canlı demo** (Melih sürer, Furkan anlatır, 4 dk). Canlı demo bozulursa videonun ilgili bölümüne geçilir; video bilgisayarda açık bekler.
5. **Sonuçlar** (Melih, 2 dk)
6. **Karşılaşılan problemler** (her üye bir tane, 1–2 dk)
   - Furkan: B-M01 (servisin kendini dondurması) veya B-M02.
   - Melih: B-M11 (polkit ve oturum hatası; teşhis ve düzeltme).
7. **Kısıtlar** (1 dk)

## 3. Olası sorular
**Kurallar:**
- Her soruyu iki üye de cevaplayabilmeli; birincil cevaplayan aşağıda yazılı.
- Cevaplar kısa tutulmalı; ayrıntılı halini ilgili kaynak dosyadan çalışın.

### İşletim sistemi kavramları
| Soru | Kısa cevap | Birincil |
|---|---|---|
| PSI nedir, neden boş belleğe bakmıyorsunuz? | PSI işlerin bellek yüzünden ne kadar beklediğini ölçer. Boş bellek az olabilir ama kimse beklemiyor olabilir. Kullanıcının hissettiği bekleme. | Furkan |
| `some` ve `full` farkı? | `some`: en az bir iş bekliyor; `full`: çalışabilecek tüm işler aynı anda bekliyor. | Furkan |
| PSI tetikleyicisini kademe eşiklerine neden doğrudan kurmadınız? | Çekirdek, tetikleyici eşiğini pencerenin en fazla yaklaşık %10'u ile sınırlıyor (B-M04). Düşük eşikli bir tetikleyiciyle uyanıp `avg10`'a bakarak kademeyi hesaplıyoruz. | Furkan |
| zram ile disk takası farkı? zswap neden değil? | Takasa giden sayfa sıkıştırılıp RAM'e yazılır; disk yerine CPU harcanır. zswap disk takasının önünde bir önbellektir ve disk takası ister. Yavaş diskli cihazda zram daha uygun. | Furkan |
| `memory.reclaim` ne yapar? | O cgroup'un soğuk sayfalarını geri kazandırır: anonim sayfalar takasa (zram'e) gider, temiz önbellek atılır. `EAGAIN` kısmi başarıdır. | Furkan |
| Neden önce sıkıştırıp sonra donduruyorsunuz? | Donmuş bir cgroup'a `memory.reclaim` yazmak çekirdekte bloke olabiliyor ve tek iş parçacıklı olay döngüsünü kilitliyordu (B-M02). | Furkan |
| Dondurma ile SIGSTOP farkı? | cgroup freezer tüm grubu birlikte ve süreçlere görünmeden dondurur; SIGSTOP tek süreçtir ve süreçlere görünür. İkisi de belleği boşaltmaz. | Furkan |
| Uygulamayı neden ilk odakta gruplıyorsunuz? | cgroup v2'de taşınan sürecin önceki sayfaları eski grupta sayılmaya devam eder (B-M05). Geç taşınan uygulamada reclaim işe yaramaz. | Furkan |
| Uygulamaları başka bir cgroup'a taşımanın yan etkisi? | logind ve polkit oturumu cgroup yolundan bulur. Kök düzeye taşınan uygulama oturumdan kopuyor ve yetki istekleri reddediliyordu (B-M11). Bu yüzden uygulamaları kullanıcının kendi dilimi altında tutuyoruz ve bırakırken eski yerine koyuyoruz. `pkcheck` ile doğruladık. | Melih |
| Thrashing nedir? | Çalışma kümelerinin toplamı belleği aşınca sistem zamanının çoğunu sayfa taşımaya harcar. OSTEP bölüm 22: süreçlerin bir kısmını askıya almak (admission control) bir çözümdür; dondurma bunun uygulamasıdır. | Furkan |

### Tasarım ve gerçekleştirim
| Soru | Kısa cevap | Birincil |
|---|---|---|
| Neden C ve Python? | Root servis baskı altında bile tepki vermeli: küçük ve öngörülebilir. Arayüz ve ajanda GTK ile libwnck'e Python'dan erişmek hızlı. | Furkan |
| Servis çökerse donuk uygulama kalır mı? | Normal kapanışta `cgroup_cleanup_all` her şeyi çözer. Çökmede systemd yeniden başlatır ve `cgroup_init` önceki çalışmadan kalanları çözüp oturuma geri koyar (PR #1). `ExecStopPost` eklenince (K3) hemen çözülür. | Furkan |
| Kötü niyetli bir kullanıcı soket üzerinden ne yapabilir? | `SO_PEERCRED` ile kimliği alınır. Yalnızca kendi PID'leri için odak bildirebilir. Ayar komutları polkit (`pkcheck`) ister. | Melih |
| Kurban nasıl seçiliyor? | Odakta olmayan, dondurulmamış, korunmayan, ses çalmayan uygulamalar arasından bellek ağırlıklı (`policy.c` `pick_victim`). | Furkan |
| Donmuş uygulama sonsuza kadar donuk mu kalır? | Hayır. Odak alınca hemen çözülür; ayrıca profildeki süreyi aşınca periyodik olarak çözülür (`thaw_max_frozen_sec`). | Furkan |
| Profiller neye göre? | Kademe eşikleri ve reclaim adımları; `/etc/zperf/profiles/*.conf` dosyalarıyla değiştirilebilir. | Melih |
| Arayüz root değilken nasıl ayar değiştiriyor? | Servise istek gönderir; servis `pkcheck` ile polkit'e sorar; etkin yerel oturuma şifresiz izin verilir. | Melih |

### Ölçüm
| Soru | Kısa cevap | Birincil |
|---|---|---|
| Neyle karşılaştırdınız? | "Yalnız zram" (B) ile: aynı zram boyutu; fark yalnızca politikadan geliyor. B, zram-tools varsayılanından (%50) daha güçlü bir taban (%100). | Melih |
| Sonuçlara ne kadar güvenilir? | 3 tekrar, karışık sıra. Sınırlar: sanal makine, sentetik yük ([olcum_plani.md](olcum_plani.md) §7). | Melih |
| Öneride ölçeceğinizi söylediğiniz sekme sayısı nerede? | Yük sentetik ve sabit boyutlu olduğu için ölçülmedi. Raporda kapsam değişikliği olarak gerekçelendirildi. | Melih |
