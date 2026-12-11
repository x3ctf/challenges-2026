import re
import itertools
import random
from Crypto.Util.number import long_to_bytes, isPrime

txt = open("output.txt").read()
N = Integer(re.search(r"N = (\d+)", txt).group(1))
c = Integer(re.search(r"c = (\d+)", txt).group(1))
e = 6


def carmichael_split(N):
    s = N - 1
    while s % 2 == 0:
        s //= 2

    factors = [N]
    while not all(isPrime(f) for f in factors):
        x = pow(random.randint(2, N - 2), s, N)
        while x != 1 and x != N - 1:
            y = x ^ 2 % N
            if y == 1:
                new_factors = []
                for f in factors:
                    d = gcd(f, x - 1)
                    if 1 < d < f:
                        new_factors += [d, f // d]
                    else:
                        new_factors.append(f)
                factors = new_factors
            x = y
    return factors


factors = list(carmichael_split(N))
assert prod(factors) == N and all(isPrime(p) for p in factors)

roots = [[Integer(x) for x in GF(p)(c).nth_root(e, all=True)] for p in factors]

for combo in itertools.product(*roots):
    m = long_to_bytes(int(crt(list(combo), factors)))
    if b"x3c{" in m:
        print("x3c{" + m.split(b"x3c{")[1].decode())
