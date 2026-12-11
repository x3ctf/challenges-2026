import os
from recip import * # https://github.com/mstreng/recip
from hashlib import sha256
from Crypto.Cipher import AES
from Crypto.Util.Padding import pad, unpad

def to_igusa(Omega, prec=300):
	h4, h6, h10, h12 = [f(Omega, prec=prec) for f in igusa_modular_forms()]
	assert h10 != 0, "Degenerate genus-2 invariant"
	return tuple(igusa_modular_forms_to_absolute([h4, h6, h10, h12]))

R.<x> = PolynomialRing(QQ)
f = x^4 + 262146*x^2 + 8590065758
K = CM_Field(f)

xi = 1 / f.derivative()(K.gen())
Z0 = PeriodMatrix(CM_Type(xi), K.ideal(1), xi).reduce(100)
KR = Z0.reflex_field()

def random_ideal():
    while True:
        primes = KR.primes_above(random_prime(2^48), degree=1)
        if primes:
            return choice(primes)

A = random_ideal()
B = random_ideal()
ZA = Z0.galois_action(A)
ZB = Z0.galois_action(B)
ZAB = Z0.galois_action(A*B)

assert ZA != ZB != ZAB != Z0
assert ZAB == ZB.galois_action(A) == ZA.galois_action(B)

public_alice  = to_igusa(ZA)
public_bob    = to_igusa(ZB)
shared_secret = to_igusa(ZAB)

print(f"public_bob = {list(public_bob)}")
print(f"public_alice = {list(public_alice)}")

flag = b"x3c{????????????????????????????????????????????????}"
key = sha256("".join([j.str(digits=40) for j in shared_secret]).encode()).digest()
iv = os.urandom(16)
ct = AES.new(key, AES.MODE_CBC, iv).encrypt(pad(flag, 16))
print(f"iv = bytes.fromhex('{iv.hex()}')")
print(f"ct = bytes.fromhex('{ct.hex()}')")

