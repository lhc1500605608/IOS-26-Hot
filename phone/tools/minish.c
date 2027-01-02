#include <errno.h>
#include <fcntl.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/wait.h>
#include <unistd.h>

static void ensure_path(void) {
    const char *p = getenv("PATH");
    if (!p || !strstr(p, "/private/var/local/bin")) {
        setenv("PATH", "/private/var/local/bin:/var/local/bin:/usr/bin:/bin:/usr/sbin:/sbin", 1);
    }
}

static int split_tokens(char *s, char **argv, int maxa) {
    int n = 0;
    while (*s && n < maxa - 1) {
        while (*s == ' ' || *s == '\t' || *s == '\n' || *s == '\r') s++;
        if (!*s) break;
        char *dst = s;
        argv[n++] = dst;
        int q = 0;
        while (*s) {
            if (q == 0 && (*s == ' ' || *s == '\t' || *s == '\n' || *s == '\r')) { s++; break; }
            if (q == 0 && (*s == '\'' || *s == '"')) { q = *s++; continue; }
            if (q && *s == q) { q = 0; s++; continue; }
            if (q != '\'' && *s == '\\' && s[1]) { s++; *dst++ = *s++; continue; }
            *dst++ = *s++;
        }
        *dst = '\0';
    }
    argv[n] = NULL;
    return n;
}

static int run_simple(char *cmd, int in_fd, int out_fd) {
    char *argv[128];
    int argc = split_tokens(cmd, argv, 128);
    if (argc == 0) return 0;
    if (!strcmp(argv[0], "cd")) {
        const char *d = argc > 1 ? argv[1] : "/var/root";
        return chdir(d) == 0 ? 0 : 1;
    }
    if (!strcmp(argv[0], "export")) {
        for (int i = 1; i < argc; i++) {
            char *eq = strchr(argv[i], '=');
            if (eq) { *eq = '\0'; setenv(argv[i], eq + 1, 1); }
        }
        return 0;
    }
    if (!strcmp(argv[0], "exit")) exit(argc > 1 ? atoi(argv[1]) : 0);

    // Handle simple redirections: > file, >> file, 2>&1, 2>/dev/null
    char *out_file = NULL;
    int out_append = 0, err_to_out = 0, err_null = 0;
    int w = 0;
    for (int i = 0; i < argc; i++) {
        if (!strcmp(argv[i], "2>&1")) { err_to_out = 1; continue; }
        if (!strcmp(argv[i], "2>/dev/null")) { err_null = 1; continue; }
        if ((!strcmp(argv[i], ">") || !strcmp(argv[i], ">>")) && i + 1 < argc) {
            out_append = (argv[i][1] == '>');
            out_file = argv[++i];
            continue;
        }
        argv[w++] = argv[i];
    }
    argv[w] = NULL;
    if (w == 0) return 0;

    pid_t pid = fork();
    if (pid == 0) {
        if (in_fd != 0) { dup2(in_fd, 0); close(in_fd); }
        if (out_fd != 1) { dup2(out_fd, 1); close(out_fd); }
        if (out_file) {
            int fd = open(out_file, O_WRONLY | O_CREAT | (out_append ? O_APPEND : O_TRUNC), 0644);
            if (fd >= 0) { dup2(fd, 1); close(fd); }
        }
        if (err_to_out) dup2(1, 2);
        else if (err_null) {
            int fd = open("/dev/null", O_WRONLY);
            if (fd >= 0) { dup2(fd, 2); close(fd); }
        }
        execvp(argv[0], argv);
        fprintf(stderr, "sh: %s: %s\n", argv[0], strerror(errno));
        _exit(127);
    }
    if (pid < 0) return 1;
    int st = 0;
    waitpid(pid, &st, 0);
    return WIFEXITED(st) ? WEXITSTATUS(st) : 1;
}

static int run_pipeline(char *line) {
    char *segs[32];
    int n = 0, q = 0;
    char *p = line, *start = line;
    while (*p && n < 31) {
        if (q == 0 && (*p == '\'' || *p == '"')) q = *p;
        else if (q && *p == q) q = 0;
        else if (q == 0 && *p == '|' && p[1] != '|') {
            *p = '\0';
            segs[n++] = start;
            start = p + 1;
        }
        p++;
    }
    segs[n++] = start;
    if (n == 1) return run_simple(segs[0], 0, 1);

    int prev_rd = 0, rc = 0;
    pid_t pids[32];
    for (int i = 0; i < n; i++) {
        int fds[2] = {-1, -1};
        if (i < n - 1 && pipe(fds) < 0) return 1;
        pid_t pid = fork();
        if (pid == 0) {
            if (prev_rd != 0) { dup2(prev_rd, 0); close(prev_rd); }
            if (i < n - 1) { close(fds[0]); dup2(fds[1], 1); close(fds[1]); }
            _exit(run_simple(segs[i], 0, 1));
        }
        pids[i] = pid;
        if (prev_rd != 0) close(prev_rd);
        if (i < n - 1) { close(fds[1]); prev_rd = fds[0]; }
    }
    for (int i = 0; i < n; i++) {
        int st = 0;
        waitpid(pids[i], &st, 0);
        if (i == n - 1) rc = WIFEXITED(st) ? WEXITSTATUS(st) : 1;
    }
    return rc;
}

static int run_line(char *line) {
    int rc = 0, q = 0;
    char *p = line, *start = line;
    while (*p) {
        if (q == 0 && (*p == '\'' || *p == '"')) q = *p;
        else if (q && *p == q) q = 0;
        else if (q == 0 && (*p == ';' || *p == '\n')) {
            *p = '\0';
            rc = run_pipeline(start);
            start = p + 1;
        }
        p++;
    }
    if (*start) rc = run_pipeline(start);
    return rc;
}

int main(int argc, char **argv) {
    ensure_path();
    if (argc >= 3 && !strcmp(argv[1], "-c")) {
        char *buf = strdup(argv[2]);
        int rc = run_line(buf);
        free(buf);
        return rc;
    }
    char line[4096];
    while (fgets(line, sizeof(line), stdin)) {
        run_line(line);
        fflush(stdout);
    }
    return 0;
}
