/* leonida-hose: the fuel hose of Leonida Fuel. A script cannot build the record the game wants for a rope, so this does.
   Event "leonida_slang3", payload a JSON string:
     "maak <piece 0-39> <entity a> <entity b> <x y z on a> <x y z on b> <length>"   entities as 32 hex digits
     "weg <piece>"                                                                  removes a piece
     "weg"                                                                          removes everything
   Answer: "leonida_slang_touw" "<piece> <rope, 32 hex digits>", so that the script can change its length,
   and "leonida_slang_stand" "goed" or "mislukt". No hooks, no files. */
#define PIECES 40
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <stdio.h>
#include <string.h>
#include "vise.h"
#define SV(s) ((vise_str_view_t){s,sizeof(s)-1})
typedef struct { uint64_t lo, hi; } handle;
static const vise_host_api_v1 *host;
static vise_handle_t sub;
static uint64_t make, drop, there;
static handle ropes[PIECES];

/* The records, as far as they are known. Everything else stays zero. */
#pragma pack(push, 1)
typedef struct {            /* one end of the rope */
    uint8_t a[0x80];
    handle entity;          /* 0x80 */
    uint8_t b[0x10];
    uint8_t has_entity;     /* 0xA0 */
    uint8_t c[0x0F];
    float at[3];            /* 0xB0, in the entity's own axes */
    uint8_t d[0x14];
    uint8_t has_offset;     /* 0xD0 */
    uint8_t e[0x0F];
} end_t;
typedef struct {            /* a script array: its address is 8 past a 16-byte boundary */
    uint8_t pad[8];
    uint8_t head[8];
    uint32_t count;         /* array + 0x08 */
    uint32_t a;
    uint32_t stride;        /* array + 0x10 */
    uint8_t b[0x14];
    end_t end[2];           /* array + 0x28 */
} ends_t;
typedef struct {
    uint8_t has_type, a[3];
    uint32_t type;          /* 0x04 */
    void *ends;             /* 0x08 */
    uint8_t has_length, b[3];
    float length;           /* 0x14 */
    uint8_t c[0x18];
    uint8_t has_colour, d[0x0F];
    float colour[4];        /* 0x40 */
    uint8_t e[0xB0];
} rope_t;
#pragma pack(pop)
_Static_assert(sizeof(end_t) == 0xE0 && offsetof(end_t, at) == 0xB0 && offsetof(end_t, has_offset) == 0xD0, "end");
_Static_assert(offsetof(ends_t, end) == 0x30 && offsetof(ends_t, stride) == 0x18, "ends");
_Static_assert(sizeof(rope_t) == 0x100 && offsetof(rope_t, length) == 0x14 && offsetof(rope_t, has_colour) == 0x30 && offsetof(rope_t, colour) == 0x40, "rope");

static void say(const char *s) { host->log(host->ctx, VISE_LOG_INFO, (vise_str_view_t){ s, strlen(s) }); }
static int call(uint64_t hash, vise_native_ctx_v1 *c) { c->size = sizeof *c; return hash && host->invoke_native(host->ctx, hash, c) == VISE_OK; }
static void answer(int ok) {
    host->emit_event(host->ctx, SV("leonida_slang_stand"), ok ? SV("\"goed\"") : SV("\"mislukt\""), VISE_EVENT_EMIT_DEFERRED);
}
static void gone(int n) {
    if (!ropes[n].lo && !ropes[n].hi) return;
    __declspec(align(16)) handle h = ropes[n];
    vise_native_ctx_v1 c = { 0 };
    c.arg_count = 1; c.args[0] = (uint64_t)&h;
    call(drop, &c);
    ropes[n].lo = ropes[n].hi = 0;
}
static int exists(handle h) {
    vise_native_ctx_v1 c = { 0 };
    c.arg_count = 2; c.args[0] = h.lo; c.args[1] = h.hi;
    return (h.lo || h.hi) && call(there, &c) && (c.returns[0] & 0xFF);
}
/* 32 hex digits, bytes in memory order */
static int unhex(const char *s, handle *h) {
    uint8_t b[16];
    for (int i = 0; i < 16; i++) { unsigned v; if (sscanf(s + i * 2, "%2x", &v) != 1) return 0; b[i] = (uint8_t)v; }
    memcpy(h, b, 16);
    return 1;
}
static void VISE_CALL ask(void *u, vise_str_view_t name, vise_str_view_t p) {
    (void)u; (void)name;
    char s[256], a[33], b[33]; float x[7]; int n; static int told;
    if (p.len < 3 || p.len >= sizeof s) return;
    memcpy(s, p.data, p.len); s[p.len] = 0;
    if (!strncmp(s, "\"weg\"", 5)) { for (n = 0; n < PIECES; n++) gone(n); return; }
    if (sscanf(s, "\"weg %d", &n) == 1) { if (n >= 0 && n < PIECES) gone(n); return; }
    if (sscanf(s, "\"maak %d %32[0-9a-f] %32[0-9a-f] %f %f %f %f %f %f %f", &n, a, b, x, x + 1, x + 2, x + 3, x + 4, x + 5, x + 6) != 10 || n < 0 || n >= PIECES) return;
    static __declspec(align(16)) ends_t e; static __declspec(align(16)) rope_t r;
    memset(&e, 0, sizeof e); memset(&r, 0, sizeof r);
    if (strlen(a) != 32 || strlen(b) != 32 || !unhex(a, &e.end[0].entity) || !unhex(b, &e.end[1].entity)
        || !(x[6] >= 0.1f && x[6] <= 60) || !exists(e.end[0].entity) || !exists(e.end[1].entity)) { gone(n); say("[Leonida Fuel] hose: refused, wrong input"); answer(0); return; }
    e.count = 2; e.stride = sizeof(end_t);
    for (int i = 0; i < 2; i++) { memcpy(e.end[i].at, x + i * 3, 12); e.end[i].has_entity = e.end[i].has_offset = 1; }
    r.has_type = 1; r.type = 0xAE435F73u;
    r.ends = e.head;
    r.has_length = 1; r.length = x[6];
    r.has_colour = 1; r.colour[0] = r.colour[1] = r.colour[2] = 0.04f; r.colour[3] = 1;
    vise_native_ctx_v1 c = { 0 };
    c.arg_count = 1; c.args[0] = (uint64_t)&r;
    handle old = ropes[n];  /* the new piece first, then the old one away: no gap in between */
    ropes[n].lo = ropes[n].hi = 0;
    if (call(make, &c)) { ropes[n].lo = c.returns[0]; ropes[n].hi = c.returns[1]; }
    handle fresh = ropes[n];
    ropes[n] = old; gone(n); ropes[n] = fresh;
    int ok = fresh.lo || fresh.hi;
    if (told != ok + 1) { told = ok + 1; say(ok ? "[Leonida Fuel] hose: made" : "[Leonida Fuel] hose: the game refused it"); }
    if (ok) {
        char t[48]; int k = sprintf(t, "\"%d ", n); const uint8_t *q = (const uint8_t *)&fresh;
        for (int i = 0; i < 16; i++) k += sprintf(t + k, "%02x", q[i]);
        t[k++] = '"';
        host->emit_event(host->ctx, SV("leonida_slang_touw"), (vise_str_view_t){ t, (size_t)k }, VISE_EVENT_EMIT_DEFERRED);
    }
    answer(ok);
}
VISE_PLUGIN_ENTRY(const vise_host_api_v1 *api, vise_plugin_info_v1 *info) {
    if (!info || !vise_host_compatible(api)) return VISE_ERR_ABI_MISMATCH;
    *info = (vise_plugin_info_v1){ sizeof(*info), VISE_ABI_MAJOR, VISE_ABI_MINOR, SV("leonida-hose"), SV("0.4.0"), SV("Paradox101") };
    host = api;
    if (host->resolve_native_name(host->ctx, SV("PHYSICS::_ROPE_CREATE"), &make) != VISE_OK
        || host->resolve_native_name(host->ctx, SV("PHYSICS::_ROPE_DELETE"), &drop) != VISE_OK
        || host->resolve_native_name(host->ctx, SV("ENTITY::DOES_ENTITY_EXIST"), &there) != VISE_OK) return VISE_ERR_UNAVAILABLE;
    return host->subscribe_event(host->ctx, SV("leonida_slang3"), ask, NULL, &sub);
}
VISE_PLUGIN_SHUTDOWN(const vise_host_api_v1 *api) { if (vise_handle_valid(sub)) api->unsubscribe_event(api->ctx, sub); sub.id = 0; }
