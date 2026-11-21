#include "os-block.h"
#include "os-block-runtime.h"

long desc[2]={0,32};

void *os_block(char *name){
	char *b;
	void *fn=dlsym((void *)-2,name);
	b=calloc(1,32);
	if(!fn||!b)return 0;
	*(void **)b=(void *)&_NSConcreteGlobalBlock;
	*(int *)(b+8)=268435456;
	*(void **)(b+16)=fn;
	*(void **)(b+24)=desc;
	return b;
}
void os_complete(char *b,int ok){
	((void (*)(void *,unsigned char))*(void **)(b+16))(b,ok);
}
