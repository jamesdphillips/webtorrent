#ifndef WEBTORRENT_DTLS_H
#define WEBTORRENT_DTLS_H

extern void *queue, *verify_block;
extern int verified;
int read_fingerprint(void);
int read_identity(char *);

#endif
