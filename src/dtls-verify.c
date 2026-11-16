/* OS certificate and identity calls. */

extern void *sec_trust_copy_ref(void *);
extern void *SecTrustCopyCertificateChain(void *);
extern void *CFArrayGetValueAtIndex(void *, long);
extern long CFArrayGetCount(void *);
extern void *SecCertificateCopyData(void *);
extern void *CFDataGetBytePtr(void *);
extern long CFDataGetLength(void *);
extern void CFRelease(void *);
extern void *CC_SHA256(void *, int, char *);
extern int os_complete(char *, int);
extern void *nw_tls_copy_sec_protocol_options(void *);
extern void sec_protocol_options_set_verify_block(void *, void *, void *);
extern void sec_release(void *);
extern void *queue;
extern void *verify_block;
extern void sec_protocol_options_set_local_identity(void *, void *);
void *local_identity;
extern int open(char *, int);
extern int read(int, void *, int);
extern int close(int);
char peer_fingerprint[33];
int peer_verified;
void dtls_configure(void *self, void *options) {
	void *security;
	security = nw_tls_copy_sec_protocol_options(options);
	sec_protocol_options_set_local_identity(security, local_identity);
	sec_protocol_options_set_verify_block(security, verify_block, queue);
	sec_release(security);
}
int read_fingerprint(char *path) {
	int fd;
	int size;
	fd = open(path, 0);
	if (fd < 0) return 1;
	size = read(fd, peer_fingerprint, 33);
	close(fd);
	return size != 32;
}
void dtls_verify(void *self, void *metadata, void *trust, char *complete) {
	void *ref;
	void *chain;
	void *der;
	char digest[32];
	int i;
	int bad;
	ref = sec_trust_copy_ref(trust);
	if (ref == 0) { os_complete(complete, 0); return; }
	chain = SecTrustCopyCertificateChain(ref);
	if (chain == 0) { CFRelease(ref); os_complete(complete, 0); return; }
	if (CFArrayGetCount(chain) == 0) {
		CFRelease(chain); CFRelease(ref); os_complete(complete, 0); return;
	}
	der = SecCertificateCopyData(CFArrayGetValueAtIndex(chain, 0));
	if (der == 0) {
		CFRelease(chain); CFRelease(ref); os_complete(complete, 0); return;
	}
	CC_SHA256(CFDataGetBytePtr(der), CFDataGetLength(der), digest);
	bad = 0;
	for (i = 0; i < 32; i++) {
		bad |= (digest[i] & 255) ^ (peer_fingerprint[i] & 255);
	}
	peer_verified = bad == 0;
	os_complete(complete, peer_verified);
	CFRelease(der);
	CFRelease(chain);
	CFRelease(ref);
}

extern void *CFDataCreate(void *, void *, long);
extern void *CFStringCreateWithCString(void *, char *, int);
extern void *CFDictionaryCreate(void *, void **, void **, long, void *, void *);
extern void *CFDictionaryGetValue(void *, void *);
extern int SecPKCS12Import(void *, void *, void **);
extern void *sec_identity_create(void *);
extern void *kSecImportExportPassphrase;
extern void *kSecImportToMemoryOnly;
extern void *kSecImportItemIdentity;
extern void *kCFBooleanTrue;
int read_identity(char *password) {
	char blob[8192];
	int size;
	void *keys[2];
	void *values[2];
	void *items;
	void *options;
	void *data;
	void *identity;
	size = read(3, blob, 8192);
	if (size < 1 || size == 8192) return 1;
	data = CFDataCreate(0, blob, size);
	keys[0] = kSecImportExportPassphrase;
	keys[1] = kSecImportToMemoryOnly;
	values[0] = CFStringCreateWithCString(0, password, 134217984);
	values[1] = kCFBooleanTrue;
	options = CFDictionaryCreate(0, keys, values, 2, 0, 0);
	if (SecPKCS12Import(data, options, &items)) return 1;
	if (CFArrayGetCount(items) == 0) return 1;
	identity = CFDictionaryGetValue(CFArrayGetValueAtIndex(items, 0), kSecImportItemIdentity);
	if (identity == 0) return 1;
	local_identity = sec_identity_create(identity);
	return local_identity == 0;
}
