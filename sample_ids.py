#!/usr/bin/env python3
from __future__ import annotations

import argparse
from pathlib import Path

import numpy as np


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description="Sample a reproducible set of molecule IDs for smalltest.")
    source = parser.add_mutually_exclusive_group(required=True)
    source.add_argument("--ids-file", help="Input text file containing candidate IDs, one per line")
    source.add_argument("--start", type=int, help="Inclusive start of numeric ID range")
    parser.add_argument("--end", type=int, help="Inclusive end of numeric ID range; required with --start")
    parser.add_argument("--target-size", type=int, default=10000, help="Number of IDs to sample")
    parser.add_argument("--seed", type=int, default=42, help="Random seed")
    parser.add_argument("--output", required=True, help="Output text file path")
    return parser.parse_args()


def load_candidates(args: argparse.Namespace) -> list[int]:
    if args.ids_file:
        path = Path(args.ids_file)
        if not path.is_file():
            raise FileNotFoundError(f"Missing ids file: {path}")
        candidates: list[int] = []
        with path.open("r", encoding="utf-8") as handle:
            for line in handle:
                line = line.strip()
                if not line:
                    continue
                try:
                    candidates.append(int(line))
                except ValueError:
                    continue
        if not candidates:
            raise RuntimeError(f"No valid IDs found in: {path}")
        return sorted(set(candidates))

    if args.end is None:
        raise ValueError("--end is required when using --start")
    if args.start > args.end:
        raise ValueError(f"Invalid range: start={args.start} end={args.end}")
    return list(range(args.start, args.end + 1))


def main() -> int:
    args = parse_args()
    candidates = load_candidates(args)
    if args.target_size <= 0:
        raise ValueError(f"target_size must be positive, got {args.target_size}")

    sample_size = min(args.target_size, len(candidates))
    if sample_size < args.target_size:
        print(f"[WARN] target_size={args.target_size} exceeds available candidates={len(candidates)}; using {sample_size}")

    rng = np.random.default_rng(args.seed)
    picked = rng.choice(np.asarray(candidates, dtype=np.int64), size=sample_size, replace=False)
    picked = sorted(int(v) for v in picked)

    out_path = Path(args.output)
    out_path.parent.mkdir(parents=True, exist_ok=True)
    with out_path.open("w", encoding="utf-8") as handle:
        for mol_id in picked:
            handle.write(f"{mol_id}\n")

    print(f"Wrote {len(picked)} sampled IDs to {out_path}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
