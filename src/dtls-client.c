/* Public Network.framework DTLS probe; data-channel protocol remains in awk. */
extern void *os_block(char *name);
extern void *dispatch_get_global_queue(long priority, long flags);
extern void *dispatch_data_create(void *bytes, long size, void *queue, void *destructor);
extern void *dispatch_data_create_map(void *data, void **buffer, long *size);
extern void dispatch_release(void *object);
extern void *nw_parameters_create_secure_udp(void *tls, void *udp);
extern void *nw_tls_copy_sec_protocol_options(void *options);
extern void sec_protocol_options_set_verify_block(void *options, void *block, void *queue);
extern void *nw_endpoint_create_host(char *host, char *port);
extern void *nw_connection_create(void *endpoint, void *parameters);
extern void nw_connection_set_state_changed_handler(void *connection, void *block);
extern void nw_connection_receive_message(void *connection, void *block);
extern void nw_connection_set_queue(void *connection, void *queue);
extern void nw_connection_start(void *connection);
extern void nw_connection_cancel(void *connection);
extern void nw_connection_send(void *connection, void *data, void *context, int done, void *completion);
extern void nw_release(void *object);
extern void *_nw_parameters_configure_protocol_default_configuration;
extern void *_nw_connection_send_idempotent_content;
extern void *_nw_content_context_default_message;
extern long strlen(char *s);
extern int write(int fd, void *bytes, long size);
extern int usleep(int microseconds);
extern char *peer_fingerprint;
extern int peer_verified;
void *queue;
void *connection;
void *verify_block;
void *receive_block;
char *payload;
int done;
int failed;
void dtls_configure(void *self, void *options) {
    void *security;
    security = nw_tls_copy_sec_protocol_options(options);
    sec_protocol_options_set_verify_block(security, verify_block, queue);
    nw_release(security);
}
void dtls_receive(void *self, void *data, void *context, int complete, void *error) {
    void *map;
    void *bytes;
    long size;
    if (error != 0 || data == 0) failed = 1;
    else {
        map = dispatch_data_create_map(data, &bytes, &size);
        if (write(1, bytes, size) != size) failed = 1;
        dispatch_release(map);
    }
    done = 1;
}
void dtls_state(void *self, int state, void *error) {
    void *data;
    if (state == 3) {
        nw_connection_receive_message(connection, receive_block);
        data = dispatch_data_create(payload, strlen(payload), queue, 0);
        nw_connection_send(connection, data, _nw_content_context_default_message, 1,
            _nw_connection_send_idempotent_content);
        dispatch_release(data);
    }
    if (state == 4) { failed = 1; done = 1; }
}
int main(int argc, char **argv) {
    void *endpoint;
    void *parameters;
    void *configure;
    void *state;
    int ticks;
    if (argc != 9 || strlen(argv[4]) != 64) return 1;
    payload = argv[3];
    peer_fingerprint = argv[4];
    queue = dispatch_get_global_queue(0, 0);
    configure = os_block(argv[5]);
    verify_block = os_block(argv[6]);
    state = os_block(argv[7]);
    receive_block = os_block(argv[8]);
    if (configure == 0 || verify_block == 0 || state == 0 || receive_block == 0) return 2;
    parameters = nw_parameters_create_secure_udp(configure, _nw_parameters_configure_protocol_default_configuration);
    endpoint = nw_endpoint_create_host(argv[1], argv[2]);
    connection = nw_connection_create(endpoint, parameters);
    nw_connection_set_queue(connection, queue);
    nw_connection_set_state_changed_handler(connection, state);
    nw_connection_start(connection);
    for (ticks = 0; ticks < 100 && !done; ticks++) usleep(100000);
    nw_connection_cancel(connection);
    nw_release(connection);
    nw_release(endpoint);
    nw_release(parameters);
    if (!done || failed || !peer_verified) return 3;
    return 0;
}
