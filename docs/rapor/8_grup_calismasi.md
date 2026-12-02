# 8. Grup Çalışması

## 8.1 Görev dağılımı

Geliştirme görevleri iki üye arasında bölündü; servisin cgroup ve politika tarafı
birlikte geliştirildi.

- **Muhammed Furkan Kaya** — kullanıcı tarafındaki Python bileşenleri: odak ajanı
  (`src/agent/`: libwnck ile odak izleme, soket istemcisi ve yeniden bağlanma,
  masaüstü bildirimleri) ve GTK 3 denetim arayüzü (`src/gui/`).
- **Melih Türker** — C arka plan servisinin çekirdeği (`src/zperfd/`: olay döngüsü,
  PSI izleme, zram kurulumu, Unix soket sunucusu, profiller), oturum/kimlik düzeltmesi
  ve polkit yetkilendirmesi, `.deb` paketleme; test düzeneği, ölçümler ve veri analizi
  (`tests/`).
- **Ortak** — politika motoru, kurban seçimi ve cgroup taşıma/dondurma modülleri
  (`policy.c`, `cgroup.c`, `applist.c`); ayrıca proje önerisi, bu teknik rapor, demo
  senaryosu ve video.

## 8.2 Nasıl birlikte çalışıldı

Proje GitHub'da geliştirildi. Her değişiklik ayrı bir dalda hazırlanıp `main`'e
**pull request** ile alındı; böylece her değişiklik birleştirilmeden önce diğer üye
tarafından incelendi. Her haftanın işlevi Pardus 25.2 üzerinde test edildi; ölçümler
sanal makinede alınıp sonuçlar birlikte yorumlandı. İki üye de birbirinin kodunu
inceledi; örneğin cgroup yerleşimini düzelten değişiklik hem servis hem
IPC/polkit tarafını etkilediği için birlikte ele alındı.

## 8.3 Kişisel katkı özetleri

**Muhammed Furkan Kaya.** Kullanıcı tarafındaki odak ajanını üstlendim: libwnck ile
odaktaki pencereyi ve PID'ini izleyip servise bildiren, bağlantı koptuğunda birkaç
saniyede bir yeniden bağlanıp son odağı tekrar gönderen ve servisten gelen
dondurma/çözme olaylarını masaüstü bildirimine çeviren bileşen. Denetim arayüzünü
(GTK 3) de geliştirdim ve servisin politika/cgroup modüllerinde Melih'le birlikte
çalıştım. Benim için en öğretici an, donmuş görünen bir uygulamaya hâlâ
yazılabildiğini fark ettiğimiz durumdu: panel menüsüne tıklanınca panel eklenti süreci
bir uygulama gibi yönetime alınıyor, menüden açılan uygulamalar da onun donmuş grubunu
miras alıyordu. Çözümü ajan tarafında, panel/masaüstü/menü pencerelerini bildirmemek
biçiminde yaptık. Bu, cgroup v2'de bir sürecin ait olduğu grubun davranışını nasıl
belirlediğini bana somut olarak gösterdi.

**Melih Türker.** C arka plan servisinin çekirdeğini (olay döngüsü, PSI, zram, IPC
sunucusu, profiller), oturum/kimlik düzeltmesini ve test–ölçüm düzeneğini üstlendim:
birim testleri, bellek baskısını masaüstünü kilitlemeden üreten uçtan uca test,
ölçüm sürücüsü ve analiz/grafik betikleri. zram'siz, yalnız-zram ve Z-Performans
senaryolarını aynı koşullarda karşılaştırıp sonuçları yorumladım. Benim için en
öğretici ders ölçüm yönteminin kendisi oldu: ağır baskı altında yüzdelik ölçütler
(p95) yanıltıcıydı, çünkü en çok takılan çalıştırma en az örneği üretiyordu; bu yüzden
asıl ölçüt olarak toplam takılma süresini aldım. Ayrıca ölçüm toplayıcısının baskı
altında veriyi bozduğunu görüp onu yeniden yazdım.
