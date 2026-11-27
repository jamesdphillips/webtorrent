#include "os.h"
#include "dtls.h"
#include "os-security.h"
void *ident;
char pin[33];
int valid;
unsigned short tls[2];
void dtls_configure(void *self,void *opts){
	opts=nw_tls_copy_sec_protocol_options(opts);
	sec_protocol_options_set_peer_authentication_required(opts,1);
	sec_protocol_options_set_local_identity(opts,ident);
	sec_protocol_options_set_verify_block(opts,verify,q);
	sec_release(opts);
}
void dtls_verify(void *self,void *meta,void *trust,char *reply){
	void *ref,*chain,*der;
	char sum[32];
	ref=sec_trust_copy_ref(trust);
	chain=0;der=0;valid=0;
	if(ref) chain=SecTrustCopyCertificateChain(ref);
	if(chain&&CFArrayGetCount(chain)>0)
		der=SecCertificateCopyData(CFArrayGetValueAtIndex(chain,0));
	if(der){
		CC_SHA256(CFDataGetBytePtr(der),CFDataGetLength(der),sum);
		valid=timingsafe_bcmp(sum,pin,32)==0;
	}
	tls[0]=sec_protocol_metadata_get_negotiated_tls_ciphersuite(meta);
	tls[1]=sec_protocol_metadata_get_negotiated_tls_protocol_version(meta);
	os_complete(reply,valid);
	if(der) CFRelease(der);
	if(chain) CFRelease(chain);
	if(ref) CFRelease(ref);
}
int load_auth(char *pass){
	char buf[8192];
	int size;
	void *k[2],*v[2];
	void *list,*opts,*data,*ref;
	if(read(4,pin,33)!=32)return 1;
	size=read(3,buf,8192);
	if(size<1||size==8192)return 1;
	data=CFDataCreate(0,buf,size);
	k[0]=kSecImportExportPassphrase;
	k[1]=kSecImportToMemoryOnly;
	v[0]=CFStringCreateWithCString(0,pass,134217984);
	v[1]=kCFBooleanTrue;
	if(!data||!v[0])return 1;
	opts=CFDictionaryCreate(0,k,v,2,0,0);
	if(!opts||SecPKCS12Import(data,opts,&list)||!CFArrayGetCount(list))return 1;
	ref=CFDictionaryGetValue(CFArrayGetValueAtIndex(list,0),kSecImportItemIdentity);
	if(!ref)return 1;
	return (ident=sec_identity_create(ref))==0;
}
