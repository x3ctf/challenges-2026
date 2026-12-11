import random
import hashlib
from Crypto.Cipher import AES

load('params.sage')

def sample_L(one,minus):
	S=random.sample(range(n),one+minus)
	Sone=random.sample(S,one)
	Sminus=[a for a in S if a not in Sone]
	
	ans=sum([pow(x,a) for a in Sone])-sum([pow(x,a) for a in Sminus])
	
	return ans

def sample_quat(one,minus):
	return [sample_L(one,minus) for i in range(4)]

def add_quat(A,B):
	return [a+b for (a,b) in zip(A,B)]

def bar_quat(A):
	return [A[0],-A[1],-A[2],-A[3]]

def mul_quat(q1, q2):
	w1, x1, y1, z1 = q1
	w2, x2, y2, z2 = q2

	w = w1 * w2 - x1 * x2 - y1 * y2 - z1 * z2
	x = w1 * x2 + x1 * w2 + y1 * z2 - z1 * y2
	y = w1 * y2 - x1 * z2 + y1 * w2 + z1 * x2
	z = w1 * z2 + x1 * y2 - y1 * x2 + z1 * w2

	return (w, x, y, z)

def inv_quat(A):
	C=bar_quat(A)
	D=mul_quat(A,C)
	for i in range(1,4):
		assert(D[i]==0)
	
	return [a/D[0] for a in C]		

def sha256(x):
	x=str(x).encode()
	m=hashlib.sha256()
	m.update(x)
	return m.digest()[:16]
	

f=sample_quat(df,df-1)
g=sample_quat(dg,dg)

H=mul_quat(g,inv_quat(f))

phi=sample_quat(dphi,dphi)

msg=[[random.randint(0,p-1) for i in range(n)] for i in range(4)]

key=sha256(msg)

msg=[R(a) for a in msg]

flag=b"x3c{fake_flag}"
cipher=AES.new(key, AES.MODE_OFB)
ct=cipher.encrypt(flag)
iv=cipher.iv

e=[p*a for a in H]
e=mul_quat(e,phi)
e=add_quat(e,msg)

print(f"H={[a.list() for a in H]}")
print(f"e={[a.list() for a in e]}")
print(f"iv=bytes.fromhex('{iv.hex()}')")
print(f"ct=bytes.fromhex('{ct.hex()}')")
