from wrapper import greeting


def test_greeting_comes_from_cpp() -> None:
    assert greeting("demo") == "Hello from demo"
