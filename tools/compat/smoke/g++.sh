cat > a.cpp <<'C'
#include <iostream>
#include <stdexcept>
#include <thread>
#include <vector>
int main() {
  std::vector<int> v{20, 22}; int s = 0;
  std::thread t([&] { for (int i : v) s += i; }); t.join();
  try { throw std::runtime_error("ok"); } catch (const std::exception &e) { std::cout << s << e.what() << "\n"; }
}
C
g++ -std=c++17 -Wall a.cpp -o a -pthread
./a | grep -x 42ok
