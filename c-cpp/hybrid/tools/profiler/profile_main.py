import cProfile
import pstats
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path += [str(ROOT / "python"), str(ROOT / "cmake-build-linux-debug/python")]

from main import run_main  # noqa: E402


def profile() -> None:
    output_dir = ROOT / "profiles"
    output_dir.mkdir(exist_ok=True)

    profiler = cProfile.Profile()
    profiler.enable()
    run_main()
    profiler.disable()

    prof_file = output_dir / "profile.prof"
    with (output_dir / "profile_stats.txt").open("w") as stream:
        stats = pstats.Stats(profiler, stream=stream)
        stats.sort_stats("cumulative")
        stats.print_stats()

    profiler.dump_stats(prof_file)
    print(f"Saved: {prof_file} — visualize: snakeviz {prof_file}")


if __name__ == "__main__":
    profile()
