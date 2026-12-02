/* Freestanding smoke test: automatic storage only, no libc or global data. */
__attribute__((noinline)) static int add(int a, int b) {
    volatile int x = a;
    volatile int y = b;
    return x + y;
}
int main(void) {
    volatile int a = 19;
    volatile int b = 23;
    return add(a, b);
}
