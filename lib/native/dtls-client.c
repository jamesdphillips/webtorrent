#include "os-block.h"
#include "dtls.h"
#include "os-network.h"
void *queue,*conn,*verify_block,*receiver,*done;
int failed,ready,tcp,notify;
int frame(void *bytes,int size){
	return fwrite(&size,4,1,__stdoutp)!=1||fwrite(bytes,1,size,__stdoutp)!=size;
}
void receive(void){
	if(tcp)nw_connection_receive(conn,1,4096,receiver);
	else nw_connection_receive_message(conn,receiver);
}
void dtls_receive(void *self,void *data,void *context,int complete,void *error){
	void *map,*bytes;
	long size;
	if(data){
		map=dispatch_data_create_map(data,&bytes,&size);
		if(frame(bytes,size))failed=1;
		dispatch_release(map);
	}
	if(error||!data||(tcp&&complete))failed=1;
	if(failed)frame(0,0);else receive();
}
void dtls_state(void *self,int state,void *error){
	if(state==3||state==4){
		if(state==3){
			if(notify){ready=-1;fwrite(&ready,4,1,__stdoutp);}
			ready=1;receive();
		}
		else { failed=1;if(ready)frame(0,0);}
		dispatch_semaphore_signal(done);
	}
}
int main(int argc,char **argv){
	void *ep,*p,*configure,*state,*data,*defaults;
	char packet[4096];
	int size,got,secure;
	long now;
	if(argc==1){
		now=clock_gettime_nsec_np(4);
		return fwrite(&now,8,1,__stdoutp)!=1;
	}
	notify=argc==9||argc==11;
	if(notify){if(strcmp(argv[argc-1],"+"))return 1;argc--;}
	if(argc!=8&&argc!=10)return 1;
	tcp=!strcmp(argv[3],"tls")||!strcmp(argv[3],"tcp");
	secure=!tcp&&strcmp(argv[3],"-");
	if(secure&&(read_fingerprint()||read_identity(argv[7])))return 1;
	setbuf(__stdoutp,0);
	queue=dispatch_queue_create(argv[1],0);
	done=dispatch_semaphore_create(0);
	defaults=_nw_parameters_configure_protocol_default_configuration;
	configure=tcp?(!strcmp(argv[3],"tls")?defaults:_nw_parameters_configure_protocol_disable):(secure?os_block(argv[3]):_nw_parameters_configure_protocol_disable);
	verify_block=os_block(argv[4]);
	state=os_block(argv[5]);
	receiver=os_block(argv[6]);
	if(!configure||!verify_block||!state||!receiver)return 2;
	p=(tcp?nw_parameters_create_secure_tcp:nw_parameters_create_secure_udp)(configure,defaults);
	if(argc==10) nw_parameters_set_local_endpoint(p,nw_endpoint_create_host(argv[8],argv[9]));
	ep=nw_endpoint_create_host(argv[1],argv[2]);
	conn=nw_connection_create(ep,p);
	nw_connection_set_queue(conn,queue);
	nw_connection_set_state_changed_handler(conn,state);
	nw_connection_start(conn);
	if(dispatch_semaphore_wait(done,dispatch_time(0,10000000000L))||failed||(secure&&!verified))return 3;
	while(!failed&&(got=fread(&size,1,4,__stdinp))!=0){
		if(got!=4||size<1||size>4096||fread(packet,1,size,__stdinp)!=size)return 4;
		data=dispatch_data_create(packet,size,queue,0);
		nw_connection_send(conn,data,_nw_content_context_default_message,1,_nw_connection_send_idempotent_content);
		dispatch_release(data);
	}
	nw_connection_cancel(conn);
	nw_release(conn);
	nw_release(ep);
	nw_release(p);
	return failed?3:0;
}
