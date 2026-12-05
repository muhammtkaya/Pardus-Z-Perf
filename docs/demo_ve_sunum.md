# Demo Videosu ve Sözlü Sunum

## 0. Demoda yapılacaklar (öneri)

Hem video çekimi hem canlı sunum için pratik kontrol listesi. Sahne sahne ayrıntı:
[video_senaryosu.md](video_senaryosu.md). Terminal başında takip edilecek
kopyala-yapıştır komut kağıdı: [demo_prova.md](demo_prova.md).

**Çekimden/sunumdan önce (hazırlık):**
- [ ] **Güncel ikiliyle çalış:** `make && sudo make install && sudo systemctl restart zperfd`. (Bayat `build/` ikilisiyle çekim yapılırsa davranış kaynakla uyuşmaz; bir kez bu tuzağa düştük.)
- [ ] **Normal bir terminalden** çalıştır (editörün gömülü terminalinden değil); cgroup/oturum karışıklığı olmasın.
- [ ] Ortam: düşük RAM (ör. 2 GB VM); `zperfd` ve `zperf-agent` çalışıyor, `zperf-gui` açık.
- [ ] **Baskıyı `MemoryHigh`-scope'lu `stress-ng` ile üret** ki masaüstü kilitlenmesin:
      `systemd-run --scope -p MemoryHigh=400M stress-ng --vm 2 --vm-bytes 2G --timeout 40s`
- [ ] **Yedek hazır bulundur:** `sudo tests/load/pressure-e2e.sh` → `SONUC: GECTI` çıktısı/logu. Canlı demo bozulursa buna veya önceden çekilmiş videoya geç.

**Demoda gösterilecekler (gerçek senaryo, sırayla):**
1. Başlangıç: GUI'de baskı düşük. Gerçek uygulamalar aç (tarayıcıda video + LibreOffice + PDF), videoyu ön planda bırak.
2. Baskıyı üret → GUI'de baskı/kademe yükselir.
3. **Kademe 1:** arka plandaki uygulamaların belleği düşer (soğuk sayfalar zram'e), ön plandaki video akmaya devam eder.
4. **Kademe 2:** arka plandaki bir uygulama donar (GUI "donduruldu" gösterir); **ön plandaki korunur.**
5. Donmuş uygulamaya geç → **anında çözülür** (~1–2 sn).
6. "Asla dondurma" ve "Çöz" düğmelerini göster.
7. Kapanış: **hiçbir uygulama kapanmadı (OOM yok), iş kaybı yok.**

**Vurgulanacak ana mesajlar:**
- Kullanıcı elle bir şey açmaz; sistem açılışta kendiliğinden devrededir.
- Çekirdeğin OOM killer'ının aksine hiçbir uygulama öldürülmez.
- Dersteki kavramlar: bellek baskısı (PSI), sayfa değiştirme/LRU (kurban seçimi), takas (zram), thrashing'e çözüm olarak askıya alma (dondurma).

**Kaçınılacaklar:**
- Baskıyı scope'suz üretmek (tüm masaüstü kilitlenir, kayıt bozulur).
- Bayat ikiliyle çekim.
- 8–10 dakikayı aşmak; sadece slayt göstermek (yazılımın çalışması görünmeli).

## 1. Video (8–10 dakika)
**Aşama 2 şartları:**
- Yazılımın çalışması gösterilmeli; yalnızca slayt olmamalı.
- Gerçek bir kullanım senaryosu üzerinden anlatılmalı.
- Temel işlevler ve katkı gösterilmeli.

Bağlantı `VIDEO_LINK.txt` dosyasına yazılır.

**Çekim senaryosu:** Hazırlık, sahne sahne ekranda yapılacaklar ve konuşma metinleri,
sorun çıkarsa yapılacaklar: [video_senaryosu.md](video_senaryosu.md).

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
| Kurban nasıl seçiliyor? | Odakta olmayan, dondurulmamış, korunmayan uygulamalar arasından bellek ağırlıklı (`policy.c` `pick_victim`). | Furkan |
| Donmuş uygulama sonsuza kadar donuk mu kalır? | Hayır. Odak alınca hemen çözülür; ayrıca profildeki süreyi aşınca periyodik olarak çözülür (`thaw_max_frozen_sec`). | Furkan |
| Profiller neye göre? | Kademe eşikleri ve reclaim adımları; `/etc/zperf/profiles/*.conf` dosyalarıyla değiştirilebilir. | Melih |
| Arayüz root değilken nasıl ayar değiştiriyor? | Servise istek gönderir; servis `pkcheck` ile polkit'e sorar; etkin yerel oturuma şifresiz izin verilir. | Melih |

### Ölçüm
| Soru | Kısa cevap | Birincil |
|---|---|---|
| Neyle karşılaştırdınız? | "Yalnız zram" (B) ile: aynı zram boyutu; fark yalnızca politikadan geliyor. B, zram-tools varsayılanından (%50) daha güçlü bir taban (%100). | Melih |
| Sonuçlara ne kadar güvenilir? | 3 tekrar, karışık sıra. Sınırlar: sanal makine, sentetik yük ([olcum_plani.md](olcum_plani.md) §7). | Melih |
| Öneride ölçeceğinizi söylediğiniz sekme sayısı nerede? | Yük sentetik ve sabit boyutlu olduğu için ölçülmedi. Raporda kapsam değişikliği olarak gerekçelendirildi. | Melih |
