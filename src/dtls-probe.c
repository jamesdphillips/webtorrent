/* Public OS DTLS configuration only; not a WebRTC transport yet. */
extern int sec_protocol_options_get_default_min_dtls_protocol_version(void);
extern int sec_protocol_options_get_default_max_dtls_protocol_version(void);
extern void *nw_parameters_create_secure_udp(void *dtls, void *udp);
extern void *_nw_parameters_configure_protocol_default_configuration;
extern void nw_release(void *object);
extern int printf(char *format, ...);
int main(int argc, char **argv) {
    void *parameters;
    int low;
    int high;
    if (argc != 2) return 1;
    low = sec_protocol_options_get_default_min_dtls_protocol_version();
    high = sec_protocol_options_get_default_max_dtls_protocol_version();
    parameters = nw_parameters_create_secure_udp(
        _nw_parameters_configure_protocol_default_configuration,
        _nw_parameters_configure_protocol_default_configuration);
    if (parameters == 0) return 2;
    printf(argv[1], low, high);
    nw_release(parameters);
    if (low != 65277 || high != 65277) return 3;
    return 0;
}
