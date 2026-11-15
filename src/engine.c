/* Darwin arm64 C ABI adapter for libtorrent 2.1.2. Shell owns paths and flags. */
extern void *session_create(int tag, ...);
extern void session_close(void *session);
extern int session_set_settings(void *session, int tag, ...);
extern int session_add_torrent(void *session, int tag, ...);
extern int torrent_get_status(int torrent, void *status, int size);
extern void *malloc(int size);
extern void free(void *p);
extern int atoi(char *s);
extern int usleep(int microseconds);
extern int dprintf(int fd, char *format, ...);

int main(int argc, char **argv) {
    void *session;
    void *status;
    int torrent;
    int state;
    int web;
    int seed;
    int result;
    if (argc != 7) return 1;
    web = atoi(argv[3]);
    seed = atoi(argv[4]);
    /* SET_ENABLE_UPNP/NATPMP/LSD and allow_multiple_connections_per_ip. */
    session = session_create(4644, 0, 4645, 0, 4646, 0, 4608, 1, 0);
    if (session == 0) return 1;
    if (web) {
        /* Disable both directions of TCP/uTP and DHT. WebRTC stays enabled. */
        session_set_settings(session, 4627, 0, 4628, 0, 4629, 0, 4630, 0, 4647, 0, 4639, 1, 0);
    }
    /* TOR_FILENAME=256 or TOR_MAGNETLINK=260; clear pause/auto-managed flags. */
    torrent = session_add_torrent(session, atoi(argv[2]), argv[1], 264, argv[6], 266, 0, 0);
    if (torrent < 0) {
        session_close(session);
        return 1;
    }
    /* ABI size is checked by torrent_get_status before it writes this buffer. */
    status = malloc(1728);
    if (status == 0) {
        session_close(session);
        return 1;
    }
    result = 1;
    while (1) {
        if (torrent_get_status(torrent, status, 1728) != 0) break;
        state = *(int *)status;
        if (state == 4 || state == 5) {
            if (!seed) {
                result = 0;
                break;
            }
        }
        usleep(100000);
    }
    if (result) dprintf(2, argv[5], torrent);
    free(status);
    session_close(session);
    return result;
}
