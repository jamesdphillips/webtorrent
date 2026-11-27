#include "os.h"
#include "dtls.h"
#include "os-network.h"
#include "os-security.h"
void*q,*conn,*verify,*rx,*sem,*st;
int fail,up,tcp,note;
char*name;
void tls_name(void*s,void*o){
 o=nw_tls_copy_sec_protocol_options(o);
 sec_protocol_options_set_tls_server_name(o,name);
 sec_release(o);
}
void receive(void){
	if(tcp)nw_connection_receive(conn,1,4096,rx);
	else nw_connection_receive_message(conn,rx);
}
void dtls_receive(void*self,void*data,void*context,int end,void*err){
	void*map,*buf;
	long n;
	if(data){
		map=dispatch_data_create_map(data,&buf,&n);
		if(frame(buf,n))fail=1;
		dispatch_release(map);
	}
	if(err||!data||(tcp&&end)||fail)dtls_state(self,4,err);else receive();
}
void dtls_state(void*self,int st,void*err){
	if(st==3||st==4){
		if(st==3){
			if(note){io(5,tls,4,1);up=-1;io(1,&up,4,1);}
			up=1;receive();
		}
		else{fail=1;if(up)frame(0,0);}
		dispatch_semaphore_signal(sem);
	}
}
void sent(void*s,void*e){if(e)fail=1;dispatch_semaphore_signal(sem);}
void run(void){
	nw_connection_set_queue(conn,q);
	nw_connection_set_state_changed_handler(conn,st);
	nw_connection_start(conn);
}
void dtls_accept(void*self,void*c){
	if(conn){nw_connection_cancel(c);return;}
	conn=c;nw_retain(c);run();
}
int main(int argc,char**argv){
	void*ep,*p,*cfg,*data,*def;
	char buf[4096];
	int n,nr,secure,srv;
	if(argc==1)return os_clock();
	note=argc==9||argc==11;
	if(note){if(strcmp(argv[argc-1],"+"))return 1;argc--;}
	if(argc!=8&&argc!=10)return 1;
	tcp=!strcmp(argv[3],"tcp")+2*!strcmp(argv[3],"tls")+3*!strcmp(argv[3],"tls-name");
	secure=!tcp&&strcmp(argv[3],"-");name=argv[7];
	srv=!strcmp(argv[1],"-");
	if(srv&&(!secure||argc!=10))return 1;
	if(secure&&load_auth(argv[7]))return 1;
	q=dispatch_queue_create(argv[1],0);
	sem=dispatch_semaphore_create(0);
	def=_nw_parameters_configure_protocol_default_configuration;
	cfg=secure?os_block(argv[3]):tcp==3?os_block("tls_name"):tcp==2?def:_nw_parameters_configure_protocol_disable;
	verify=os_block(argv[4]);
	st=os_block(argv[5]);
	rx=os_block(argv[6]);
	if(!cfg||!verify||!st||!rx)return 2;
	data=os_block("sent");if(!data)return 2;
	p=(tcp?nw_parameters_create_secure_tcp:nw_parameters_create_secure_udp)(cfg,def);
	def=data;
	if(argc==10)nw_parameters_set_local_endpoint(p,nw_endpoint_create_host(argv[8],argv[9]));
	if(srv){
		ep=nw_listener_create(p);if(!ep)return 2;
		nw_listener_set_queue(ep,q);
		nw_listener_set_new_connection_handler(ep,os_block("dtls_accept"));
		nw_listener_start(ep);
	}else{
		ep=nw_endpoint_create_host(argv[1],argv[2]);
		conn=nw_connection_create(ep,p);run();
	}
	for(nr=0;;){
		if(dispatch_semaphore_wait(sem,nr?-1:dispatch_time(0,60000000000L))||fail||!nr&&secure&&!valid)return 3;
		nr=io(0,&n,4,0);if(!nr)break;
		if(nr!=4||n<1||n>4096||io(0,buf,n,0)!=n)return 4;
		data=dispatch_data_create(buf,n,q,0);
		nw_connection_send(conn,data,_nw_content_context_default_message,1,def);
		dispatch_release(data);
	}
	nw_connection_cancel(conn);
	nw_release(conn);
	if(srv)nw_listener_cancel(ep);
	nw_release(ep);
	nw_release(p);
	return fail?3:0;
}
