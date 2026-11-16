/* Apple arm64 Blocks ABI. No captures; blocks live until process exit. */
extern int _NSConcreteGlobalBlock;
extern void *calloc(int count, int size);
extern void *dlsym(void *handle, char *name);
extern int ffi_type_pointer;
extern int ffi_type_uint8;
extern int ffi_type_void;
extern int ffi_prep_cif(void *cif, int abi, int count, void *result, void **types);
extern void ffi_call(void *cif, void *function, void *result, void **values);
long block_descriptor[2] = {0, 32};

void *os_block(char *name) {
    char *block;
    void *function;
    function = dlsym((void *)-2, name);
    if (function == 0) return 0;
    block = calloc(1, 32);
    if (block == 0) return 0;
    *(void **)block = (void *)&_NSConcreteGlobalBlock;
    *(int *)(block + 8) = 268435456;
    *(void **)(block + 16) = function;
    *(void **)(block + 24) = block_descriptor;
    return block;
}

/* Invoke an OS completion block with one Boolean argument. */
int os_complete(char *block, int accepted) {
    void *types[2];
    void *values[2];
    long cif[8];
    int status;
    types[0] = (void *)&ffi_type_pointer;
    types[1] = (void *)&ffi_type_uint8;
    values[0] = (void *)&block;
    values[1] = (void *)&accepted;
    status = ffi_prep_cif(cif, 1, 2, (void *)&ffi_type_void, types);
    if (status == 0) ffi_call(cif, *(void **)(block + 16), 0, values);
    return status;
}
