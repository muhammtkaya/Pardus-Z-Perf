# 6. Gerçekleştirim

## 6.1 Baskının sınıflandırılması ve politika

Servis, `/proc/pressure/memory`'ye düşük eşikli bir PSI tetikleyicisi yazıp `epoll`
ile bekler. Baskı tetikleyiciyi aşınca uyanır, `avg10` değerlerini okur ve profildeki
eşiklere göre kademe belirler:

- **Kademe 1 — proaktif sıkıştırma.** Odakta olmayan uygulamaların cgroup'larına
  küçük adımlarla `memory.reclaim` yazılır; çekirdek soğuk sayfaları seçip zram'e
  taşır.
- **Kademe 2 — dondurma.** En uygun kurban seçilir, **önce canlıyken sıkıştırılır,
  sonra dondurulur.** Odaktaki uygulama ve "asla dondurma" işaretliler atlanır.
- **Çözme.** Kullanıcı bir uygulamaya döndüğünde (odak bildirimi) uygulama hemen
  çözülür. Uzun süre donuk kalan uygulama, profildeki süre dolunca ve baskı düşünce
  periyodik çözülür. Arayüzdeki "Çöz" ile elle çözülen uygulama 60 sn boyunca yeniden
  kurban seçilmez.

**Kurban seçimi.** Odakta olmayan adaylar arasından o an en çok bellek kullanan
(`memory.current`) seçilir. Aday değildir: odaktaki uygulama, donmuş olanlar, "asla
dondurma" işaretliler ve elle çözülmenin ardından 60 sn içindekiler. Aşama 1
önerisinde "en uzun süredir odaksız **ve** en çok bellek kullanan" denmişti; bunu
bilinçli olarak sadeleştirdik: odak geçmişini tutmak ek durum gerektirir, oysa
baskıyı en hızlı düşüren seçim zaten o an en çok bellek tutan adaydır.

## 6.2 Gerçekleştirimde karşılaşılan başlıca teknik kararlar

Çalışan koddan ve Pardus üzerindeki testlerden, öneride öngörmediğimiz birkaç çekirdek
davranışı öğrendik. Bunlar tasarımı doğrudan etkiledi:

- **PSI eşiği pencerenin en çok ~%10'u olabilir.** Yüksek bir eşik (örn. "avg10 ≥ %25")
  doğrudan tetikleyici olarak yazılamıyor. Çözüm: düşük eşikli bir "uyandırma"
  tetikleyicisi kurulur, servis uyanınca `avg10`'u okuyup kademeyi kendisi hesaplar.

- **Uygulama, belleğini ayırmadan önce cgroup'una konmalı.** cgroup v2'de bir süreç
  taşındığında önceden ayırdığı sayfalar yeni gruba yüklenmez; o uygulamanın belleği
  0 görünür ve reclaim işe yaramaz. Bu yüzden uygulama **ilk odakta**, henüz bellek
  ayırmadan grubuna alınır. (Dondurma her koşulda çalışır; bu yalnızca reclaim'in
  kapsamını etkiler.)

- **Servis kendini dondurmamalı.** zperfd, odaktaki uygulamanın terminalinden
  başlatıldığında onun süreç ağacını taşırken kendini de taşıyabiliyor, grup donunca
  kendini donduruyordu. Artık servis kendi sürecini hiçbir uygulama grubuna taşımaz.

- **Donmuş gruba reclaim yazmamalı.** Donmuş bir cgroup'a senkron `memory.reclaim`
  yazmak tek thread'li olay döngüsünü bloke edebilir. Bu yüzden kademe 2 sırası
  "önce (canlıyken) sıkıştır, sonra dondur" biçimindedir.

- **cgroup yolu kimlik de taşır.** İlk tasarımda uygulamalar kök düzeyde bir dilime
  taşınıyordu; Pardus'ta denendiğinde arayüzden gelen polkit istekleri reddedildi.
  Neden: logind ve polkit, bir sürecin hangi oturuma ait olduğunu cgroup yolundan
  belirler; kullanıcının kendi diliminin dışına taşınan süreç "etkin yerel oturum"
  sayılmıyor. Çözüm: uygulamalar kullanıcının kendi dilimi altında
  (`user.slice/user-<uid>.slice/zperf/app-<ad>`) yönetilir ve serbest bırakılırken
  eski oturum gruplarına geri konur. Bu, projenin en öğretici bulgularından biri oldu:
  cgroup yolu yalnızca kaynak denetimi değil, oturum ve kimlik bilgisi de taşır.

- **Yalnız odaktaki gerçek uygulamalar yönetilmeli.** Donmuş görünen bir uygulamaya
  hâlâ yazılabildiği görüldü; çünkü panel menüsüne tıklamak panel eklenti sürecini bir
  uygulama gibi yönetime alıyor, menüden açılan uygulamalar da onun grubunu miras
  alıyordu. Ajan artık görev çubuğunda görünmeyen ve panel/masaüstü/menü tipindeki
  pencereleri bildirmez; servis de aynı adla yeni bir süreç gelince onu da uygulamanın
  grubuna taşır.

## 6.3 Profiller ve güvenlik

Profiller; kademe eşiklerinin, reclaim adım boyutlarının ve en uzun donukluk süresinin
birer birleşimidir (`src/zperfd/profile.c`; kuruluysa `/etc/zperf/profiles/` ile
geçersiz kılınır), çalışma zamanında IPC ile değiştirilir.

Güvenlik ve sağlamlık önlemleri: `focus` komutu yalnızca istemcinin **kendi**
süreçleri için kabul edilir (başkasının sürecini dondurtma engeli); çıkışta tüm
donmuş uygulamalar çözülür ve eski gruplarına konur; `SIGKILL`/çökme durumunda systemd
servis durduktan sonra bir temizlik adımı çalıştırır; önceki çökmeden kalan donmuş
gruplar açılışta çözülür. Servis, baskı altında ayakta kalmak için sayfalarını bellekte
kilitler ve önceliğini yükseltir (yine de sistem-geneli kilitlenmelerde çalışamaz;
Bölüm 7.4).
