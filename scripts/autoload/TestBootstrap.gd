extends Node
## Test bootstrap for Payback Town test suites.
## Only activates in debug builds when a --run-* flag is on the command line.
## Release builds skip all test entry points — no test code ships to players.

## Path to the test scene/script to run, set in _ready() when a flag is present.
var test_to_run: String = ""
## Optional seed argument for --run-fuzz-test.
var test_seed: int = 0

## Map of CLI flag -> test script path.
const TEST_FLAGS := {
	"--run-smoke-test": "res://tests/DemoFlowTest.gd",
	"--run-unit-tests": "res://tests/unit/gamestate_unit.gd",
	"--run-i18n-audit": "res://tests/i18n_audit.gd",
	"--run-schema-test": "res://tests/schema_test.gd",
	"--run-economy-sim": "res://tests/sim/economy_sim.gd",
	"--run-fuzz-test": "res://tests/fuzz/fuzz_test.gd",
	"--run-lint-style": "res://tests/lint_style.gd",
	"--run-e2e-social": "res://tests/e2e_social_test.gd",
}

## Returns true when tests are allowed to run (debug build or PAYBACK_TESTS=1).
## Release builds must contain no test entry points.
func tests_allowed() -> bool:
	if OS.is_debug_build():
		return true
	var payback_tests := OS.get_environment("PAYBACK_TESTS")
	return not payback_tests.is_empty() and payback_tests != "0"

func _ready() -> void:
	if not tests_allowed():
		return
	var args := OS.get_cmdline_args()
	for flag in TEST_FLAGS.keys():
		if args.has(flag):
			test_to_run = TEST_FLAGS[flag]
			# --run-fuzz-test accepts an optional seed as the next argument.
			if flag == "--run-fuzz-test":
				var idx := args.find(flag)
				if idx >= 0 and idx + 1 < args.size():
					test_seed = int(args[idx + 1])
			return

## Returns true when a test suite should run instead of the main game UI.
func is_test_mode() -> bool:
	return not test_to_run.is_empty()
