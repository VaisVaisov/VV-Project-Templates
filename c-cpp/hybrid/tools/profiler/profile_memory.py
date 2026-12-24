import sys
import tracemalloc
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path += [str(ROOT / "python"), str(ROOT / "cmake-build-linux-debug/python")]

from main import run_main  # noqa: E402

TOP = 10


def profile() -> None:
    output_dir = ROOT / "profiles"
    output_dir.mkdir(exist_ok=True)

    tracemalloc.start()
    run_main()
    stats = tracemalloc.take_snapshot().statistics("lineno")

    output_file = output_dir / "memory_stats.txt"
    output_file.write_text("".join(f"{stat}\n" for stat in stats))

    print(f"=== Top {TOP} memory allocations ===")
    for stat in stats[:TOP]:
        print(stat)
    print(f"\nSaved: {output_file}")


if __name__ == "__main__":
    profile()
