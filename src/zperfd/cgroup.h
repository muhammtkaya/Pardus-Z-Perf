/* SPDX-License-Identifier: GPL-3.0-or-later
 * cgroup.h: cgroup v2 ile uygulama ayirma, dondurma ve bellek geri kazanimi.
 *
 * Pardus 25.0 XFCE'de tum uygulamalar oturumun tek cgroup'unda calisir; tek
 * bir uygulamayi dondurmak icin once onu ayirmak gerekir. Bu modul her
 * uygulama icin, uygulamanin SAHIBI KULLANICININ DILIMI altinda bir cgroup acar
 * (/sys/fs/cgroup/user.slice/user-<uid>.slice/zperf/app-<ad>), surec agacini
 * oraya tasir, cgroup.freeze ile dondurur ve memory.reclaim ile soguk sayfalari
 * zram'e iter.
 *
 * Neden kullanici dilimi? (test bulgusu) logind ve polkit surecin kullanicisini
 * ve oturumunu cgroup yolundan cikarir. Kok duzeydeki /sys/fs/cgroup/zperf.slice'a
 * tasinan surec hicbir oturuma baglanamiyor ve polkit isteklerini reddediyordu
 * (arayuzden ayar degistirme "yetki-yok"). Kullanici dilimi altinda kalan surec
 * icin polkit izin veriyor (Pardus 25.2'de pkcheck ile dogrulandi). Kullanici
 * diliminde olmayan surecler (or. sistem surecleri) icin eski taban
 * /sys/fs/cgroup/zperf.slice kullanilir.
 *
 * Her uygulamanin tasinmadan onceki cgroup'u kaydedilir; uygulama birakilirken
 * surecleri oraya (normalde session-N.scope) geri konur ki oturuma geri donsun.
 *
 * GUVENLIK: Servis cokse/kapansa bile donmus uygulama kalmamalidir; bu yuzden
 * cikista cgroup_cleanup_all() TUM alt cgroup'lari cozer, cgroup_init() de
 * onceki bir calismadan kalanlari cozer.
 */
#ifndef ZPERF_CGROUP_H
#define ZPERF_CGROUP_H

#include <stddef.h>
#include <sys/types.h>

/* cgroup v2'yi dogrular ve onceki bir calismadan (cokme) kalmis uygulama
 * cgroup'larini cozup sureclerini oturumlarina geri koyar. Taban dizinler
 * uygulama olusturulurken acilir. 0 basarili, -1 hata. */
int cgroup_init(void);

/* Bir uygulama cgroup'u olusturur. Yer, owner surecinin su anki cgroup'una gore
 * secilir: user-<uid>.slice altindaysa <o dilim>/zperf/app-<name>, degilse
 * zperf.slice/app-<name>. owner'in su anki cgroup'u "eski yer" olarak kaydedilir.
 * Zaten varsa 0. */
int cgroup_app_create(const char *name, pid_t owner);

/* "/user.slice/user-<uid>.slice/..." bicimindeki bir cgroup yolundan kullanici
 * dilimini ("/user.slice/user-<uid>.slice") cikarir. Bicime uymuyorsa -1.
 * (Ic yardimci; birim testi icin disari acik.) */
int cgroup_user_slice_of(const char *cg, char *out, size_t len);

/* Tek bir sureci uygulama cgroup'una tasir. */
int cgroup_app_move_pid(const char *name, pid_t pid);

/* root sureci ve tum alt soyunu (/proc taranarak) cgroup'a tasir.
 * Cok surecli uygulamalar (tarayicilar) icin. Tasinan surec sayisini doner. */
int cgroup_app_move_tree(const char *name, pid_t root);

/* Uygulama cgroup'unu dondurur (on=1) veya cozer (on=0). */
int cgroup_app_freeze(const char *name, int on);

/* cgroup.events icindeki "frozen 1" durumunu okur: 1 donmus, 0 degil, -1 hata. */
int cgroup_is_frozen(const char *name);

/* memory.current (su an kullanilan bellek, bayt); -1 hata. */
long long cgroup_app_mem_current(const char *name);

/* memory.reclaim'e <bytes> yazarak soguk sayfalari geri kazandirir. */
int cgroup_app_reclaim(const char *name, unsigned long long bytes);

/* Uygulamayi cozer, sureclerini eski cgroup'larina geri tasir ve cgroup'u
 * siler. Eski yer artik yoksa kullanicinin bir session-*.scope'u kullanilir;
 * kullanici dilimi disindaki (eski taban) uygulamalar kok cgroup'a tasinir. */
int cgroup_app_destroy(const char *name);

/* TUM app-* cgroup'larini (kayitli olanlar + kullanici dilimlerinde ve eski
 * tabanda kalanlar) cozer ve temizler. Kapanista/cokuste cagrilir; geriye
 * donmus uygulama birakmaz. */
void cgroup_cleanup_all(void);

#endif /* ZPERF_CGROUP_H */
