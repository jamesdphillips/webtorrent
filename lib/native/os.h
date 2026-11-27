#ifndef WEBTORRENT_NATIVE_OS_H
#define WEBTORRENT_NATIVE_OS_H

/* Shared OS I/O and callback shims. */
void *os_block(char *);
void os_complete(char *, int);
long read(int,void *,unsigned long);
long write(int,void *,unsigned long);
long clock_gettime_nsec_np(int);
int io(int,void *,int,int);
int frame(void *,int);
int os_clock(void);

#endif
