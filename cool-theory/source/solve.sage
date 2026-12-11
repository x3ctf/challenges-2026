from pwn import *

r'''
Let $s_n$ be the nth output, then $s_n = \sum_{i=1}^100 x_i^n \pmod{p}$. We have to figure out all of the x_i's without knowing $p$

Also notice that $s_0$ must be \texttt{complexity} by construction

There are two main we could conceptually attack this problem:
Nr. 1: LRR
Notice that x_i^n = x_i^{n-1} * x_i, so it is a linear recurrence relation (lrr). The sum of a lrr is also a lrr, so s_n is defined by some lrr.

It's not too hard to prove that for a Hankel matrix of size greater than the degree of a lrr has determinant 0.

Also notice that this property must hold mod p. So if the sequence is large enough for there to not be a lrr over $\mathbb{Z}$, but exists one mod p, i$det(Hankel)$ is zero mod p, but not zero (i.e. a multiple of p). Taking the gcd of two of those gives p (possibly with some small cofactors)

From that we can then solve the equation mod p by either solving a Vandermonde matrix, using Berlekamp-Massey, or using Newton power sums

This requires the length of $s$ to be roughly twice the amount of x_i's. This sounded a bit easy, so I decidecd to limit the length of $s$ to be the amount of x_i's + some constant factor

Nr. 2: Newton power sums all the way
We can actually do all of the steps in one :tm: by cleverly using Newton's power sums.

Let the polynomial Q(x) = a_n x^n + a_{n-1} x^{n-1} + ... + a_0 have roots x_1, x_2, ... x_n.

Then, 
$a_n s_1 + a_{n-1} = 0$
$a_n s_2 + a_{n-1} s_1 2 a_{n-2} = 0$
...
$a_n s_k + a_{n-1} s_{k - 1} + ... + a_{n - k - 1} s_1 + k a_{n-k} = 0$

Rewriting the above expression, we get
$a_k = -(\sum_{i=1}^k a_{k - i} s_i)/k$

Notice that we can calculate each $a_i$ over $\mathbb{Q}$ without knowing p, and once we've gotten all of the coefficients of Q, every later power sum satisfies $\sum_{i=0}^{complexity} s_{k-i} a_i \equiv 0 \pmod{p}$

Therefore, for every extra sample, the numerator of the power sum must be a multiple of p

Then we can cast the polynomial Q(x) to GF(p)[x] and factor it, getting the roots x_1, x_2, ... x_n
'''

if args.REMOTE:
	conn = remote('127.0.0.1', 1337)
else:
	conn = process(['python3', 'chall.py'])

complexity = int(conn.recvline())
samples = int(conn.recvline())
s = [complexity] + [int(conn.recvline()) for _ in range(samples)]
numCoefficients = complexity + 1

a = [0] * numCoefficients
a[0] = 1

for idx in range(numCoefficients - 1):
	sm = 0
	for jdx in range(idx + 1):
		sm += a[jdx] * s[idx + 1 - jdx]
	
	a[idx + 1] = -sm / (idx + 1)

p = 0
for n in range(complexity + 1, samples + 1):
	D = s[n]
	for idx in range(1, complexity + 1):
		D += a[idx] * s[n - idx]
	
	p = gcd(p, D.numerator())

# yeet small cofactors
p = factor(p)[-1][0]

print(f'{p = }')
print(f'{is_pseudoprime(p) = }')
assert is_pseudoprime(p)

K = GF(p)
P.<x> = PolynomialRing(K)
f = P(a[::-1])

seeds = f.roots(multiplicities = False) # NOTE: does not account for non-distinct seeds
seeds.sort()

for seed in seeds:
	conn.sendline(str(seed).encode())

conn.interactive()
