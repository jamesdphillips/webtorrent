/* Process-lifetime OS blocks. */
#include "os-block.h"
#include "os-block-runtime.h"

long descriptor[2];

void *os_block(char *name) {
	char *block;
	void *function;
	function = dlsym((void *)-2, name);
	if (function == 0) return 0;
	block = calloc(1, 32);
	if (block == 0) return 0;
	descriptor[1] = 32;
	*(void **)block = (void *)&_NSConcreteGlobalBlock;
	*(int *)(block + 8) = 268435456;
	*(void **)(block + 16) = function;
	*(void **)(block + 24) = descriptor;
	return block;
}

/* Boolean completion. */
int os_complete(char *block, int ok) {
	typedef void Completion(void *, unsigned char);
	Completion *invoke;
	invoke = *(Completion **)(block + 16);
	invoke(block, ok);
	return 0;
}
