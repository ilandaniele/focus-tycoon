extends TestCase

const TOP := 50.0
const STEP := 1.0 / 60.0


func test_walking_speeds_up_little_by_little() -> void:
	var velocity := Vector2.ZERO
	var fastest_change := 0.0
	for _i in 60:
		var next := Gait.velocity(velocity, Vector2(500, 0), TOP, true, STEP)
		fastest_change = maxf(fastest_change, (next - velocity).length())
		velocity = next
	assert_true(is_equal_approx(velocity.x, TOP))
	assert_true(fastest_change < TOP / 10.0)


func test_it_arrives_slowly_without_passing_the_point() -> void:
	var velocity := Vector2.ZERO
	var left := Vector2(120, 0)
	var steps := 0
	while left.length() > 2.0 and steps < 1000:
		velocity = Gait.velocity(velocity, left, TOP, true, STEP)
		left -= velocity * STEP
		steps += 1
	assert_true(left.x > 0.0)
	assert_true(velocity.length() < TOP / 2.0)


func test_a_change_of_direction_bends_the_path() -> void:
	var velocity := Gait.velocity(Vector2(TOP, 0), Vector2(0, 300), TOP, false, STEP)
	assert_true(velocity.x > TOP * 0.8)
	assert_true(velocity.y > 0.0)
