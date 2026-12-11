Lucky primes
===================

Description
-----------
The flag is RSA-encrypted with $e = 6$ with a modulus $N = p*q*r$. 
The "lucky" $N$ chosen, passes the fermat test for two random bases. Also $e$ shares factors with $\phi(N)$

Solution
--------
Passing the fermat test means $N$ is almost certainly a Carmichael number (since it can't be prime). For those, every base $a$ coprime to $N$ satisfies $a^{N-1} = 1 \pmod N$. That means the Miller–Rabin witness procedure finds a (nontrivial) square root $x$ of $1 \pmod N$ with high probability, and $gcd(x - 1, N)$ splits $N$ into $p, q, r$.

Because $e$ divides $\phi(N)$, it's not possible to take a $e$-th root directly. Instead, you can compute all $e$-th roots of $c$ modulo each prime, combine every combination with CRT, and pick the one that contains `x3c{`.