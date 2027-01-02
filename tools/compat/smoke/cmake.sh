# needs: g++ make
printf 'int main(){return 0;}\n' > a.cpp
printf 'cmake_minimum_required(VERSION 3.16)\nproject(k CXX)\nadd_executable(a a.cpp)\n' > CMakeLists.txt
cmake -S . -B build
cmake --build build
./build/a
