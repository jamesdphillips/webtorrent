#include "os.h"
#include "os-block-runtime.h"

long desc[2]={0,32};

void *os_block(char *name){
	os_block_t *b;
	void *fn=dlsym((void *)-2,name);
	b=calloc(1,32);
	if(!fn||!b)return 0;
	b->isa=&_NSConcreteGlobalBlock;
	b->flags=268435456;
	b->fn=fn;
	b->desc=desc;
	return b;
}
void os_complete(char *b,int ok){
	((os_completion_t)((os_block_t*)b)->fn)(b,ok);
}
