import xml.etree.ElementTree as ET
import json

tree = ET.parse('circuit.txt')

lut = [98, 175, 176, 242, 222, 151, 254, 245, 111, 13, 234, 215, 36, 77, 140, 38, 229, 149, 25, 187, 144, 83, 6, 115, 79, 93, 92, 30, 252, 23, 228, 213]

numbers = [str((x + 1) / 256 * 5) for x in lut]

circuit_lut = {0:  0,           # apparently the author (me) failed to actually order the inputs xD
16: 1,
8:  2,
24: 3,
4:  4,
20: 5,
12: 6,
28: 7,
2:  8,
18: 9,
10: 10,
26: 11,
6:  12,
22: 13,
14: 14,
30: 15,
1:  16,
17: 17,
9:  18,
25: 19,
5:  20,
21: 21,
13: 22,
29: 23,
3:  24,
19: 25,
11: 26,
27: 27,
7:  28,
23: 29,
15: 30,
31: 31}

for elem in tree.getroot().findall('R'):
    index = int(float(elem.attrib['maxv']) * 10) - 1
    if 'bias' in elem.attrib or index > 32:     # either ADC reference or adc clock
        continue

    elem.attrib['maxv'] = str(numbers[circuit_lut[index]])

tree.write('/circuitjs1/ts/circuit.txt')