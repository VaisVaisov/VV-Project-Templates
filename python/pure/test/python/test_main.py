from main import greeting


def test_greeting() -> None:
    assert greeting("demo") == "Hello from demo"
