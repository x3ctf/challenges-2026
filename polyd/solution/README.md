Polyd
========================

Description
-----------
Standard 2048-bit RSA with $e = 65537$. 

Then, a random polynomial of degree 9 is picked with 470-bit coefficients and evaluated at $d \pmod{\phi(N)}$. Three coefficients of the polynomial are redacted.

The flag is AES-encrypted with a key derived from `p` and `q`.

Solution
--------
Since $ed = 1 \pmod{\phi(N)}$, multiplying by $e^9$ removes every power of $d$:
$$
e^9 \cdot polyd = \sum c_i \cdot e^{9-i}  \pmod{\phi}
$$

Subtracting the known terms gives $K = k \cdot \phi(N) + (c_7*e^2 + c_8*e + c_9)$, where the unknown part is only ~504 bits and $k$ is ~144 bits. So $k \approx K // N$, and $K // k$ approximates `phi` up to an error of ~$2^{360}$ (trying a small range of values near k might be needed). That gives `p + q = N + 1 - phi` approximately, and solving the quadratic gives an approximation of `p` with few unknown low bits, which is recovered with Coppersmith.
With `p` and `q`, rebuild the AES key and decrypt the flag.
