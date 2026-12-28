/*
 * RootEmu su client v4 — sends the caller's stdio file descriptors
 * (SCM_RIGHTS) and command request to rootemu-sud, then waits for the
 * daemon-side root shell to exit.
 *
 * Only socket/connect/sendmsg/read/close are used, so it runs under
 * Android's app seccomp filter.  Freestanding x86_64 binary.
 *
 * Usage:
 *   su                       interactive root shell
 *   su -c COMMAND            run COMMAND with /system/bin/sh as root
 *   su WHO [COMMAND...]      AOSP form; WHO is ignored, runs as root
 *   su COMMAND [ARGS...]     run COMMAND as root when first arg isn't a user
 */

typedef unsigned long ulong;

static long sc1(long n, long a) {
    long r;
    __asm__ volatile("syscall" : "=a"(r) : "a"(n), "D"(a) : "rcx", "r11", "memory");
    return r;
}
static long sc2(long n, long a, long b) {
    long r;
    __asm__ volatile("syscall" : "=a"(r) : "a"(n), "D"(a), "S"(b) : "rcx", "r11", "memory");
    return r;
}
static long sc3(long n, long a, long b, long c) {
    long r;
    __asm__ volatile("syscall" : "=a"(r) : "a"(n), "D"(a), "S"(b), "d"(c) : "rcx", "r11", "memory");
    return r;
}

#define SYS_read 0
#define SYS_write 1
#define SYS_close 3
#define SYS_socket 41
#define SYS_connect 42
#define SYS_sendmsg 46

#define AF_UNIX 1
#define SOCK_STREAM 1
#define SOL_SOCKET 1
#define SCM_RIGHTS 1

#define SU_SOCKET "/data/local/tmp/rootemu-su.sock"

struct sockaddr_un {
    unsigned short sun_family;
    char sun_path[108];
    char pad[2];
};

struct iovec {
    void *iov_base;
    ulong iov_len;
};

struct msghdr {
    void *msg_name;
    unsigned int msg_namelen;
    unsigned int __pad1;
    struct iovec *msg_iov;
    ulong msg_iovlen;
    void *msg_control;
    ulong msg_controllen;
    unsigned int msg_flags;
    unsigned int __pad2;
};

struct cmsghdr {
    ulong cmsg_len;
    int cmsg_level;
    int cmsg_type;
};

static ulong slen(const char *s) {
    ulong n = 0;
    while (s[n]) n++;
    return n;
}

static int seq(const char *a, const char *b) {
    while (*a && *a == *b) { a++; b++; }
    return *a == *b;
}

static void puts_fd(int fd, const char *s) {
    sc3(SYS_write, fd, (long)s, (long)slen(s));
}

static int make_addr(struct sockaddr_un *addr, const char *path) {
    ulong n = slen(path);
    if (n + 1 > 108) return 0;
    addr->sun_family = AF_UNIX;
    for (ulong i = 0; i <= n; i++) addr->sun_path[i] = path[i];
    return (int)(2 + n + 1);
}

static void usage(int fd) {
    puts_fd(fd,
        "usage: su [WHO [COMMAND...]]\n"
        "       su -c COMMAND\n"
        "Switch to root (or WHO) and run COMMAND (default /system/bin/sh).\n");
}

static int looks_like_who(const char *s) {
    if (!s || !*s) return 0;
    if (seq(s, "root") || seq(s, "shell") || seq(s, "system")) return 1;
    if (!(*s >= '0' && *s <= '9')) return 0;
    for (const char *p = s; *p; p++) {
        if (!((*p >= '0' && *p <= '9') || *p == ',' || *p == ':')) return 0;
    }
    return 1;
}

int su_main(long *sp) {
    int argc = (int)sp[0];
    char **argv = (char **)&sp[1];

    int i = 1;
    const char *shell_cmd = 0;
    if (argc > 1) {
        if (seq(argv[1], "-h") || seq(argv[1], "--help")) { usage(1); return 0; }
        if (seq(argv[1], "-v") || seq(argv[1], "--version")) {
            puts_fd(1, "RootEmu su 2.0\n");
            return 0;
        }
        if (seq(argv[1], "-c") || seq(argv[1], "--command")) {
            if (argc < 3) {
                puts_fd(2, "su: -c requires a command\n");
                return 1;
            }
            shell_cmd = argv[2];
            i = 3;
        }
    }

    char **cmd = 0;
    if (shell_cmd == 0 && i < argc) {
        if (looks_like_who(argv[i])) i++;
        if (i < argc) cmd = &argv[i];
    }

    long fd = sc3(SYS_socket, AF_UNIX, SOCK_STREAM, 0);
    if (fd < 0) {
        puts_fd(2, "su: unable to create socket\n");
        return 1;
    }
    struct sockaddr_un addr;
    int alen = make_addr(&addr, SU_SOCKET);
    if (sc3(SYS_connect, fd, (long)&addr, alen) != 0) {
        puts_fd(2, "su: root daemon is not running (rootemu-sud)\n");
        return 1;
    }

    /* Build "I" (interactive) or "C" + command into a small stack buffer. */
    static char payload[3800];
    ulong pos = 0;
    if (shell_cmd != 0) {
        payload[pos++] = 'C';
        ulong n = slen(shell_cmd);
        if (n > sizeof(payload) - 2) n = sizeof(payload) - 2;
        for (ulong k = 0; k < n; k++) payload[pos++] = shell_cmd[k];
    } else if (cmd != 0) {
        payload[pos++] = 'C';
        for (char **p = cmd; *p; p++) {
            if (p != cmd && pos < sizeof(payload) - 2) payload[pos++] = ' ';
            const char *s = *p;
            while (*s && pos < sizeof(payload) - 2) payload[pos++] = *s++;
        }
    } else {
        payload[pos++] = 'I';
    }

    /* Send payload + our fd 0/1/2 to the root daemon via SCM_RIGHTS. */
    struct iovec iov;
    iov.iov_base = payload;
    iov.iov_len = pos;
    static char cbuf[32] __attribute__((aligned(8)));
    for (int k = 0; k < 32; k++) cbuf[k] = 0;
    struct cmsghdr *cm = (struct cmsghdr *)cbuf;
    cm->cmsg_len = 28;
    cm->cmsg_level = SOL_SOCKET;
    cm->cmsg_type = SCM_RIGHTS;
    int *rfds = (int *)(cbuf + 16);
    rfds[0] = 0; rfds[1] = 1; rfds[2] = 2;
    struct msghdr mh;
    mh.msg_name = 0; mh.msg_namelen = 0; mh.__pad1 = 0;
    mh.msg_iov = &iov; mh.msg_iovlen = 1;
    mh.msg_control = cbuf; mh.msg_controllen = 32;
    mh.msg_flags = 0; mh.__pad2 = 0;
    long sr = sc3(SYS_sendmsg, fd, (long)&mh, 0);
    if (sr < 0) {
        puts_fd(2, "su: failed to send request to root daemon\n");
        return 1;
    }

    /* Wait until the daemon-side shell exits and closes the socket. */
    char b;
    for (;;) {
        long n = sc3(SYS_read, fd, (long)&b, 1);
        if (n <= 0) break;
    }
    sc1(SYS_close, fd);
    return 0;
}
