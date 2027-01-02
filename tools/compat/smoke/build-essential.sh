# needs: zlib1g-dev pkgconf
cat > z.c <<'C'
#include <stdio.h>
#include <zlib.h>
int main(void) { puts(zlibVersion()); return 0; }
C
gcc z.c -o zc $(pkg-config --cflags --libs zlib)
g++ -x c++ z.c -o zcpp $(pkg-config --cflags --libs zlib)
./zc
./zcpp
