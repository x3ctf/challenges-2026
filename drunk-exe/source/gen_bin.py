#!/usr/bin/env python3

import os
import subprocess
from gen_rand import gen_rand
from pathlib import Path

FLAG = os.getenv("FLAG") or "x3c{placeholder_flag}"
GOROOT = "/usr/local/go"


def xor(a: bytes, b: bytes) -> bytes:
    return bytes(x ^ y for x, y in zip(a, b))


def go_run() -> bytes:
    env = {} | os.environ | {"GOROOT": GOROOT}
    proc = subprocess.Popen(
        ["go", "run", "."], env=env, stdout=subprocess.PIPE, stderr=subprocess.PIPE
    )
    stdout, stderr = proc.communicate()
    retcode = proc.wait()
    if retcode:
        raise Exception(f"{retcode=}: {stderr!r}")

    return stdout


def set_flag_bin() -> None:
    flag_bin = Path("flag.bin")
    flag_bin.write_bytes(bytes(len(FLAG.encode())))

    stdout = go_run()
    flag_bin_v = xor(FLAG.encode(), stdout)
    flag_bin.write_bytes(flag_bin_v)

    stdout = go_run()
    assert FLAG.encode() == stdout


def build_handout() -> None:
    env = {} | os.environ
    env |= {
        "CGO_ENABLED": "1",
        "GOOS": "windows",
        "GOARCH": "amd64",
        "CC": "zig cc -target x86_64-windows",
        "CXX": "zig c++ -target x86_64-windows",
        "AR": "zig ar",
        "GOROOT": GOROOT,
    }
    proc = subprocess.Popen(
        [
            "go",
            "build",
            "-trimpath",
            "-ldflags",
            "-s -w",
            "-tags",
            "netgo,usergo",
            ".",
        ],
        env=env,
    )
    assert not proc.wait()


def main() -> None:
    # generate rand.go
    Path("rand.go").write_text(gen_rand())

    # set appropriate final mask value
    set_flag_bin()

    # build final binary
    build_handout()


if __name__ == "__main__":
    main()
