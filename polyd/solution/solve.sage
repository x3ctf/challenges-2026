import ast

data = [l.split(" = ")[1] for l in open("output.txt", "r").readlines()]

N = int(data[0])
coeffs = ast.literal_eval(data[1])
polyd = int(data[2])
ct = bytes.fromhex(data[3])

DEG = 10
e = 0x10001


K = pow(e, DEG - 1) * polyd - sum(
    [pow(e, DEG - i - 1) * coeffs[i] for i in range(DEG) if coeffs[i] != "REDACTED"]
)

def factorN(t):
	approx_phi = K // t
	s = N + 1 - approx_phi
	disc = s*s - 4*N
	if disc < 0:
		return None
	r = isqrt(disc)
	p_approx = (s + r) // 2

	P.<x> = PolynomialRing(Zmod(N))
	f = x + p_approx
	try:
		roots = f.small_roots(beta=0.49)
	except Exception:
		return None
	for x0 in roots:
		p = Integer(p_approx + x0)
		if p > 1 and N % p == 0:
			return int(p)
	return None

t_approx = (K) // N

p,q = 0,0
for t in range(t_approx - 50, t_approx + 50):
	p = factorN(t)
	if p is not None:
		q = N // p
		break

print(p,q)

from Crypto.Cipher import AES
from Crypto.Util.Padding import unpad
from hashlib import sha256

cipher = AES.new(
    key=sha256(
        (str(sorted([p, q]))).encode(),
    ).digest(),
    mode=AES.MODE_ECB,
)
flag = unpad(cipher.decrypt(ct), 16).decode()
print(flag)
