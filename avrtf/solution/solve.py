import base64
import os

from scrambled_password import scrambled_password

from urllib.parse import urljoin


target = os.environ.get('TARGET', 'http://localhost')

#  uint8_t prev = 0x42;
#  for (i = 0; i < n; i++) {
#      uint8_t k = lut[(prev + i) & 31];
#      uint8_t r = lut[(prev ^ i ^ 0x5A) & 31] & 7;
#      b = rol8(in[i] ^ k, r);
#      out[i] = b;
#      prev = b;
#  }
# uint8_t rol8(uint8_t x, uint8_t r) {
#   r &= 7;
#   return (uint8_t)((x << r) | (x >> ((8 - r) & 7)));
# }


lut = [98, 175, 176, 242, 222, 151, 254, 245, 111, 13, 234, 215, 36, 77, 140, 38, 229, 149, 25, 187, 144, 83, 6, 115, 79, 93, 92, 30, 252, 23, 228, 213]


def ror8(x, r):
    r &= 7
    return ((x >> r) | (x << ((8 - r) & 7))) & 0xff

def unscramble(scramble):
    prev = 0x42
    out = [0] * len(scramble)
    for i in range(len(scramble)):
        k = lut[(prev + i) & 31]
        r = lut[(prev ^ i ^ 0x5A) & 31]
        prev = scramble[i]
        out[i] = ror8(scramble[i], r) ^ k

    return out

password = bytes(unscramble(scrambled_password)).decode()
print('Password: ', password)

import requests

r = requests.get(urljoin(target, '/flag'), headers={'Authorization': f'Basic {base64.b64encode(f'avrtf:{password}'.encode()).decode()}'})
r.raise_for_status()

print(f'Flag: {r.text.strip()}', flush=True)