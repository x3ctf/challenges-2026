#!/usr/bin/env python3

import random
import subprocess


def get_seed() -> str:
    seednum = random.randint(1, 16)
    return f"seed{seednum}"


def rand_uint64() -> str:
    num = random.randint(0, (1 << 64) - 1)

    return str(num)


def get_seeds(n: int) -> list[str]:
    nums = list(range(1, 17))
    random.shuffle(nums)
    return [f"seed{num}" for num in nums[:n]]


def xor_seeds() -> str:
    seed1, seed2 = get_seeds(2)
    return f"{seed1} ^= {seed2}"


def xor_seed_val() -> str:
    return f"{get_seed()} ^= {rand_uint64()}"


def run_rng() -> str:
    rng_type = random.choice(["ChaCha8", "PCG"])
    lines: list[str] = ["{", f"var rng rand.{rng_type}"]
    if rng_type == "ChaCha8":
        random_bytes = ", ".join(str(b) for b in random.randbytes(32))
        lines.append(f"rng.Seed([32]byte{{ {random_bytes} }})")
    elif rng_type == "PCG":
        num1 = rand_uint64()
        num2 = rand_uint64()
        lines.append(f"rng.Seed({num1}, {num2})")
    else:
        raise Exception(rng_type)

    for i in range(random.randint(20, 40)):
        lines.append(f"{get_seed()} ^= rng.Uint64()")

    lines.append("}")
    return "\n".join(lines)


def generate_init() -> str:
    lines = ["func init() {"]
    for i in range(random.randint(20, 40)):
        f = random.choice([xor_seeds, xor_seed_val, run_rng])
        lines.append(f())

    lines.extend(["}", ""])

    return "\n".join(lines)


def gen_rand() -> str:
    s = """package main

import "math/rand/v2"

var (
"""
    s += "\n".join(f"seed{i} uint64" for i in range(1, 17))
    s += ")\n"
    for i in range(20):
        s += generate_init()

    # print(s)
    proc = subprocess.Popen(["gofmt"], stdin=subprocess.PIPE, stdout=subprocess.PIPE)
    stdout, _stderr = proc.communicate(s.encode())
    proc.wait()
    return stdout.decode()


def main() -> None:
    print(gen_rand(), end="")


if __name__ == "__main__":
    main()
