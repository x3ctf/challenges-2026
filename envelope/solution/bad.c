extern int syscall1(int syscall_num, void *a);
extern int syscall2(int syscall_num, void *a, void *b);
extern int syscall3(int syscall_num, void *a, void *b, void *c);

#define SYSCALL_READ    0
#define SYSCALL_WRITE   1
#define SYSCALL_EXIT    60

void* malloc(long b) {
    syscall3(SYSCALL_WRITE, (void*)1, "lol\n", (void*)4);
    syscall1(SYSCALL_EXIT, (void*)1);
}

