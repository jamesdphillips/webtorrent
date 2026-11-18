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
