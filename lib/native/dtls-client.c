#include "os-block.h"
#include "dtls.h"
#include "os-network.h"
void *queue,*conn,*verify_block,*rx,*done,*state;
int failed,ready,tcp,notify;
int frame(void *buf,int n){
	return fwrite(&n,4,1,__stdoutp)!=1||fwrite(buf,1,n,__stdoutp)!=n;
}
void receive(void){
	if(tcp)nw_connection_receive(conn,1,4096,rx);
	else nw_connection_receive_message(conn,rx);
}
void dtls_receive(void *self,void *data,void *context,int end,void *err){
	void *map,*buf;
	long n;
	if(data){
		map=dispatch_data_create_map(data,&buf,&n);
		if(frame(buf,n))failed=1;
		dispatch_release(map);
	}
	if(err||!data||(tcp&&end))failed=1;
	if(failed)frame(0,0);else receive();
}
void dtls_state(void *self,int state,void *err){
	if(state==3||state==4){
		if(state==3){
			if(notify){ready=-1;fwrite(&ready,4,1,__stdoutp);}
			ready=1;receive();
		}
		else { failed=1;if(ready)frame(0,0);}
		dispatch_semaphore_signal(done);
	}
}
static void run(void){
	nw_connection_set_queue(conn,queue);
	nw_connection_set_state_changed_handler(conn,state);
	nw_connection_start(conn);
}
void dtls_accept(void *self,void *c){
	if(conn){nw_connection_cancel(c);return;}
	conn=c;nw_retain(c);run();
}
int main(int argc,char **argv){
	void *ep,*p,*cfg,*data,*def;
	char buf[4096];
	int n,nr,secure,srv;
	long t;
	if(argc==1){
		t=clock_gettime_nsec_np(4);
		return fwrite(&t,8,1,__stdoutp)!=1;
	}
	notify=argc==9||argc==11;
	if(notify){if(strcmp(argv[argc-1],"+"))return 1;argc--;}
	if(argc!=8&&argc!=10)return 1;
	tcp=!strcmp(argv[3],"tls")||!strcmp(argv[3],"tcp");
	secure=!tcp&&strcmp(argv[3],"-");
	srv=!strcmp(argv[1],"-");
	if(srv&&(!secure||argc!=10))return 1;
	if(secure&&(read_fingerprint()||read_identity(argv[7])))return 1;
	setbuf(__stdoutp,0);
	queue=dispatch_queue_create(argv[1],0);
	done=dispatch_semaphore_create(0);
	def=_nw_parameters_configure_protocol_default_configuration;
	cfg=tcp?(!strcmp(argv[3],"tls")?def:_nw_parameters_configure_protocol_disable):(secure?os_block(argv[3]):_nw_parameters_configure_protocol_disable);
	verify_block=os_block(argv[4]);
	state=os_block(argv[5]);
	rx=os_block(argv[6]);
	if(!cfg||!verify_block||!state||!rx)return 2;
	p=(tcp?nw_parameters_create_secure_tcp:nw_parameters_create_secure_udp)(cfg,def);
	if(argc==10) nw_parameters_set_local_endpoint(p,nw_endpoint_create_host(argv[8],argv[9]));
	if(srv){
		ep=nw_listener_create(p);if(!ep)return 2;
		nw_listener_set_queue(ep,queue);
		nw_listener_set_new_connection_handler(ep,os_block("dtls_accept"));
		nw_listener_start(ep);
	}else{
		ep=nw_endpoint_create_host(argv[1],argv[2]);
		conn=nw_connection_create(ep,p);run();
	}
	if(dispatch_semaphore_wait(done,dispatch_time(0,10000000000L))||failed||(secure&&!verified))return 3;
	while(!failed&&(nr=fread(&n,1,4,__stdinp))!=0){
		if(nr!=4||n<1||n>4096||fread(buf,1,n,__stdinp)!=n)return 4;
		data=dispatch_data_create(buf,n,queue,0);
		nw_connection_send(conn,data,_nw_content_context_default_message,1,_nw_connection_send_idempotent_content);
		dispatch_release(data);
	}
	nw_connection_cancel(conn);
	nw_release(conn);
	if(srv)nw_listener_cancel(ep);
	nw_release(ep);
	nw_release(p);
	return failed?3:0;
}
