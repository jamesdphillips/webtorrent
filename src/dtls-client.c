/* OS DTLS datagram pipe: little-endian uint32 length, then bytes. */
extern void *os_block(char *);
extern void *dispatch_queue_create(char *, void *);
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
extern void *_nw_parameters_configure_protocol_default_configuration,
    *_nw_connection_send_idempotent_content, *_nw_content_context_default_message;
extern void *__stdinp;
extern void *__stdoutp;
extern long fread(void *, long, long, void *);
extern long fwrite(void *, long, long, void *);
extern void setbuf(void *, void *);
extern int peer_verified;
extern int read_fingerprint(void);
extern int read_identity(char *);
void *queue, *connection, *verify_block, *receive_block, *finished;
int failed, ready;
void dtls_receive(void *self, void *data, void *context, int complete, void *error) {
	void *map;
	void *bytes;
	long size;
	int length;
	length = 0;
	if (error != 0 || data == 0) failed = 1;
	else {
		map = dispatch_data_create_map(data, &bytes, &size);
		length = size;
		fwrite(&length, 4, 1, __stdoutp);
		if (fwrite(bytes, 1, size, __stdoutp) != size) failed = 1;
		dispatch_release(map);
	}
	if (failed) fwrite(&length, 4, 1, __stdoutp);
	else nw_connection_receive_message(connection, receive_block);
}
void dtls_state(void *self, int state, void *error) {
	int zero;
	zero = 0;
	if (state == 3) {
		ready = 1;
		nw_connection_receive_message(connection, receive_block);
		dispatch_semaphore_signal(finished);
	}
	if (state == 4) {
		failed = 1;
		if (ready) fwrite(&zero, 4, 1, __stdoutp);
		dispatch_semaphore_signal(finished);
	}
}
int main(int argc, char **argv) {
	void *endpoint, *parameters, *configure, *state, *data;
	char packet[4096];
	int size, got;
	if (argc != 8 || read_fingerprint() || read_identity(argv[7])) return 1;
	setbuf(__stdoutp, 0);
	queue = dispatch_queue_create(argv[1], 0);
	finished = dispatch_semaphore_create(0);
	configure = os_block(argv[3]);
	verify_block = os_block(argv[4]);
	state = os_block(argv[5]);
	receive_block = os_block(argv[6]);
	if (!configure || !verify_block || !state || !receive_block) return 2;
	parameters = nw_parameters_create_secure_udp(configure, _nw_parameters_configure_protocol_default_configuration);
	endpoint = nw_endpoint_create_host(argv[1], argv[2]);
	connection = nw_connection_create(endpoint, parameters);
	nw_connection_set_queue(connection, queue);
	nw_connection_set_state_changed_handler(connection, state);
	nw_connection_start(connection);
	if (dispatch_semaphore_wait(finished, dispatch_time(0, 10000000000L)) || failed || !peer_verified) return 3;
	while (!failed && (got = fread(&size, 1, 4, __stdinp)) != 0) {
		if (got != 4 || size < 1 || size > 4096 || fread(packet, 1, size, __stdinp) != size) return 4;
		data = dispatch_data_create(packet, size, queue, 0);
		nw_connection_send(connection, data, _nw_content_context_default_message, 1, _nw_connection_send_idempotent_content);
		dispatch_release(data);
	}
	nw_connection_cancel(connection);
	nw_release(connection);
	nw_release(endpoint);
	nw_release(parameters);
	return failed ? 3 : 0;
}
