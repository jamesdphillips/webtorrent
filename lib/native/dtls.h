#ifndef WEBTORRENT_DTLS_H
#define WEBTORRENT_DTLS_H

/* Framed DTLS pipe, certificate and identity calls. */
extern void *queue, *verify_block;
extern int verified;
int load_auth(char *);

#endif
