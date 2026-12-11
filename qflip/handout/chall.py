import json, os, secrets, sys
import numpy as np

WARMUP, STREAK, STAGES = 15, 32, 12
FLAG = os.getenv("FLAG", "x3c{fake_flag}")
rng = np.random.default_rng(secrets.randbits(128))

X, Y, Z = np.array([[0, 1], [1, 0]]), np.array([[0, -1j], [1j, 0]]), np.diag([1, -1])
MOVES = [
    ((0, 0, 1), 2 / 3),
    ((1, -1, 0), 1 / 2),
    ((0, 1, 0), 1 / 2),
    ((1, 0, 0), 1),
    ((1, 1, 1), 3 / 4),
]


def rot(axis, t):
    n = np.array(axis) / np.linalg.norm(axis)
    return np.cos(t * np.pi / 2) * np.eye(2) - 1j * np.sin(t * np.pi / 2) * (
        n[0] * X + n[1] * Y + n[2] * Z
    )


def gate(g):  # 2x2 matrix, entries like [re, im]
    U = np.array(g) @ [1, 1j]
    assert U.shape == (2, 2) and np.allclose(
        U.conj().T @ U, np.eye(2), rtol=0, atol=1e-9
    )
    return U


def heads(U1, P, U2):
    return min(1, abs((U2 @ P @ U1)[0, 0]) ** 2)


print("Let's play a coin flip game!", flush=True)
print(
    f"I'll give you {WARMUP} warm-up shots, then if you get {STREAK} wins in a row for all {STAGES} stages, I'll give you my secret flag!",
    flush=True,
)

for _ in range(STAGES):
    R = rot(*MOVES[rng.integers(len(MOVES))])
    left, wins = WARMUP, 0
    while wins < STREAK:
        req = json.loads(input())
        U1, U2 = gate(req["U1"]), gate(req["U2"])
        if req["type"] == "warmup":
            assert wins == 0 and left > 0
            left -= 1
            print("heads" if rng.random() < heads(U1, R, U2) else "tails", flush=True)
        elif req["type"] == "play":
            if rng.random() >= heads(U1, R if rng.integers(2) else np.eye(2), U2):
                exit(print("Tails. Picard wins.", flush=True))
            wins += 1
            print("heads", flush=True)
        else:
            print("What do you want from me?", flush=True)
            sys.exit(1)

print(f"Good job! Here's the flag: {FLAG}", flush=True)
