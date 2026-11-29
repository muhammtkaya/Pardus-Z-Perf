/* SPDX-License-Identifier: GPL-3.0-or-later */
#include "log.h"

#include <stdarg.h>
#include <stdio.h>
#include <time.h>

static log_level_t g_max_level = LOG_INFO_;

void log_set_level(log_level_t max_level)
{
    g_max_level = max_level;
}

void log_msg(log_level_t level, const char *fmt, ...)
{
    if (level > g_max_level)
        return;

    /* systemd journald, stderr satirinin basindaki "<N>" onekini oncelik
     * olarak yorumlar. Terminalden calistirildiginda zararsizdir. */
    fprintf(stderr, "<%d>", (int)level);

    /* Monoton zaman damgasi (sn, servis baslangicindan): olcer verisiyle
     * hizalamak ve bloke olan adimlari gormek icin (B-M17). */
    static struct timespec t0;
    struct timespec now;
    clock_gettime(CLOCK_MONOTONIC, &now);
    if (t0.tv_sec == 0 && t0.tv_nsec == 0)
        t0 = now;
    fprintf(stderr, "[%7.3f] ", (double)(now.tv_sec - t0.tv_sec)
                                + (now.tv_nsec - t0.tv_nsec) / 1e9);

    va_list ap;
    va_start(ap, fmt);
    vfprintf(stderr, fmt, ap);
    va_end(ap);

    fputc('\n', stderr);
    fflush(stderr);
}
