/* SPDX-License-Identifier: GPL-3.0-or-later */
#include "cgroup.h"
#include "util.h"
#include "log.h"

#include <dirent.h>
#include <errno.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <unistd.h>

#define CG_ROOT        "/sys/fs/cgroup"
/* Kullanici dilimi disindaki surecler icin eski taban (sistem surecleri vb.). */
#define CG_LEGACY_BASE CG_ROOT "/zperf.slice"
/* Kullanici diliminin altindaki taban: user-<uid>.slice/zperf. Adi bilerek
 * ".slice"/".scope" ile bitmez; systemd ve logind onu bir birim sanmasin. */
#define CG_USER_SUBDIR "zperf"
#define CG_MAX_APPS    128

/* Neden kullanici dilimi? Bkz. cgroup.h (polkit/logind test bulgusu). */

typedef struct {
    int  used;
    char name[64];
    char dir[256];    /* uygulama cgroup'unun tam yolu (/sys/fs/cgroup/...) */
    char orig[256];   /* tasinmadan onceki cgroup yolu ("/user.slice/..."); "" = bilinmiyor */
} cg_app_t;

static cg_app_t g_apps[CG_MAX_APPS];

static cg_app_t *rec_find(const char *name)
{
    for (int i = 0; i < CG_MAX_APPS; i++)
        if (g_apps[i].used && strcmp(g_apps[i].name, name) == 0)
            return &g_apps[i];
    return NULL;
}

static cg_app_t *rec_new(const char *name)
{
    for (int i = 0; i < CG_MAX_APPS; i++) {
        if (!g_apps[i].used) {
            memset(&g_apps[i], 0, sizeof(g_apps[i]));
            g_apps[i].used = 1;
            snprintf(g_apps[i].name, sizeof(g_apps[i].name), "%s", name);
            return &g_apps[i];
        }
    }
    return NULL;
}

/* app-<name> icin tam sysfs yolunu uretir. Kayitli uygulamada kaydedilen
 * dizin, kayitsizda (or. eski calismadan kalan) eski taban kullanilir. */
static void app_path(char *buf, size_t len, const char *name, const char *attr)
{
    const cg_app_t *r = rec_find(name);
    if (r) {
        if (attr)
            snprintf(buf, len, "%s/%s", r->dir, attr);
        else
            snprintf(buf, len, "%s", r->dir);
    } else if (attr) {
        snprintf(buf, len, CG_LEGACY_BASE "/app-%s/%s", name, attr);
    } else {
        snprintf(buf, len, CG_LEGACY_BASE "/app-%s", name);
    }
}

int cgroup_user_slice_of(const char *cg, char *out, size_t len)
{
    static const char pfx[] = "/user.slice/user-";
    if (!cg || strncmp(cg, pfx, sizeof(pfx) - 1) != 0)
        return -1;
    const char *p = cg + sizeof(pfx) - 1;
    const char *q = p;
    while (*q >= '0' && *q <= '9')
        q++;
    if (q == p || strncmp(q, ".slice", 6) != 0 || (q[6] != '/' && q[6] != '\0'))
        return -1;
    size_t n = (size_t)(q + 6 - cg);
    if (n + 1 > len)
        return -1;
    memcpy(out, cg, n);
    out[n] = '\0';
    return 0;
}

/* /proc/<pid>/cgroup icindeki "0::<yol>" satirindan yolu okur. */
static int pid_cgroup(pid_t pid, char *out, size_t len)
{
    char path[64], buf[1024];
    snprintf(path, sizeof(path), "/proc/%d/cgroup", (int)pid);
    if (util_read_str(path, buf, sizeof(buf)) < 0)
        return -1;
    const char *p = strstr(buf, "0::");
    if (!p)
        return -1;
    p += 3;
    size_t n = strcspn(p, "\n");
    if (n == 0 || n + 1 > len)
        return -1;
    memcpy(out, p, n);
    out[n] = '\0';
    return 0;
}

/* Yol bir zperf uygulama cgroup'u mu? (eski yer olarak kaydedilmemeli) */
static int is_zperf_app_path(const char *cg)
{
    return strstr(cg, "/" CG_USER_SUBDIR "/app-") != NULL ||
           strncmp(cg, "/zperf.slice", 12) == 0;
}

/* Taban dizini acar ve alt uygulamalarda memory.* dosyalarinin (reclaim/
 * current) olmasi icin alt agac denetimine memory ekler. Freezer cekirdek
 * cekirdegindedir, denetleyici gerektirmez; bu adim basarisiz olsa da
 * dondurma calismaya devam eder. */
static int ensure_base(const char *base)
{
    if (mkdir(base, 0755) != 0 && errno != EEXIST) {
        LOGE("%s olusturulamadi: %s", base, strerror(errno));
        return -1;
    }
    char ctl[300];
    snprintf(ctl, sizeof(ctl), "%s/cgroup.subtree_control", base);
    if (util_write_str(ctl, "+memory") != 0)
        LOGW("%s: memory denetleyicisi etkinlestirilemedi (%s); "
             "dondurma calisir, memory.reclaim calismayabilir.",
             base, strerror(errno));
    return 0;
}

static void cleanup_leftovers(void);

int cgroup_init(void)
{
    /* cgroup v2 mi? (birlesik hiyerarsi) */
    if (!util_exists(CG_ROOT "/cgroup.controllers")) {
        LOGE("cgroup v2 bulunamadi (%s yok).", CG_ROOT "/cgroup.controllers");
        return -1;
    }

    /* Onceki bir calisma coktuyse donmus uygulama kalmis olabilir: coz ve
     * sureclerini oturumlarina geri koy. */
    cleanup_leftovers();

    LOGI("cgroup tabani: uygulamalar sahiplerinin dilimi altinda "
         "(user-<uid>.slice/" CG_USER_SUBDIR "/app-<ad>)");
    return 0;
}

int cgroup_app_create(const char *name, pid_t owner)
{
    if (rec_find(name))
        return 0;
    if (strlen(name) >= sizeof(g_apps[0].name)) {
        LOGW("uygulama adi cok uzun: %s", name);
        return -1;
    }

    /* Sahibin su anki cgroup'u hem tabani (hangi kullanici dilimi) hem de
     * birakilirken geri donulecek yeri belirler. */
    char cur[256] = "", slice[128], base[256];
    int have_cur = owner > 0 && pid_cgroup(owner, cur, sizeof(cur)) == 0;

    int n;
    if (have_cur && cgroup_user_slice_of(cur, slice, sizeof(slice)) == 0) {
        n = snprintf(base, sizeof(base), CG_ROOT "%s/" CG_USER_SUBDIR, slice);
    } else {
        LOGW("app-%s: sahibi (pid %d) bir kullanici diliminde degil; "
             "eski taban kullaniliyor (%s)", name, (int)owner, CG_LEGACY_BASE);
        n = snprintf(base, sizeof(base), "%s", CG_LEGACY_BASE);
    }
    if (n < 0 || (size_t)n >= sizeof(base) || ensure_base(base) != 0)
        return -1;

    cg_app_t *r = rec_new(name);
    if (!r) {
        LOGW("en fazla %d uygulama cgroup'u yonetilebilir", CG_MAX_APPS);
        return -1;
    }
    n = snprintf(r->dir, sizeof(r->dir), "%s/app-%s", base, name);
    if (n < 0 || (size_t)n >= sizeof(r->dir)) {
        r->used = 0;
        return -1;
    }
    /* Sahip zaten bir zperf cgroup'undaysa (or. servis yeniden basladi) eski
     * yer bilinmiyor; birakilirken yedek yol kullanilir. */
    if (have_cur && !is_zperf_app_path(cur))
        snprintf(r->orig, sizeof(r->orig), "%s", cur);

    if (mkdir(r->dir, 0755) != 0 && errno != EEXIST) {
        LOGE("%s olusturulamadi: %s", r->dir, strerror(errno));
        r->used = 0;
        return -1;
    }
    LOGD("app-%s cgroup'u: %s (eski yer: %s)", name, r->dir,
         r->orig[0] ? r->orig : "bilinmiyor");
    return 0;
}

int cgroup_app_move_pid(const char *name, pid_t pid)
{
    char path[256], val[32];
    app_path(path, sizeof(path), name, "cgroup.procs");
    snprintf(val, sizeof(val), "%d", (int)pid);
    if (util_write_str(path, val) != 0) {
        LOGW("PID %d, app-%s'e tasinamadi: %s", (int)pid, name, strerror(errno));
        return -1;
    }
    return 0;
}

/* /proc/<pid>/stat icinden ebeveyn PID'i okur; hata halinde -1. */
static pid_t parent_of(pid_t pid)
{
    char path[64], buf[512];
    snprintf(path, sizeof(path), "/proc/%d/stat", (int)pid);
    if (util_read_str(path, buf, sizeof(buf)) < 0)
        return -1;
    /* Bicim: pid (comm) state ppid ...  comm parantez icerebilir, sondan ara. */
    char *rp = strrchr(buf, ')');
    if (!rp)
        return -1;
    int state;
    int ppid = -1;
    if (sscanf(rp + 1, " %c %d", (char *)&state, &ppid) < 2)
        return -1;
    return (pid_t)ppid;
}

int cgroup_app_move_tree(const char *name, pid_t root)
{
    int moved = 0;
    /* KRITIK: kendi surecimizi (zperfd) asla bir uygulama cgroup'una tasima.
     * Aksi halde, zperfd odaktaki uygulamanin bir alt sureci oldugunda (or.
     * test o uygulamanin terminalinden baslatildiginda) bu cgroup dondurulunca
     * SERVIS KENDINI DONDURUR ve tamamen kilitlenir (test bulgusu). */
    pid_t self = getpid();
    if (root == self)
        return 0;

    /* Once koku tasi. */
    if (cgroup_app_move_pid(name, root) == 0)
        moved++;

    /* /proc'u tarayip bu kokun soyundan gelen tum surecleri tasi.
     * Basit yaklasim: her surecin ebeveynini root'a kadar izle. */
    DIR *d = opendir("/proc");
    if (!d)
        return moved;

    struct dirent *e;
    while ((e = readdir(d)) != NULL) {
        char *end;
        long p = strtol(e->d_name, &end, 10);
        if (*end != '\0' || p <= 0 || (pid_t)p == root || (pid_t)p == self)
            continue;              /* kendi surecimizi tasima (bkz. yukarisi) */

        /* p'nin ata zincirinde root var mi? */
        pid_t cur = (pid_t)p;
        int depth = 0;
        int is_desc = 0;
        while (cur > 1 && depth++ < 64) {
            pid_t pp = parent_of(cur);
            if (pp == root) { is_desc = 1; break; }
            if (pp <= 1) break;
            cur = pp;
        }
        if (is_desc && cgroup_app_move_pid(name, (pid_t)p) == 0)
            moved++;
    }
    closedir(d);
    return moved;
}

int cgroup_app_freeze(const char *name, int on)
{
    char path[256];
    app_path(path, sizeof(path), name, "cgroup.freeze");
    if (util_write_str(path, on ? "1" : "0") != 0) {
        LOGW("app-%s %s islemi basarisiz: %s", name,
             on ? "dondurma" : "cozme", strerror(errno));
        return -1;
    }
    LOGI("app-%s %s", name, on ? "donduruldu" : "cozuldu");
    return 0;
}

int cgroup_is_frozen(const char *name)
{
    char path[256], buf[256];
    app_path(path, sizeof(path), name, "cgroup.events");
    if (util_read_str(path, buf, sizeof(buf)) < 0)
        return -1;
    char *p = strstr(buf, "frozen");
    if (!p)
        return -1;
    int v = 0;
    if (sscanf(p + strlen("frozen"), " %d", &v) != 1)
        return -1;
    return v;
}

long long cgroup_app_mem_current(const char *name)
{
    char path[256], buf[64];
    app_path(path, sizeof(path), name, "memory.current");
    if (util_read_str(path, buf, sizeof(buf)) < 0)
        return -1;
    long long v = -1;
    if (sscanf(buf, "%lld", &v) != 1)
        return -1;
    return v;
}

int cgroup_app_reclaim(const char *name, unsigned long long bytes)
{
    char path[256], val[32];
    app_path(path, sizeof(path), name, "memory.reclaim");
    snprintf(val, sizeof(val), "%llu", bytes);
    long t0 = util_now_ms();
    int wrc = util_write_str(path, val);
    long dt = util_now_ms() - t0;
    if (dt >= 200)   /* B-M17: reclaim yazimi ne kadar bloke ediyor? */
        LOGI("app-%s: reclaim %llu MB, %ld ms surdu", name, bytes >> 20, dt);
    if (wrc != 0) {
        /* EAGAIN: cekirdek istenen miktarin TAMAMINI geri kazanamadi ama
         * kismen basarmis olabilir (testle dogrulandi). Bu bir hata degil;
         * politika zaten kucuk adimlarla ilerledigi icin normaldir. */
        if (errno == EAGAIN) {
            LOGD("app-%s: reclaim kismi (istenen %llu bayt tam karsilanmadi).",
                 name, bytes);
            return 0;
        }
        LOGW("app-%s icin memory.reclaim basarisiz: %s", name, strerror(errno));
        return -1;
    }
    return 0;
}

/* Ayni kullanici diliminde bir session-*.scope bulur ve onun cgroup.procs
 * yolunu yazar (eski yer bilinmediginde yedek). Bulamazsa -1. */
static int session_procs_of(const char *slice, char *out, size_t len)
{
    char dirpath[256];
    snprintf(dirpath, sizeof(dirpath), CG_ROOT "%s", slice);
    DIR *d = opendir(dirpath);
    if (!d)
        return -1;
    int found = -1;
    struct dirent *e;
    while ((e = readdir(d)) != NULL) {
        size_t l = strlen(e->d_name);
        if (strncmp(e->d_name, "session-", 8) != 0 || l < 6 ||
            strcmp(e->d_name + l - 6, ".scope") != 0)
            continue;
        int n = snprintf(out, len, "%s/%s/cgroup.procs", dirpath, e->d_name);
        if (n > 0 && (size_t)n < len && util_exists(out)) {
            found = 0;
            break;
        }
    }
    closedir(d);
    return found;
}

/* Uygulama cgroup'undaki surecleri geri tasir (en iyi caba). Hedef sirasi:
 *  1) kaydedilen eski yer (normalde session-N.scope),
 *  2) ayni kullanici diliminde bir session-*.scope,
 *  3) eski tabandaki (kullanici dilimi disi) uygulamalar icin kok cgroup.
 * Hicbiri olmazsa surecler yerinde birakilir: kok cgroup'a tasimak onlari
 * oturumdan koparir ve polkit isteklerini bozar (test bulgusu). */
static void restore_procs(const char *app_dir, const char *orig)
{
    char procs[300], target[300] = "";
    snprintf(procs, sizeof(procs), "%s/cgroup.procs", app_dir);

    if (orig && orig[0]) {
        int n = snprintf(target, sizeof(target), CG_ROOT "%s/cgroup.procs", orig);
        if (n < 0 || (size_t)n >= sizeof(target) || !util_exists(target))
            target[0] = '\0';
    }
    if (!target[0]) {
        char slice[128];
        if (cgroup_user_slice_of(app_dir + strlen(CG_ROOT), slice, sizeof(slice)) == 0) {
            if (session_procs_of(slice, target, sizeof(target)) != 0)
                target[0] = '\0';
        } else {
            snprintf(target, sizeof(target), CG_ROOT "/cgroup.procs");
        }
    }

    char buf[8192];
    if (util_read_str(procs, buf, sizeof(buf)) < 0 || !buf[0])
        return;
    if (!target[0]) {
        LOGW("%s: surecler icin geri donulecek oturum bulunamadi; yerinde birakildi",
             app_dir);
        return;
    }
    int failed = 0;
    char *save = NULL;
    for (char *tok = strtok_r(buf, "\n", &save); tok;
         tok = strtok_r(NULL, "\n", &save)) {
        if (*tok && util_write_str(target, tok) != 0)
            failed++;
    }
    if (failed)
        LOGW("%s: %d surec %s yerine tasinamadi", app_dir, failed, target);
}

/* Dizin yoluyla: coz, surecleri geri tasi, sil. */
static int destroy_dir(const char *dir, const char *orig)
{
    char freeze[300];
    snprintf(freeze, sizeof(freeze), "%s/cgroup.freeze", dir);
    (void)util_write_str(freeze, "0");     /* GUVENLIK onceligi: once coz */
    restore_procs(dir, orig);              /* surecleri eski yerine geri koy */

    if (rmdir(dir) != 0 && errno != ENOENT) {
        LOGW("%s silinemedi: %s", dir, strerror(errno));
        return -1;
    }
    return 0;
}

int cgroup_app_destroy(const char *name)
{
    char dir[256];
    app_path(dir, sizeof(dir), name, NULL);
    cg_app_t *r = rec_find(name);
    int rc = destroy_dir(dir, r ? r->orig : "");
    if (r)
        r->used = 0;
    if (rc == 0)
        LOGD("app-%s birakildi", name);
    return rc;
}

/* Bir taban dizindeki tum app-* cgroup'larini coz ve sil (eski yer
 * bilinmiyor: yedek yol kullanilir). Bos kalan tabani da siler. */
static void cleanup_base(const char *base)
{
    DIR *d = opendir(base);
    if (!d)
        return;
    struct dirent *e;
    while ((e = readdir(d)) != NULL) {
        if (strncmp(e->d_name, "app-", 4) != 0)
            continue;
        char dir[300];
        snprintf(dir, sizeof(dir), "%s/%s", base, e->d_name);
        LOGW("Kalmis uygulama cgroup'u temizleniyor: %s", dir);
        (void)destroy_dir(dir, "");
    }
    closedir(d);
    (void)rmdir(base);                     /* bos degilse kalir; zararsiz */
}

/* Kayit disi kalanlar: eski taban + her kullanici dilimindeki zperf tabani. */
static void cleanup_leftovers(void)
{
    cleanup_base(CG_LEGACY_BASE);

    DIR *d = opendir(CG_ROOT "/user.slice");
    if (!d)
        return;
    struct dirent *e;
    while ((e = readdir(d)) != NULL) {
        if (strncmp(e->d_name, "user-", 5) != 0)
            continue;
        char base[300];
        snprintf(base, sizeof(base), CG_ROOT "/user.slice/%s/" CG_USER_SUBDIR, e->d_name);
        cleanup_base(base);
    }
    closedir(d);
}

void cgroup_cleanup_all(void)
{
    /* Once kayitli uygulamalar: eski yerleri biliniyor. */
    for (int i = 0; i < CG_MAX_APPS; i++)
        if (g_apps[i].used)
            (void)cgroup_app_destroy(g_apps[i].name);
    /* Sonra kayit disi kalanlar (silinemeyenler, onceki calismadan kalanlar). */
    cleanup_leftovers();
    LOGI("Tum uygulama cgroup'lari cozuldu ve temizlendi.");
}
