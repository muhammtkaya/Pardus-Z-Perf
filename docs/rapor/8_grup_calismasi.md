# 8. Grup Çalışması

## 8.1 Görev dağılımı

Geliştirme görevleri iki üye arasında bölünmüş, servisin cgroup ve politika tarafı
ise birlikte geliştirilmiştir. **Furkan** kullanıcı tarafındaki Python bileşenlerini
(odak ajanı ve denetim arayüzü) üstlenmiş; **Melih** C arka plan servisinin çekirdeğini
(PSI, zram, Unix soket sunucusu, profiller), oturum/kimlik düzeltmesini ve polkit
yetkilendirmesini, test–ölçüm düzeneğini ve `.deb` paketlemeyi üstlenmiştir.

**Tablo 5 — Üye başına geliştirme ve test görevleri**

| Alan | Üye | İlgili dosyalar |
|---|---|---|
| Odak ajanı (libwnck; yeniden bağlanma; bildirim) | Furkan | `src/agent/` (`focus.py`, `ipc.py`, `notify.py`, `main.py`) |
| GTK 3 denetim arayüzü | Furkan | `src/gui/` (`window.py`, `main.py`) |
| Politika motoru, kurban seçimi, cgroup taşıma/dondurma (ortak) | Furkan + Melih | `src/zperfd/policy.c/.h`, `cgroup.c/.h`, `applist.c` |
| Servis iskeleti, olay döngüsü, profiller | Melih | `src/zperfd/main.c`, `log.c`, `util.c`, `profile.c` |
| PSI izleme ve kademe sınıflandırma | Melih | `src/zperfd/psi.c/.h` |
| zram kurulumu/sökme | Melih | `src/zperfd/zram.c/.h` |
| Unix soket sunucusu (servis tarafı) ve IPC protokolü | Melih | `src/zperfd/ipc.c/.h`, `docs/ipc-protocol.md` |
| Oturum/kimlik düzeltmesi (B-M11) ve polkit yetkilendirme | Melih | `src/zperfd/cgroup.c`, `polkit/org.pardus.zperf.policy` |
| systemd birimi, `ExecStopPost` güvenlik ağı | Melih | `systemd/zperfd.service` |
| Servis birim ve hata durumu testleri + M1 yoklayıcısı | Melih | `tests/unit/test_*.c`, `tests/run-unit-tests.sh`, `tests/prober/interaction_prober.c` |
| Test düzeneği (VM, disk/CPU kısıtı, yük betiği, uçtan uca) | Melih | `tests/load/workload.sh`, `pressure-e2e.sh` |
| Karşılaştırmalı ölçüm, analiz ve grafikler | Melih | `tests/measure/run.sh`, `tests/analysis/analyze.py`, `docs/olcum_plani.md` |
| `.deb` paketleme ve kurulum belgesi | Melih | `packaging/debian/*`, `README.md` |

Ortak hazırlananlar: proje önerisi, bu teknik rapor, demo senaryosu ve video.

## 8.2 Nasıl birlikte çalışıldı

- **Sürüm kontrolü:** Proje GitHub'da (`muhammtkaya/Pardus-Z-Perf`) geliştirildi.
  Her değişiklik ayrı bir dalda (`belge/...`, `duzeltme/...`, `olcum/...`) hazırlanıp
  `main`'e **pull request** ile alındı (PR #1–#15). Böylece her değişiklik
  birleştirilmeden önce diğer üye tarafından incelendi.
- **Karşılıklı kod incelemesi:** Üyeler birbirlerinin kodunu inceledi; örneğin cgroup
  yerleşimini düzelten PR #1 (B-M11) hem servis hem IPC/polkit tarafını etkilediği için
  birlikte ele alındı.
- **Bulgu kaydı:** Çalışan koddan ve canlı testlerden çıkan bulgular
  [docs/bulgular.md](../bulgular.md) içinde ortak tutuldu (B-M01…B-M20); teknik raporun
  "Gerçekleştirim" ve "Sonuç ve kısıtlar" bölümlerinin kaynağı budur.
- **Test ve doğrulama:** Her haftanın işlevi Pardus 25.2 üzerinde test edildi; ölçümler
  sanal makinede alınıp birlikte yorumlandı.

## 8.3 Kişisel katkı özetleri

> Her üye, projeye kendi bakışından bir paragraf yazar: üstlendiği bileşen, karşılaştığı
> en önemli teknik zorluk ve nasıl çözdüğü. (Aşağıdaki metinler taslaktır; her üye kendi
> cümleleriyle gözden geçirmelidir.)

**Muhammed Furkan Kaya.** Projede kullanıcı tarafındaki odak ajanını (`src/agent`)
üstlendim: libwnck ile odaktaki pencereyi ve PID'ini izleyip servise bildiren,
bağlantı koptuğunda birkaç saniyede bir yeniden bağlanıp son odağı tekrar gönderen ve
servisten gelen dondurma/çözme olaylarını masaüstü bildirimine çeviren bileşen. Denetim
arayüzünü (GTK 3) de geliştirdim; servisin C tarafındaki politika ve cgroup modüllerinde
Melih'le birlikte çalıştım. En öğretici bulgu benim için **B-M19** oldu: donmuş görünen
bir uygulamaya hâlâ yazılabiliyordu, çünkü panel menüsüne tıklanınca panel eklenti süreci
(`wrapper-2.0`) bir uygulama gibi yönetime alınıyor, menüden açılan uygulamalar da onun
donmuş grubunu miras alıyordu. Çözümü ajan tarafında, görev çubuğunda görünmeyen ve
panel/masaüstü/menü tipindeki pencereleri bildirmeyecek biçimde `focus.py`'de filtreleyerek
yaptık. Bu bulgu, cgroup v2'de bir sürecin ait olduğu grubun davranışı nasıl belirlediğini
bana somut olarak gösterdi.

**Melih Türker.** Projede C arka plan servisinin çekirdeğini (olay döngüsü, PSI, zram,
IPC sunucusu, profiller), oturum/kimlik düzeltmesini (B-M11) ve test–ölçüm düzeneğini
üstlendim: birim testleri, bellek baskısını masaüstünü kilitlemeden üreten uçtan uca test
(`pressure-e2e.sh`), ölçüm sürücüsü (`run.sh`) ve analiz/grafik betikleri (`analyze.py`).
zram'siz, yalnız-zram ve zperfd senaryolarını (A–D) aynı koşullarda karşılaştırıp
sonuçları yorumladım. En öğretici ders benim için ölçüm yönteminin kendisi oldu
(**B-M15**): ağır baskı altında p95 gibi yüzdelikler yanıltıcıydı, çünkü en çok takılan
çalıştırma en az örneği üretiyordu; bu yüzden asıl ölçüt olarak toplam takılma süresini
aldık. Ayrıca ölçüm toplayıcısının her saniye süreç açmasının (fork) ağır baskıda veriyi
bozduğunu görüp toplayıcıyı yalnızca bash yerleşikleriyle çalışacak biçimde yeniden yazdım.
Bu çalışmada Claude'dan yararlandım: ölçüm ve analiz betiklerini, servisteki son
düzeltmeleri ve teşhisleri Claude ile birlikte geliştirdim; her değişikliği Pardus'ta
çalıştırıp sonucunu doğruladım (ayrıntı: Bölüm 10.3).
