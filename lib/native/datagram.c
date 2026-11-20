#include "os-datagram.h"
int io(int fd,char *data,int size,int output) {
 int at; long n;
 at=0;
 while(at<size) {
  if(output) n=write(fd,data+at,size-at); else n=read(fd,data+at,size-at);
  if(n<=0)return at ? -1 : n;
  at+=n;
 }
 return at;
}
int map(char *a) {
 char ip[4];
 if((a[1]!=2&&a[1]!=30)||a[0]!=(a[1]==2?16:28))return 0;
 if(a[1]==2) {
  memcpy(ip,a+4,4); memset(a+4,0,24);
  a[0]=28; a[1]=30; a[18]=-1; a[19]=-1; memcpy(a+20,ip,4);
 }
 return 1;
}
void unmap(char *a) {
 if(a[1]==30&&!memcmp(a+8,"\0\0\0\0\0\0\0\0\0\0\377\377",12)) {
  memcpy(a+4,a+20,4); memset(a+8,0,20); a[0]=16; a[1]=2;
 }
}
int main(int argc,char **argv) {
 struct addrinfo hints,*list,*p;
 struct pollfd fds[2];
 char *buf;
 int fd,zero,size,port,delay,tcp; unsigned len; long n;
 if(argc==1) { n=clock_gettime_nsec_np(4); return io(1,(char *)&n,8,1)!=8; }
 if(argc==5 && !strcmp(argv[1],"accept")) {
  if(setpgid(0,0))return 2;
  fd=accept(3,0,0);if(fd<0)return 2;close(3);
  if(dup2(fd,0)<0 || dup2(fd,1)<0)return 2;
  if(fd>1)close(fd);return execv(argv[2],argv+2);
 }
 tcp=argc==6 && !strcmp(argv[1],"listen");if(tcp)argv++;
 buf=malloc(65564); if(!buf)return 1;
 if((argc==4||(argc==5&&!strcmp(argv[4],"all")))&&!strcmp(argv[1],"resolve")) {
  memset(&hints,0,sizeof(hints)); hints.type=2;
  if(getaddrinfo(argv[2],argv[3],&hints,&list))return 1;
  n=0;
  for(p=list;p;p=p->next) {
   if((p->family!=2&&p->family!=30)||p->length>28) continue;
   memset(buf,0,28); memcpy(buf,p->address,p->length); unmap(buf);
   if(io(1,buf,28,1)!=28)return 1;
   n++; if(argc==4) break;
  }
  return !n;
 }
 if(argc!=2 && !tcp)return 1;
 port=atoi(argv[1]); if(port<0||port>65535)return 1;
 fd=socket(30,tcp?1:2,0); if(fd<0)return 2;
 size=1;if(tcp && setsockopt(fd,65535,4,&size,4))return 2;
 size=131072;
 if(setsockopt(fd,65535,4097,&size,4)||setsockopt(fd,65535,4098,&size,4))return 2;
 zero=0; if(setsockopt(fd,41,27,&zero,4))return 2;
 memset(buf,0,28); buf[0]=28; buf[1]=30;
 buf[2]=port/256; buf[3]=port%256;
 if(!strcmp(argv[1],"bind")&&io(0,buf,28,0)!=28)return 4;
 if(!map(buf))return 4;
 if(bind(fd,buf,28))return 2;
 if(tcp) {
  if(listen(fd,32) || dup2(fd,3)<0)return 2;
  if(fd!=3)close(fd);return execv(argv[2],argv+2);
 }
 len=28; if(getsockname(fd,buf,&len))return 2;
 unmap(buf);
 size=28; if(io(1,(char *)&size,4,1)!=4||io(1,buf,28,1)!=28)return 3;
 fds[0].fd=0; fds[0].events=1; fds[1].fd=fd; fds[1].events=1;
 delay=-1;
 for(;;) {
  n=poll(fds,2,delay); if(n<0)return 3;
  if(!n) { delay=-1; if(io(1,(char *)&zero,4,1)!=4)return 3; continue; }
  if(fds[0].returned) {
   n=io(0,(char *)&size,4,0); if(!n)return 0;
   if(n!=4)return 4;
   if(size<=0) { zero=size;if(io(0,(char *)&delay,4,0)!=4||delay< -1)return 4; continue; }
   if(size<28||size>65563||io(0,buf,size,0)!=size)return 4;
   if(!map(buf))return 4;memset(buf+4,0,4); if(sendto(fd,buf+28,size-28,0,buf,28)!=size-28) continue;
  }
  if(fds[1].returned) {
   memset(buf,0,28); len=28;
   n=recvfrom(fd,buf+28,65535,0,buf,&len); if(n<0) continue;delay=-1;
   unmap(buf); size=n+28;
   n=clock_gettime_nsec_np(4)/1000;memcpy(buf+(buf[1]==2?8:4),&n,4);
   if(io(1,(char *)&size,4,1)!=4||io(1,buf,size,1)!=size)return 3;
  }
 }
}
