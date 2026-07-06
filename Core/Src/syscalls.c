/**
 ******************************************************************************
 * @file    syscalls.c
 * @brief   Minimal newlib system call stubs for a bare-metal target.
 ******************************************************************************
 */
#include <sys/stat.h>
#include <stdlib.h>
#include <errno.h>
#include <sys/types.h>
#include "stm32f4xx.h"   /* for __get_MSP() via CMSIS */

extern int __io_putchar(int ch) __attribute__((weak));
extern int __io_getchar(void) __attribute__((weak));

char *__env[1] = {0};
char **environ = __env;

void _exit(int status) { (void)status; for (;;) {} }
int _close(int file)   { (void)file; return -1; }
int _fstat(int file, struct stat *st) { (void)file; st->st_mode = S_IFCHR; return 0; }
int _getpid(void)      { return 1; }
int _isatty(int file)  { (void)file; return 1; }
int _kill(int pid, int sig) { (void)pid; (void)sig; errno = EINVAL; return -1; }
int _lseek(int file, int ptr, int dir) { (void)file; (void)ptr; (void)dir; return 0; }

int _read(int file, char *ptr, int len)
{
    (void)file;
    for (int i = 0; i < len; i++) {
        *ptr++ = __io_getchar ? __io_getchar() : 0;
    }
    return len;
}

int _write(int file, char *ptr, int len)
{
    (void)file;
    if (__io_putchar) {
        for (int i = 0; i < len; i++) {
            __io_putchar(*ptr++);
        }
    }
    return len;
}

/* Heap for malloc — used by USBD_malloc. Grows toward the stack. */
extern char end asm("end");
static char *heap_ptr;

caddr_t _sbrk(int incr)
{
    char *prev;
    char *stack = (char *)__get_MSP();

    if (heap_ptr == 0) {
        heap_ptr = &end;
    }
    prev = heap_ptr;
    if (heap_ptr + incr > stack) {
        errno = ENOMEM;
        return (caddr_t)-1;
    }
    heap_ptr += incr;
    return (caddr_t)prev;
}
