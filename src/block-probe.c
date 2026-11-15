extern void *os_block(char *name);
extern int os_complete(char *block, int accepted);
extern void *dispatch_get_global_queue(long priority, long flags);
extern void dispatch_sync(void *queue, void *block);
int calls;
int accepted_value;
void block_probe_call(void *self) { calls++; }
void block_probe_complete(void *self, int accepted) { accepted_value = accepted; }
int main(int argc, char **argv) {
    void *block;
    if (argc != 3) return 1;
    block = os_block(argv[1]);
    if (block == 0) return 2;
    dispatch_sync(dispatch_get_global_queue(0, 0), block);
    if (calls != 1) return 3;
    block = os_block(argv[2]);
    if (block == 0) return 4;
    if (os_complete(block, 1)) return 5;
    if (accepted_value != 1) return 6;
    if (os_complete(block, 0)) return 7;
    if (accepted_value != 0) return 8;
    return 0;
}
