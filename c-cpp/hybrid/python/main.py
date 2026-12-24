"""Python entry point: calls into C++ through the Cython module."""

from wrapper import greeting


def run_main() -> None:
    """Run the program (the profilers call this function)."""
    print(greeting("main"))


if __name__ == "__main__":
    run_main()
