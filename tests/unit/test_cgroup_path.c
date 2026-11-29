/* SPDX-License-Identifier: GPL-3.0-or-later
 * cgroup_user_slice_of() birim testi (root ve gercek cgroup gerekmez).
 * Uygulama cgroup'larinin hangi kullanici diliminin altina acilacagini bu
 * fonksiyon belirler; yanlis olursa surec oturumdan kopar ve polkit reddeder.
 * Derleme:
 *   gcc -std=c11 -D_GNU_SOURCE -I src/zperfd tests/unit/test_cgroup_path.c \
 *       src/zperfd/cgroup.c src/zperfd/util.c src/zperfd/log.c -o /tmp/test_cgroup_path
 */
#include "cgroup.h"

#include <stdio.h>
#include <string.h>

static int fails = 0;

static void expect(const char *in, const char *want)
{
    char out[128] = "";
    int rc = cgroup_user_slice_of(in, out, sizeof(out));
    int ok = want ? (rc == 0 && strcmp(out, want) == 0) : (rc != 0);
    printf("  %-4s %-58s -> %s\n", ok ? "OK" : "FAIL", in ? in : "(NULL)",
           rc == 0 ? out : "(dilim yok)");
    if (!ok)
        fails++;
}

int main(void)
{
    printf("== cgroup_user_slice_of ==\n");
    expect("/user.slice/user-1000.slice/session-2.scope", "/user.slice/user-1000.slice");
    expect("/user.slice/user-1000.slice/zperf/app-mousepad", "/user.slice/user-1000.slice");
    expect("/user.slice/user-1000.slice", "/user.slice/user-1000.slice");
    expect("/user.slice/user-42.slice/user@42.service/app.slice/x.scope", "/user.slice/user-42.slice");
    expect("/zperf.slice/app-xfce4-terminal", NULL);      /* B-14'teki konum */
    expect("/system.slice/lightdm.service", NULL);
    expect("/", NULL);
    expect("/user.slice/user-.slice/session-2.scope", NULL);
    expect("/user.slice/user-1000.sliceX/session-2.scope", NULL);
    expect("/user.slice/user-abc.slice", NULL);
    expect(NULL, NULL);

    /* Kucuk tampon: tasma yerine hata */
    char tiny[8];
    if (cgroup_user_slice_of("/user.slice/user-1000.slice/s", tiny, sizeof(tiny)) == 0) {
        printf("  FAIL kucuk tampon kabul edildi\n");
        fails++;
    } else {
        printf("  OK   kucuk tampon reddedildi\n");
    }

    printf(fails == 0 ? "PASS\n" : "BASARISIZ (%d)\n", fails);
    return fails == 0 ? 0 : 1;
}
