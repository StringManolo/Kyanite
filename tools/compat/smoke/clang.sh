printf '#include <stdio.h>\nint main(void){puts("c42");return 0;}\n' > a.c
printf '#include <iostream>\n#include <string>\nint main(){std::string s="cpp42";std::cout<<s<<"\\n";}\n' > b.cpp
clang a.c -o a
./a | grep -x c42
clang++ b.cpp -o b
./b | grep -x cpp42
