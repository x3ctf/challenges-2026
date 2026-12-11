n=next_prime(2**9)
q=next_prime(2**64)
p=17
df=20
dg=15
dphi=200

R=PolynomialRing(GF(q),'x')
R=R.quo(R.gen()**n-1)
x=R.gen()
