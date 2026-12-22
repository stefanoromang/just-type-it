"""From any directory: python3 /path/to/Tests/performance/mac/compare.py"""
import os
from pathlib import Path
from statistics import median
import subprocess
import tempfile
from time import perf_counter_ns

here = Path(__file__).resolve().parent
tests = here.parents[1]
source = Path("Sources/JustTypeIt/TextUtil.swift")
original = "d666bc0c7ca3cc049b5bc51de1a7775cf27ce51c"
expected = b"verified 7 documents; checksum 2542641030\n"

with tempfile.TemporaryDirectory() as scratch:
    tmp = Path(scratch)
    old = tmp / "TextUtil.swift"
    old.write_bytes(subprocess.check_output(["git", "show", f"{original}:{source}"], cwd=tests.parent))
    inputs = {"old": old, "new": tests.parent / source}
    samples = {label: [] for label in inputs}
    for label, path in inputs.items():
        subprocess.run(["swiftc", "-swift-version", "5", "-O", path, here / "main.swift", "-o", tmp / label], check=True)

    env = dict(os.environ, JTI_LOOPS="90")
    for i in range(8):  # First pair warms both binaries; alternate order thereafter.
        for label in (inputs if i % 2 == 0 else reversed(inputs)):
            start = perf_counter_ns()
            output = subprocess.check_output([tmp / label], cwd=tests, env=env)
            elapsed_ms = (perf_counter_ns() - start) / 1e6
            if output != expected:
                raise SystemExit(f"{label}: unexpected output {output!r}")
            if i:
                samples[label].append(elapsed_ms)
    print(expected.decode().strip())
    for label, values in samples.items():
        print(f"{label}: median {median(values):.3f} ms; samples (ms):", ", ".join(f"{v:.3f}" for v in values))
