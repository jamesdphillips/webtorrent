/* OS certificate and identity calls. */
#include "../lib/os-block.h"
#include "dtls.h"
#include "os-security.h"

void *local_identity;
char peer_fingerprint[33];
int verified;
void dtls_configure(void *self, void *options) {
	void *security;
	security = nw_tls_copy_sec_protocol_options(options);
	sec_protocol_options_set_local_identity(security, local_identity);
	sec_protocol_options_set_verify_block(security, verify_block, queue);
	sec_release(security);
}
int read_fingerprint(void) {
	return read(4, peer_fingerprint, 33) != 32;
}
void dtls_verify(void *self, void *metadata, void *trust, char *complete) {
	void *ref, *chain, *der;
	char digest[32];
	int bad;
	ref = sec_trust_copy_ref(trust);
	chain = 0; der = 0; bad = 1;
	if (ref) chain = SecTrustCopyCertificateChain(ref);
	if (chain && CFArrayGetCount(chain) > 0)
		der = SecCertificateCopyData(CFArrayGetValueAtIndex(chain, 0));
	if (der) {
		CC_SHA256(CFDataGetBytePtr(der), CFDataGetLength(der), digest);
		bad = timingsafe_bcmp(digest, peer_fingerprint, 32);
	}
	verified = bad == 0;
	os_complete(complete, verified);
	if (der) CFRelease(der);
	if (chain) CFRelease(chain);
	if (ref) CFRelease(ref);
}

int read_identity(char *password) {
	char blob[8192];
	int size;
	void *keys[2];
	void *values[2];
	void *items, *options, *data, *identity;
	size = read(3, blob, 8192);
	if (size < 1 || size == 8192) return 1;
	data = CFDataCreate(0, blob, size);
	keys[0] = kSecImportExportPassphrase;
	keys[1] = kSecImportToMemoryOnly;
	values[0] = CFStringCreateWithCString(0, password, 134217984);
	values[1] = kCFBooleanTrue;
	if (!data || !values[0]) return 1;
	options = CFDictionaryCreate(0, keys, values, 2, 0, 0);
	if (!options) return 1;
	if (SecPKCS12Import(data, options, &items)) return 1;
	if (CFArrayGetCount(items) == 0) return 1;
	identity = CFDictionaryGetValue(CFArrayGetValueAtIndex(items, 0), kSecImportItemIdentity);
	if (identity == 0) return 1;
	local_identity = sec_identity_create(identity);
	return local_identity == 0;
}
