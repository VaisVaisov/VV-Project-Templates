#include <gtest/gtest.h>

#include "greeting.hpp"

TEST(Greeting, NamesTheCaller) { EXPECT_EQ(app::greeting("test"), "Hello from test"); }
