/* Laadt de plugin met een nagemaakte host en controleert wat het spel zou krijgen. */
#include <windows.h>
#include <stdio.h>
#include <string.h>
#include "vise.h"
static vise_event_fn fn; static int made, dropped, bad; static char last[64], touw[64];
#define OK(c) do { if (!(c)) { printf("FOUT regel %d: %s\n", __LINE__, #c); bad++; } } while (0)
static void VISE_CALL lg(void *c, vise_log_level_t l, vise_str_view_t m) { (void)c; (void)l; printf("  %.*s\n", (int)m.len, m.data); }
static vise_status_t VISE_CALL res(void *c, vise_str_view_t n, uint64_t *h) { (void)c; *h = strstr(n.data, "CREATE") ? 1 : strstr(n.data, "DELETE") ? 2 : 3; return VISE_OK; }
static vise_status_t VISE_CALL subs(void *c, vise_str_view_t n, vise_event_fn f, void *u, vise_handle_t *h) { (void)c; (void)n; (void)u; fn = f; h->id = 1; return VISE_OK; }
static vise_status_t VISE_CALL uns(void *c, vise_handle_t h) { (void)c; (void)h; return VISE_OK; }
static vise_status_t VISE_CALL emit(void *c, vise_str_view_t n, vise_str_view_t p, uint32_t f) { (void)c; (void)f; sprintf(strstr(n.data, "touw") ? touw : last, "%.*s", (int)p.len, p.data); return VISE_OK; }
static float F(const uint8_t *p) { float f; memcpy(&f, p, 4); return f; }
static uint32_t U(const uint8_t *p) { uint32_t f; memcpy(&f, p, 4); return f; }
static uint64_t Q(const uint8_t *p) { uint64_t f; memcpy(&f, p, 8); return f; }
static vise_status_t VISE_CALL inv(void *c, uint64_t h, vise_native_ctx_v1 *x) {
    (void)c;
    if (h == 3) { x->returns[0] = x->args[0] != 0xEEEEEEEEEEEEEEEEull; return VISE_OK; }
    if (h == 2) { OK(Q((uint8_t *)x->args[0]) == 77 && x->args[0] % 16 == 0); dropped++; return VISE_OK; }
    const uint8_t *r = (const uint8_t *)x->args[0], *a = (const uint8_t *)Q(r + 8);
    OK((uint64_t)r % 16 == 0); OK((uint64_t)a % 16 == 8);
    OK(r[0] == 1 && U(r + 4) == 0xAE435F73u && r[0x10] == 1 && F(r + 0x14) == 21.5f && r[0x30] == 1 && F(r + 0x4C) == 1);
    OK(U(a + 8) == 2 && U(a + 0x10) == 0xE0);
    const uint8_t *e = a + 0x28, *g = e + 0xE0;
    OK(Q(e + 0x80) == 0x1111111111111111ull && Q(g + 0x80) == 0x2222222222222222ull && Q(g + 0x88) == 0x0807060504030201ull);
    OK(e[0xA0] == 1 && e[0xD0] == 1 && g[0xA0] == 1 && g[0xD0] == 1 && F(e + 0xB0) == -0.5f && F(e + 0xB8) == 1 && F(g + 0xB4) == 0.25f);
    made++; x->returns[0] = 77; x->returns[1] = 5; x->return_count = 2; return VISE_OK;
}
static void stuur(const char *s) { last[0] = 0; fn(NULL, (vise_str_view_t){ "leonida_slang", 13 }, (vise_str_view_t){ s, strlen(s) }); }
int main(int n, char **v) {
    (void)n; vise_host_api_v1 h = { 0 }; vise_plugin_info_v1 i = { 0 };
    h.size = sizeof h; h.abi_major = VISE_ABI_MAJOR; h.abi_minor = VISE_ABI_MINOR; h.log = lg; h.resolve_native_name = res; h.subscribe_event = subs; h.unsubscribe_event = uns; h.emit_event = emit; h.invoke_native = inv;
    HMODULE m = LoadLibraryA(v[1]); OK(m); if (!m) return 1;
    vise_plugin_entry_fn go = (vise_plugin_entry_fn)GetProcAddress(m, "vise_plugin_init"); OK(go && go(&h, &i) == VISE_OK);
#define A "11111111111111110000000000000000"
#define B "22222222222222220102030405060708"
    stuur("\"weg\""); OK(dropped == 0);
    stuur("\"maak 3 " A " " B " -0.5 2 1 0 0.25 0 21.5\""); OK(made == 1 && !strcmp(last, "\"goed\"") && !strcmp(touw, "\"3 4d000000000000000500000000000000\""));
    stuur("\"maak 3 " A " " B " -0.5 2 1 0 0.25 0 21.5\""); OK(made == 2 && dropped == 1);
    stuur("\"maak 0 " A " " B " -0.5 2 1 0 0.25 0 21.5\""); OK(made == 3 && dropped == 1);
    stuur("\"weg 3\""); stuur("\"weg 3\""); stuur("\"weg 99\""); OK(dropped == 2);
    stuur("\"weg\""); stuur("\"weg\""); OK(dropped == 3);
    stuur("\"maak 1 eeeeeeeeeeeeeeee0000000000000000 " B " 0 0 0 0 0 0 10\""); OK(made == 3 && !strcmp(last, "\"mislukt\""));
    stuur("\"maak 1 " A " " B " 0 0 0 0 0 0 900\""); stuur("\"maak 40 " A " " B " -0.5 2 1 0 0.25 0 21.5\""); stuur("\"maak 12 34\""); stuur("null"); stuur("\"maak 1 " A " " B "\""); OK(made == 3);
    vise_plugin_shutdown_fn end = (vise_plugin_shutdown_fn)GetProcAddress(m, "vise_plugin_shutdown"); OK(end != NULL); if (end) end(&h);
    puts(bad ? "FOUTEN" : "plugin goed"); return bad;
}
