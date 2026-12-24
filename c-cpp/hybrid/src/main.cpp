#include <iostream>

#include "greeting.hpp"

int main() {
    std::cout << app::greeting("main") << '\n';
    return 0;
}
