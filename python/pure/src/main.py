"""Entry point of the project. Replace it with your own code."""


def greeting(name: str) -> str:
    """Return a greeting for ``name``."""
    return f"Hello from {name}"


def run_main() -> None:
    """Run the program (the profilers call this function)."""
    print(greeting("main"))


if __name__ == "__main__":
    run_main()
