#pragma once

#include <string>
#include <string_view>

namespace app {

// Replace with your own code.
[[nodiscard]] inline std::string greeting(std::string_view name) {
    return std::string{"Hello from "} + std::string{name};
}

} // namespace app
