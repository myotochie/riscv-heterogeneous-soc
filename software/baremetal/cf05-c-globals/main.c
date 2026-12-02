volatile int initialized = 17;
volatile int counter;
const int lookup[2] = {25, 3};
int main(void) {
    volatile const int *p = lookup;
    if (counter != 0 || initialized != 17 || p[0] != 25 || p[1] != 3)
        return 1;
    counter = initialized + p[0];
    initialized += p[1];
    if (initialized != 20 || counter != 42) return 2;
    return counter;
}
