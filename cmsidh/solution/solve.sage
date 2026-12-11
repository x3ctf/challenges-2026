import recip
from recip import *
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

public_bob = [-1.34332363116480437149439628946993388092337737853660707819238426451783168750802268597029267e6 - 9.60283541282191031936847532392315875520836742155059164873056477591437732301396794592809202e6*I, -8.56870788593886818679464982259946197063649623454661145079115162467804543799055986646239018e6 - 7.90077312377119385519294517268967451180914189799581532271666788869967082277166874868337491e7*I, -2.35426707260353675230517272333424393641568678502544356467491443924097423550387618394539606e14 + 1.82092529497171367679726924574575468747649536501222595287870031118520879245124773987192194e14*I]
public_alice = [1.48205278782021708722729652692395369542509288030213739794062478944744061876025466547795691e7 + 2.55395383502864078212975671586482389817181714241881063840563055443525459343049401197276940e6*I, 1.05116032604249923182817962658918838140096427777404533849189538859342521488340487333985486e8 + 4.38767245713261565770919549881234047518954898665120522117271489949816044842151391467355215e8*I, 8.86256451858931884470956313607699541691486106493428308163240844296937873275090725319064255e14 + 3.72701285543032507244329585063486529283346723307622897689233357939502079638578697771236105e14*I]
iv = bytes.fromhex('7a00f37f8700312b298aa368faf2be79')
ct = bytes.fromhex('56d33109310951200e714d7fa9ebabc288ce3fe0c78eea2500e223f2d185d34d634bbaf178f3a4bb712faad456332afe61be480f20e6dd6355719378d003a4dd')

def omega_to_polarized_ideal(Omega, Phi, prec=300, scale=300):
    """
    Input:  Genus-2 period matrix Omega, CM type Phi
    Output: Fractional ideal I and polarization xi representing Omega
    """
    C = ComplexField(prec)
    K = Phi.domain()
    a = K.gen()

    E = matrix(C, [[sigma(a**k) for k in range(4)] for sigma in Phi])
    F = (-identity_matrix(C, 2)).augment(matrix(C, Omega).transpose())
    H = F.tensor_product(E, subdivide=False)
    R = H.apply_map(lambda z: z.real()).stack(H.apply_map(lambda z: z.imag()))
    M = identity_matrix(ZZ, 16).augment((2**scale * R.transpose()).apply_map(lambda z: ZZ(z.round())))
    bar = K.complex_conjugation()

    for row in M.LLL():
        w = [sum(row[:16][4*i+k]*a**k for k in range(4)) for i in range(4)]
        eqs = [(i,j) for i in range(4) for j in range(i+1,4)]
        T = matrix(QQ, [[(a*bar(w[i])*w[j]).trace(), (a**3*bar(w[i])*w[j]).trace()] for i,j in eqs])
        c = T.solve_right(vector(QQ, [1 if j == i+2 else 0 for i,j in eqs]))
        xi = c[0]*a + c[1]*a**3
        I = K.ideal(*w)
        return I, xi

def igusa_to_sextic(j, prec=300):
    """
    Input:  Absolute Igusa invariants j = (j1, j2, j3)
    Output: Rosenhain polynomial f(x) = x(x-1)(x-l1)(x-l2)(x-l3)
    """
    C = ComplexField(prec)
    I2, I4, I6p, I10 = igusa_absolute_to_homogeneous([C(a) for a in j])
    psi4, psi6 = I4/4, I6p/4
    chi10, chi12 = -I10/2^14, I2*I10/(3*2^17)
    R.<X> = PolynomialRing(C)
    satake = (X^3 - 3*psi4*X - 2*psi6)^2 + 2^14*3^5*(chi10*X - 3*chi12)
    x1, x2, x3, x4, x5, x6 = satake.roots(C, multiplicities=False)
    t = [-(x2+x3+x5)/3, -(x3+x4+x5)/3, -(x2+x3+x4)/3,
         -(x2+x4+x5)/3,  (x1+x3+x4)/3, -(x1+x2+x5)/3,
          (x1+x4+x5)/3,  (x1+x2+x4)/3, -(x1+x2+x3)/3,
         -(x1+x3+x5)/3]
    l1 = 1/2 + (t[0]*t[2] - t[6]*t[8])/(2*t[1]*t[3])
    l2 = 1/2 + (t[2]*t[7] - t[4]*t[8])/(2*t[3]*t[9])
    l3 = 1/2 + (t[0]*t[7] - t[4]*t[6])/(2*t[1]*t[9])
    return X*(X-1)*(X-l1)*(X-l2)*(X-l3)

def igusa_to_period(j, prec=300):
    """
    Input:  Absolute Igusa invariants j = (j1, j2, j3)
    Output: Reduced genus-2 period matrix Omega in Siegel upper half-space H_2
    """
    from sage.schemes.riemann_surfaces.riemann_surface import RiemannSurface
    f = igusa_to_sextic(j, prec)
    K.<ii> = QuadraticField(-1)
    P.<u> = PolynomialRing(K)
    exact = lambda z: K(z.real().exact_rational()) + ii*K(z.imag().exact_rational())
    g = P([exact(a) for a in f])
    R.<x,y> = PolynomialRing(K, 2)
    S = RiemannSurface(y^2 - g(x), prec=prec, differentials=[1, x], certification=False)
    Z = S.riemann_matrix()
    return recip._reduce((Z + Z.transpose())/2)[0]

print(f"Recovering period ZA...")
ZA_ = igusa_to_period(public_alice)
print(f"Recovering period ZB...")
ZB_ = igusa_to_period(public_bob)

print(f"Recovering period ideals...")
Phi = Z0.CM_type()
IA, xiA = omega_to_polarized_ideal(ZA_, Phi)
IB, xiB = omega_to_polarized_ideal(ZB_, Phi)

print(f"Recovering secret...")
IAB = IA * IB / Z0.ideal()
xiAB = xiA * xiB / Z0.xi()
ZAB_ = PeriodMatrix(Phi, IAB, xiAB).reduce(300)
ss = to_igusa(ZAB_)
print(ss)

key = sha256("".join([j.str(digits=40) for j in ss]).encode()).digest()
pt = AES.new(key, AES.MODE_CBC, iv).decrypt(ct)
print(unpad(pt, 16).decode())