# distutils: language = c++
"""Python bindings for the C++ code. Add your own declarations here."""

from libcpp.string cimport string
from libcpp.string_view cimport string_view


cdef extern from "greeting.hpp" namespace "app":
    string cpp_greeting "app::greeting"(string_view name)


def greeting(name: str) -> str:
    """Return the greeting built by the C++ function ``app::greeting``."""
    encoded = name.encode()
    return cpp_greeting(string_view(encoded, len(encoded))).decode()
