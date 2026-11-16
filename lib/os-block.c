/* Process-lifetime OS blocks. */

extern int _NSConcreteGlobalBlock, ffi_type_pointer, ffi_type_uint8, ffi_type_void;
extern void *calloc(int, int);
extern void *dlsym(void *, char *);
extern int ffi_prep_cif(void *, int, int, void *, void **);
extern void ffi_call(void *, void *, void *, void **);
long block_descriptor[2];

void *os_block(char *name) {
	char *block;
	void *function;
	function = dlsym((void *)-2, name);
	if (function == 0) return 0;
	block = calloc(1, 32);
	if (block == 0) return 0;
	block_descriptor[1] = 32;
	*(void **)block = (void *)&_NSConcreteGlobalBlock;
	*(int *)(block + 8) = 268435456;
	*(void **)(block + 16) = function;
	*(void **)(block + 24) = block_descriptor;
	return block;
}

/* Boolean completion. */
int os_complete(char *block, int ok) {
	void *types[2];
	void *values[2];
	long cif[8];
	int status;
	types[0] = (void *)&ffi_type_pointer;
	types[1] = (void *)&ffi_type_uint8;
	values[0] = (void *)&block;
	values[1] = (void *)&ok;
	status = ffi_prep_cif(cif, 1, 2, (void *)&ffi_type_void, types);
	if (status == 0) ffi_call(cif, *(void **)(block + 16), 0, values);
	return status;
}
