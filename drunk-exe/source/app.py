#!/usr/bin/env python3

from os import getenv, unlink, environ
from pathlib import Path
from shutil import rmtree
from flask import Flask, send_file
import gen_bin

app = Flask(__name__)
WEBPORT = int(getenv("WEBPORT") or "8000")


def setup() -> None:
    gen_bin.main()

    # cleanup
    environ["FLAG"] = ""
    rmtree("/usr/local/go")
    for f in [
        "flag.bin",
        "gen_bin.py",
        "gen_rand.py",
        "go.mod",
        "main.go",
        "rand.go",
    ]:
        unlink(f)


@app.get("/")
def handout():
    return send_file("drunk.exe", "application/octet-stream", True, "drunk.exe")


if not Path("drunk.exe").exists():
    setup()

app.run("0.0.0.0", port=WEBPORT)
