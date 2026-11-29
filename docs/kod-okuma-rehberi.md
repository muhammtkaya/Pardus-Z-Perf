# Kod Okuma Rehberi

Bu rehber, projedeki C ve Python kaynağını okurken "her fonksiyonu bilmiyorum"
duygusunu aşmak içindir. Amaç ezber değil; **bilmediğin ismi anında takip etme**
alışkanlığıdır. Kıdemli geliştiriciler de her fonksiyonu ezbere bilmez — sadece
hızlı takip ederler.

## Temel ilke: Tanıma değil, izleme

Bir kod bloğu karmaşık görünüyorsa, sebebi genelde mantığın zorluğu değil,
içindeki birkaç ismin ne yaptığını bilmemendir. O isimleri çözünce blok
çoğu zaman basitleşir.

Örnek — `src/zperfd/main.c` içindeki `report_pressure`:

```c
static int report_pressure(const char *reason)
{
    char buf[512];                               // 1) Boş metin tamponu ayır
    if (psi_read_current(buf, sizeof(buf)) < 0)  // 2) /proc/pressure/memory oku
        return -1;                               //    okunamazsa hata ile çık
    double some = psi_avg10(buf, PSI_SOME);      // 3) "some avg10" yüzdesi
    double full = psi_avg10(buf, PSI_FULL);      // 4) "full avg10" yüzdesi
    int tier = classify_tier(some, full);        // 5) Hangi kademe? (0/1/2)
    LOGI("%s | some=%.2f%% full=%.2f%% -> KADEME %d", reason, some, full, tier);
    return tier;                                 // 6) Kademeyi döndür
}
```

İçindeki dört isim (`psi_read_current`, `psi_avg10`, `classify_tier`, `LOGI`)
çözülünce fonksiyon "oku → hesapla → logla → döndür"den ibarettir.

## Beş adımlı yöntem

### 1. İsmi üç kategoriye böl

Bir isim görünce kendine sor:

- **(a) C standart kütüphanesi** — `sscanf`, `open`, `write`, `snprintf`,
  `malloc`, `strstr`. Her yerde aynıdır.
- **(b) İşletim sistemi / Linux** — `epoll_wait`, `signalfd`, `/proc/...`,
  `cgroup`. Linux'a özgüdür.
- **(c) Bu projenin kendi kodu** — `psi_avg10`, `classify_tier`,
  `policy_on_tier`, `LOGI`. Sadece bu depoda tanımlıdır.

Sadece **(c)** kategorisini bu repoda bulabilirsin. (a) ve (b) için harici
referans (aşağıya bak) gerekir.

### 2. Tanıma git (Go to Definition)

VS Code'da bir fonksiyon isminin üstüne gel, **F12** bas — seni tanımına
götürür. Okuduktan sonra **Alt + ←** ile geri dön. Ezber yok, sadece takip.

- `psi_avg10` → `src/zperfd/psi.c`
- `classify_tier` → `src/zperfd/main.c`

### 3. Önce `.h`, sonra `.c`

Her `.c` dosyasının bir başlık (`.h`) eşi vardır (`psi.c` ↔ `psi.h`).
Başlık dosyası fonksiyonların **sözleşmesini** ve bu projede Türkçe
açıklamalarını içerir: "ne sunuyor" sorusunun cevabı oradadır. "Nasıl
yapıyor" ise `.c` dosyasındadır. Bir modülü anlamaya daima `.h`'den başla.

### 4. Dıştan içe, tek seviye in

Bir fonksiyonu anlamak için içindeki çağrıların **ne döndürdüğünü** bilmen
yeter; nasıl yaptıklarını o an bilmen gerekmez. Merak ettiğin bir tanesi
olursa **bir seviye** in, okur, geri çıkarsın. Hepsine aynı anda dalma —
kaybolursun.

### 5. Standart/OS fonksiyonları için referans

- Linux terminalinde (Pardus): `man sscanf`, `man 2 open`, `man epoll_wait`.
  "2" numarası sistem çağrısı bölümüdür.
- `/proc/...` dosyaları için: `man 5 proc`.
- Tahmin etme — `man`'e sor.

## Somut bir yürüyüş örneği

Diyelim `classify_tier`'i anlamak istiyorsun:

1. `src/zperfd/main.c` içinde `classify_tier`'e F12.
2. İçinde `profile_current()` çağrısını görürsün → ona F12 → bir profil
   yapısı (eşik yüzdeleri) döndürdüğünü anlarsın.
3. Geri dön. Artık `some >= pf->tier2_some_pct` satırının "ölçülen yüzde,
   profilin 2. kademe eşiğini geçti mi?" demek olduğunu görürsün.
4. Çıktın: fonksiyon sadece eşik karşılaştırmasıyla 0/1/2 döndürüyor.

## Hatırlatma

- Karmaşık görünen her blok, çözülmemiş birkaç isimden ibarettir.
- Bir oturumda her şeyi anlamaya çalışma; bir yolu (çağrı zincirini) takip et.
- Anladığın her modülü bir cümleyle not al; zamanla harita kafanda oluşur.
