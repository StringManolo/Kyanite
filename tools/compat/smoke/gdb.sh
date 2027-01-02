# needs: gcc
printf 'int f(int x){return x;}\nint main(void){return f(42)-42;}\n' > a.c
gcc -g -O0 a.c -o a
gdb -batch -ex 'break f' -ex run -ex 'print x' ./a > out 2>&1 || { cat out; false; }
grep -q '= 42' out || { cat out; false; }
