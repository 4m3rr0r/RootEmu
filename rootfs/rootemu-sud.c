/*
 * RootEmu sudo daemon v4 — root-side shell broker for RootEmu's emulator.
 *
 * Runs as uid 0 outside Android's app seccomp filter, listens on a local
 * Unix socket, receives the caller's stdin/stdout/stderr file descriptors
 * via SCM_RIGHTS (sendmsg) and attaches a real root /system/bin/sh directly
 * to those descriptors.
 *
 * Freestanding x86_64 Linux/Android binary (raw syscalls, no libc).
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
static long sc4(long n, long a, long b, long c, long d) {
    long r;
    register long r10 __asm__("r10") = d;
    __asm__ volatile("syscall" : "=a"(r) : "a"(n), "D"(a), "S"(b), "d"(c), "r"(r10)
                     : "rcx", "r11", "memory");
    return r;
}

#define SYS_close 3
#define SYS_write 1
#define SYS_dup2 33
#define SYS_socket 41
#define SYS_accept 43
#define SYS_recvmsg 47
#define SYS_bind 49
#define SYS_listen 50
#define SYS_fork 57
#define SYS_execve 59
#define SYS_exit 60
#define SYS_wait4 61
#define SYS_unlink 87
#define SYS_chmod 90
#define SYS_setsid 112

#define AF_UNIX 1
#define SOCK_STREAM 1
#define SOL_SOCKET 1
#define SCM_RIGHTS 1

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

#define SU_SOCKET "/data/local/tmp/rootemu-su.sock"

static ulong slen(const char *s) {
    ulong n = 0;
    while (s[n]) n++;
    return n;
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

int su_main(long *sp) {
    (void)sp;
    long srv = sc3(SYS_socket, AF_UNIX, SOCK_STREAM, 0);
    if (srv < 0) {
        puts_fd(2, "rootemu-sud: socket failed\n");
        return 1;
    }
    sc1(SYS_unlink, (long)SU_SOCKET);
    struct sockaddr_un addr;
    int alen = make_addr(&addr, SU_SOCKET);
    if (sc3(SYS_bind, srv, (long)&addr, alen) != 0) {
        puts_fd(2, "rootemu-sud: bind failed\n");
        return 1;
    }
    sc2(SYS_chmod, (long)SU_SOCKET, 0666);
    sc2(SYS_listen, srv, 16);
    sc1(SYS_setsid, 0);

    static char *envp[] = {
        "PATH=/product/bin:/apex/com.android.runtime/bin:/apex/com.android.art/bin:"
        "/system_ext/bin:/system/bin:/system/xbin:/odm/bin:/vendor/bin:/vendor/xbin",
        "HOME=/",
        "ANDROID_ROOT=/system",
        "ANDROID_DATA=/data",
        "ANDROID_STORAGE=/storage",
        "EXTERNAL_STORAGE=/sdcard",
        "TERM=xterm",
        0
    };
    static char *shargv_i[] = { "/system/bin/sh", 0 };
    static char *shargv_c[] = { "/system/bin/sh", "-c", 0, 0 };

    static char msgbuf[4096];
    static char cbuf[64] __attribute__((aligned(8)));
    for (;;) {
        while (sc4(SYS_wait4, -1, 0, 1, 0) > 0) {}
        long c = sc3(SYS_accept, srv, 0, 0);
        if (c < 0) continue;
        long pid = sc1(SYS_fork, 0);
        if (pid == 0) {
            /* child: receive request + caller's stdio fds, then exec root shell */
            sc1(SYS_close, srv);
            struct iovec iov;
            iov.iov_base = msgbuf;
            iov.iov_len = sizeof(msgbuf) - 1;
            struct msghdr mh;
            mh.msg_name = 0; mh.msg_namelen = 0; mh.__pad1 = 0;
            mh.msg_iov = &iov; mh.msg_iovlen = 1;
            mh.msg_control = cbuf; mh.msg_controllen = sizeof(cbuf);
            mh.msg_flags = 0; mh.__pad2 = 0;
            long nr = sc3(SYS_recvmsg, c, (long)&mh, 0);
            char *cmd = 0;
            if (nr > 0) {
                msgbuf[nr] = '\0';
                if (msgbuf[0] == 'C') cmd = &msgbuf[1];
            }
            if (mh.msg_controllen >= 28) {
                struct cmsghdr *cm = (struct cmsghdr *)cbuf;
                if (cm->cmsg_len >= 28 && cm->cmsg_level == SOL_SOCKET &&
                    cm->cmsg_type == SCM_RIGHTS) {
                    int nfd = (int)((cm->cmsg_len - 16) / 4);
                    int *rfds = (int *)(cbuf + 16);
                    for (int i = 0; i < 3 && i < nfd; i++) {
                        if (rfds[i] >= 0) {
                            sc2(SYS_dup2, rfds[i], i);
                            if (rfds[i] > 2) sc1(SYS_close, rfds[i]);
                        }
                    }
                }
            }
            /* Keep c open in the shell: the client waits for EOF to learn
             * when the shell finishes. */
            sc1(SYS_setsid, 0);
            if (cmd) {
                shargv_c[2] = cmd;
                sc3(SYS_execve, (long)"/system/bin/sh", (long)shargv_c, (long)envp);
            } else {
                sc3(SYS_execve, (long)"/system/bin/sh", (long)shargv_i, (long)envp);
            }
            puts_fd(2, "rootemu-sud: exec sh failed\n");
            sc1(SYS_exit, 127);
            for (;;) {}
        }
        sc1(SYS_close, c);
    }
    return 0;
}
