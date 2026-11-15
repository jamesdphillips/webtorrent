/* Verify the peer's advertised SHA-256 fingerprint, not a blanket trust bypass. */
extern void *sec_trust_copy_ref(void *trust);
extern void *SecTrustCopyCertificateChain(void *trust);
extern void *CFArrayGetValueAtIndex(void *array, long index);
extern void *SecCertificateCopyData(void *certificate);
extern void *CFDataGetBytePtr(void *data);
extern long CFDataGetLength(void *data);
extern void CFRelease(void *object);
extern void *CC_SHA256(void *data, int size, char *digest);
extern int os_complete(char *block, int accepted);
char *peer_fingerprint;
int peer_verified;
int nibble(int c) {
    if (c >= '0' && c <= '9') return c - '0';
    if (c >= 'a' && c <= 'f') return c - 'a' + 10;
    if (c >= 'A' && c <= 'F') return c - 'A' + 10;
    return -1;
}
void dtls_verify(void *self, void *metadata, void *trust, char *complete) {
    void *ref;
    void *chain;
    void *der;
    char digest[32];
    int i;
    int bad;
    ref = sec_trust_copy_ref(trust);
    chain = SecTrustCopyCertificateChain(ref);
    der = SecCertificateCopyData(CFArrayGetValueAtIndex(chain, 0));
    CC_SHA256(CFDataGetBytePtr(der), CFDataGetLength(der), digest);
    bad = 0;
    for (i = 0; i < 32; i++) {
        bad |= (digest[i] & 255) ^ (nibble(peer_fingerprint[i*2])*16 + nibble(peer_fingerprint[i*2+1]));
    }
    peer_verified = bad == 0;
    os_complete(complete, peer_verified);
    CFRelease(der);
    CFRelease(chain);
    CFRelease(ref);
}
