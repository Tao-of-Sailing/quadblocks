// libslirp's C ABI. Each thread owns one IPv4 stack and a datagram socketpair.
#include "libslirp.h"
#include <errno.h>
#include <limits.h>
#include <poll.h>
#include <string.h>
#include <sys/un.h>
#include <time.h>
#include <unistd.h>

struct net {
    struct pollfd fds[1024];
    unsigned count;
};

static int64_t now(void *unused) { return clock_gettime_nsec_np(CLOCK_MONOTONIC); }
static void notify(void *unused) {}
static void changed(int fd, void *unused) {}
static void guest_error(const char *message, void *unused) {}

static ssize_t packet(const void *buf, size_t size, void *opaque) {
    struct net *n = opaque;
    return send(n->fds[0].fd, buf, size, MSG_DONTWAIT);
}

static int add(int fd, int events, void *opaque) {
    struct net *n = opaque;
    if (n->count >= sizeof(n->fds)/sizeof(n->fds[0])) return -1;
    short mask = (events & SLIRP_POLL_IN ? POLLIN : 0) |
                 (events & SLIRP_POLL_OUT ? POLLOUT : 0) |
                 (events & SLIRP_POLL_PRI ? POLLPRI : 0);
    n->fds[n->count] = (struct pollfd){fd, mask, 0};
    return n->count++;
}

static int ready(int idx, void *opaque) {
    struct net *n = opaque;
    if (idx < 0 || (unsigned)idx >= n->count) return SLIRP_POLL_ERR;
    short flags = n->fds[idx].revents;
    // Darwin reports HUP even when only a write is pending. Passing that
    // through as a read repeats EOF and starves the final write in libslirp.
    if (!(n->fds[idx].events & POLLIN) && (flags & (POLLHUP | POLLERR))) {
        return SLIRP_POLL_OUT;
    }
    return (flags & POLLIN ? SLIRP_POLL_IN : 0) |
           (flags & POLLOUT ? SLIRP_POLL_OUT : 0) |
           (flags & POLLPRI ? SLIRP_POLL_PRI : 0) |
           (flags & (POLLERR | POLLNVAL) ? SLIRP_POLL_ERR : 0) |
           (flags & POLLHUP ? SLIRP_POLL_HUP : 0);
}

static int forward(Slirp *s, const char *path, int port) {
    struct sockaddr_un local = { .sun_len = sizeof(local), .sun_family = AF_UNIX };
    struct sockaddr_in guest = { .sin_len = sizeof(guest), .sin_family = AF_INET,
        .sin_port = htons(port), .sin_addr = {inet_addr("10.0.2.15")} };
    strlcpy(local.sun_path, path, sizeof(local.sun_path));
    return slirp_add_hostxfwd(s, (void *)&local, sizeof(local), (void *)&guest, sizeof(guest), 0);
}

void net_run(int fd) {
    struct net n = { .fds = {{fd, POLLIN, 0}} };
    SlirpConfig config = {
        .version = 6, .in_enabled = true, .disable_host_loopback = true,
        .vnetwork = {inet_addr("10.0.2.0")}, .vnetmask = {inet_addr("255.255.255.0")},
        .vhost = {inet_addr("10.0.2.2")}, .vdhcp_start = {inet_addr("10.0.2.15")},
        .vnameserver = {inet_addr("10.0.2.3")}
    };
    SlirpCb callbacks = {
        .send_packet = packet, .clock_get_ns = now, .notify = notify, .guest_error = guest_error,
        .register_poll_socket = changed, .unregister_poll_socket = changed
    };
    Slirp *s = slirp_new(&config, &callbacks, &n);
    if (!s) return;
    if (forward(s, "adb.sock", 5555) || forward(s, "power.sock", 5000)) goto done;
    for (;;) {
        n.count = 1;
        uint32_t timeout = 1000;
        slirp_pollfds_fill_socket(s, &timeout, add, &n);
        int count = poll(n.fds, n.count, timeout);
        if (count < 0 && errno == EINTR) continue;
        if (count < 0 || n.fds[0].revents & (POLLHUP | POLLERR | POLLNVAL)) break;
        slirp_pollfds_poll(s, 0, ready, &n);
        if (n.fds[0].revents & POLLIN) {
            uint8_t buf[65536];
            ssize_t len = recv(fd, buf, sizeof(buf), 0);
            if (len > 0) slirp_input(s, buf, (int)len);
        }
    }
done:
    slirp_cleanup(s);
}
