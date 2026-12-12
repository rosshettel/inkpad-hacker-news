#include "qt.hpp"
extern "C" {
int chdir(const char *);
int setenv(const char*, const char*, int);
int access(const char*,int);
int open(const char*,int,...);
int dup2(int,int);
int close(int);
void *dlopen(const char *,int);
void *dlsym(void *,const char *);
void InitInkview(int);
int QueryNetwork();
int NetConnect(const char*);
int ScreenWidth();
int ScreenHeight();
int PanelHeight();
struct FILE;
namespace std {
    FILE* fopen(const char*,const char*);
    int fprintf(FILE*,const char*,...);
    int fclose(FILE*);
}
}
#define TASK_MAKEACTIVE 128
#define X_OK 1
#define O_CREAT 64
#define O_WRONLY 1
#define O_TRUNC 512
#define RTLD_NOW 2
#define RTLD_GLOBAL 256
// Linux armel entry ABI. Pass argc, argv, the loader finalizer and stack end to libc.
asm(R"(
.global _start
_start:
    mov r6, r0
    ldr r1, [sp]
    add r2, sp, #4
    mov r3, #0
    mov r4, sp
    sub sp, sp, #16
    str r3, [sp]
    str r6, [sp,#4]
    str r4, [sp,#8]
    ldr r0, =main
    bl __libc_start_main
    bl abort
    .ltorg
)");
