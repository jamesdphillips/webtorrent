#ifndef WEBTORRENT_OS_BLOCK_H
#define WEBTORRENT_OS_BLOCK_H

/* Process-lifetime OS blocks. */
void *os_block(char *);
/* Boolean completion. */
void os_complete(char *, int);

#endif
