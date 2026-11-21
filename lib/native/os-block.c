#include "os-block.h"
#include "os-block-runtime.h"

long desc[2]={0,32};

void *os_block(char *name){
	char *block;
	void *invoke;
	invoke=dlsym((void *)-2,name);
	block=calloc(1,32);
	if(!invoke||!block)return 0;
	*(void **)block=(void *)&_NSConcreteGlobalBlock;
	*(int *)(block+8)=268435456;
	*(void **)(block+16)=invoke;
	*(void **)(block+24)=desc;
	return block;
}
void os_complete(char *block,int ok){
	((void (*)(void *,unsigned char))*(void **)(block+16))(block,ok);
}
