/* OS DTLS. Data-channel protocol remains in awk. */
extern void *os_block(char *);
extern void *dispatch_get_global_queue(long, long);
extern void *dispatch_data_create(void *, long, void *, void *);
extern void *dispatch_data_create_map(void *, void **, long *);
extern void dispatch_release(void *);
extern void *dispatch_semaphore_create(long);
extern long dispatch_semaphore_signal(void *);
extern long dispatch_semaphore_wait(void *, long);
extern long dispatch_time(long, long);
extern void *nw_parameters_create_secure_udp(void *, void *);
extern void *nw_endpoint_create_host(char *, char *);
extern void *nw_connection_create(void *, void *);
extern void nw_connection_set_state_changed_handler(void *, void *);
extern void nw_connection_receive_message(void *, void *);
extern void nw_connection_set_queue(void *, void *);
extern void nw_connection_start(void *);
extern void nw_connection_cancel(void *);
extern void nw_connection_send(void *, void *, void *, int, void *);
extern void nw_release(void *);
extern void *_nw_parameters_configure_protocol_default_configuration;
extern void *_nw_connection_send_idempotent_content;
extern void *_nw_content_context_default_message;
extern long strlen(char *);
extern int write(int, void *, long);
extern int peer_verified;
extern int read_fingerprint(char *path);
extern int read_identity(char *password);
void *queue;
void *connection;
void *verify_block;
void *receive_block;
char *payload;
void *finished;
int failed;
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
	dispatch_semaphore_signal(finished);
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
	if (state == 4) { failed = 1; dispatch_semaphore_signal(finished); }
}
int main(int argc, char **argv) {
	void *endpoint;
	void *parameters;
	void *configure;
	void *state;
	long timed_out;
	if (argc != 10 || read_fingerprint(argv[4]) || read_identity(argv[9])) return 1;
	payload = argv[3];
	queue = dispatch_get_global_queue(0, 0);
	finished = dispatch_semaphore_create(0);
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
	timed_out = dispatch_semaphore_wait(finished, dispatch_time(0, 10000000000L));
	nw_connection_cancel(connection);
	nw_release(connection);
	nw_release(endpoint);
	nw_release(parameters);
	if (timed_out || failed || !peer_verified) return 3;
	return 0;
}
