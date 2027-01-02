cat > a.c <<'C'
#include <math.h>
#include <pthread.h>
#include <stdio.h>
static void *f(void *p) { *(double *)p = sqrt(*(double *)p); return 0; }
int main(void) { double x = 1764; pthread_t t; pthread_create(&t, 0, f, &x); pthread_join(t, 0); printf("%.0f\n", x); return 0; }
C
gcc -O2 -Wall a.c -o a -lm -pthread
./a | grep -x 42
