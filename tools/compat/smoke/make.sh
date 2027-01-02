# needs: gcc
printf '#include <stdio.h>\nint main(void){puts("made");return 0;}\n' > a.c
printf 'all: a\n\t./a\na: a.c\n\t$(CC) a.c -o a\n' > Makefile
make | grep -x made
