// Keep the outputs we turned off asleep until Quickshell closes the pipe.
#include <errno.h>
#include <poll.h>
#include <signal.h>
#include <stdbool.h>
#include <stdio.h>
#include <string.h>
#include <unistd.h>
#include "output-power.h"

struct output {
    struct wl_output *screen;
    struct zwlr_output_power_v1 *power;
    bool on, failed, changed;
};
static struct output outputs[32];
static size_t count;
static struct zwlr_output_power_manager_v1 *manager;
static volatile sig_atomic_t stopping;

static void stop(int sig) { (void)sig; stopping = 1; }
static void mode(void *data, struct zwlr_output_power_v1 *power, uint32_t value) {
    (void)power;
    ((struct output *)data)->on = value == ZWLR_OUTPUT_POWER_V1_MODE_ON;
}
static void failed(void *data, struct zwlr_output_power_v1 *power) {
    (void)power;
    ((struct output *)data)->failed = true;
}
static const struct zwlr_output_power_v1_listener events = {mode, failed};

static void add(void *data, struct wl_registry *registry, uint32_t id, const char *type, uint32_t version) {
    (void)data; (void)version;
    if (!strcmp(type, zwlr_output_power_manager_v1_interface.name))
        manager = wl_registry_bind(registry, id, &zwlr_output_power_manager_v1_interface, 1);
    else if (!strcmp(type, wl_output_interface.name) && count < 32)
        outputs[count++].screen = wl_registry_bind(registry, id, &wl_output_interface, 1);
}
static void remove_global(void *data, struct wl_registry *registry, uint32_t id) {
    (void)data; (void)registry; (void)id;
}
static const struct wl_registry_listener registry_events = {add, remove_global};

int main(int argc, char **argv) {
    struct sigaction action = {.sa_handler = stop};
    sigaction(SIGTERM, &action, NULL);
    sigaction(SIGINT, &action, NULL);
    struct wl_display *display = wl_display_connect(NULL);
    if (!display) return 1;
    struct wl_registry *registry = wl_display_get_registry(display);
    wl_registry_add_listener(registry, &registry_events, NULL);
    if (wl_display_roundtrip(display) < 0 || !manager || !count) return 2;
    for (size_t i = 0; i < count; ++i) {
        struct output *o = &outputs[i];
        o->power = zwlr_output_power_manager_v1_get_output_power(manager, o->screen);
        zwlr_output_power_v1_add_listener(o->power, &events, o);
    }
    if (wl_display_roundtrip(display) < 0) return 3;
    if (argc != 2 || strcmp(argv[1], "--sleep")) return 0;
    struct pollfd fds[] = {{STDIN_FILENO, POLLIN, 0}, {wl_display_get_fd(display), POLLIN, 0}};
    if (stopping || poll(fds, 1, 0) != 0) return 0;
    for (size_t i = 0; i < count; ++i) {
        struct output *o = &outputs[i];
        if (!o->on || o->failed) continue;
        o->changed = true;
        zwlr_output_power_v1_set_mode(o->power, ZWLR_OUTPUT_POWER_V1_MODE_OFF);
    }
    wl_display_flush(display);
    while (!stopping) {
        int result = poll(fds, 2, -1);
        if (result < 0 && errno == EINTR) continue;
        if (result < 0 || fds[0].revents) break;
        if (fds[1].revents && wl_display_dispatch(display) < 0) break;
    }
    for (size_t i = 0; i < count; ++i)
        if (outputs[i].changed && !outputs[i].failed)
            zwlr_output_power_v1_set_mode(outputs[i].power, ZWLR_OUTPUT_POWER_V1_MODE_ON);
    wl_display_roundtrip(display);
    wl_display_disconnect(display);
    return 0;
}
