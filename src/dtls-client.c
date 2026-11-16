/* Framed DTLS pipe. */
void *os_block(char *);
void *dispatch_queue_create(char *, void *);
void *dispatch_data_create(void *, long, void *, void *);
void *dispatch_data_create_map(void *, void **, long *);
void dispatch_release(void *);
void *dispatch_semaphore_create(long);
long dispatch_semaphore_signal(void *);
long dispatch_semaphore_wait(void *, long);
long dispatch_time(long, long);
long clock_gettime_nsec_np(int);
void *nw_parameters_create_secure_udp(void *, void *);
void *nw_endpoint_create_host(char *, char *);
void *nw_connection_create(void *, void *);
void nw_parameters_set_local_endpoint(void *, void *);
void nw_connection_set_state_changed_handler(void *, void *);
void nw_connection_receive_message(void *, void *);
void nw_connection_set_queue(void *, void *);
void nw_connection_start(void *);
void nw_connection_cancel(void *);
void nw_connection_send(void *, void *, void *, int, void *);
void nw_release(void *);
extern void *_nw_parameters_configure_protocol_default_configuration,
    *_nw_parameters_configure_protocol_disable,
    *_nw_connection_send_idempotent_content, *_nw_content_context_default_message;
extern void *__stdinp, *__stdoutp;
long fread(void *, long, long, void *);
long fwrite(void *, long, long, void *);
void setbuf(void *, void *);
extern int verified;
int read_fingerprint(void);
int read_identity(char *);
void *queue, *conn, *verify_block, *receive_block, *done;
int failed, ready;
void dtls_receive(void *self, void *data, void *context, int complete, void *error) {
	void *map, *bytes;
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
	else nw_connection_receive_message(conn, receive_block);
}
void dtls_state(void *self, int state, void *error) {
	int zero;
	zero = 0;
	if (state == 3) {
		ready = 1;
		nw_connection_receive_message(conn, receive_block);
		dispatch_semaphore_signal(done);
	}
	if (state == 4) {
		failed = 1;
		if (ready) fwrite(&zero, 4, 1, __stdoutp);
		dispatch_semaphore_signal(done);
	}
}
int main(int argc, char **argv) {
	void *endpoint, *parameters, *configure, *state, *data;
	char packet[4096];
	int size, got, secure;
	long now;
	if (argc == 1) {
		now = clock_gettime_nsec_np(4);
		return fwrite(&now, 8, 1, __stdoutp) != 1;
	}
	if (argc != 8 && argc != 10) return 1;
	secure = *argv[3] != '-' || argv[3][1];
	if (secure && (read_fingerprint() || read_identity(argv[7]))) return 1;
	setbuf(__stdoutp, 0);
	queue = dispatch_queue_create(argv[1], 0);
	done = dispatch_semaphore_create(0);
	configure = secure ? os_block(argv[3]) : _nw_parameters_configure_protocol_disable;
	verify_block = os_block(argv[4]);
	state = os_block(argv[5]);
	receive_block = os_block(argv[6]);
	if (!configure || !verify_block || !state || !receive_block) return 2;
	parameters = nw_parameters_create_secure_udp(configure, _nw_parameters_configure_protocol_default_configuration);
	if (argc == 10) nw_parameters_set_local_endpoint(parameters, nw_endpoint_create_host(argv[8], argv[9]));
	endpoint = nw_endpoint_create_host(argv[1], argv[2]);
	conn = nw_connection_create(endpoint, parameters);
	nw_connection_set_queue(conn, queue);
	nw_connection_set_state_changed_handler(conn, state);
	nw_connection_start(conn);
	if (dispatch_semaphore_wait(done, dispatch_time(0, 10000000000L)) || failed || (secure && !verified)) return 3;
	while (!failed && (got = fread(&size, 1, 4, __stdinp)) != 0) {
		if (got != 4 || size < 1 || size > 4096 || fread(packet, 1, size, __stdinp) != size) return 4;
		data = dispatch_data_create(packet, size, queue, 0);
		nw_connection_send(conn, data, _nw_content_context_default_message, 1, _nw_connection_send_idempotent_content);
		dispatch_release(data);
	}
	nw_connection_cancel(conn);
	nw_release(conn);
	nw_release(endpoint);
	nw_release(parameters);
	return failed ? 3 : 0;
}
