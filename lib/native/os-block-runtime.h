extern int _NSConcreteGlobalBlock;
void *calloc(unsigned long, unsigned long);
void *dlsym(void *, char *);
typedef struct {void *isa;int flags,reserved;void *fn,*desc;} os_block_t;
typedef void (*os_completion_t)(void *,unsigned char);
typedef char os_block_size[(sizeof(os_block_t)==32)?1:-1];
