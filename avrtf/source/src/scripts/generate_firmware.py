password = open('password.txt', 'rb').read()

lut = [98, 175, 176, 242, 222, 151, 254, 245, 111, 13, 234, 215, 36, 77, 140, 38, 229, 149, 25, 187, 144, 83, 6, 115, 79, 93, 92, 30, 252, 23, 228, 213]

def rol8(x, r):
    r &= 7
    return ((x << r) | (x >> ((8 - r) & 7))) & 0xff

def scramble(flag):
    prev = 0x42
    out = [0] * len(flag)
    for i in range(len(flag)):
        k = lut[(prev + i) & 31]
        r = lut[(prev ^ i ^ 0x5A) & 31]
        prev = out[i] = rol8(flag[i] ^ k, r)

    return out

scrambled = scramble(password)

with open('firmware/src/main.cpp', 'r') as f:
    source = f.read()

print(f'scrambled flag: {scrambled}')

with open('/scrambled_password.py', 'w') as f:
    f.write(f'scrambled_password = {repr(scrambled)}')

source = source.replace('<scrambled_password>', ', '.join([str(x) for x in scrambled])).replace('<password_length>', str(len(scrambled)))

with open('firmware/src/main.cpp', 'w') as f:
    f.write(source)