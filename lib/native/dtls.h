#ifndef WEBTORRENT_DTLS_H
#define WEBTORRENT_DTLS_H

/* Framed DTLS pipe, certificate and identity calls. */
extern void *q, *verify;
extern int tcp;
extern char *name;
extern int valid;
extern unsigned short tls[2];
int load_auth(char *);
void dtls_state(void *,int,void *);

#endif
