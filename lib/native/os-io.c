#include "os-io.h"
int io(int fd,void *data,int sz,int out){
 char *buf;int at;long n;
 buf=data;at=0;
 while(at<sz){
  if(out)n=write(fd,buf+at,sz-at);else n=read(fd,buf+at,sz-at);
  if(n<=0)return at?-1:n;
  at+=n;
 }
 return at;
}
int frame(void *buf,int n){return io(1,&n,4,1)!=4||io(1,buf,n,1)!=n;}
int os_clock(void){long n=clock_gettime_nsec_np(4);return io(1,&n,8,1)!=8;}
