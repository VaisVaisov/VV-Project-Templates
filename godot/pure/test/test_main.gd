extends GutTest

const Main = preload("res://scripts/main.gd")


func test_greeting() -> void:
	var main := Main.new()
	assert_eq(main.greeting("Demo"), "Hello from Demo")
	main.free()
