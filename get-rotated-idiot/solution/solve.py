#!/usr/bin/env python

import csv
import math
import struct

import matplotlib.pyplot as plt
import numpy as np
from Crypto.Cipher import AES
from matplotlib import animation
from scipy.spatial.transform import Rotation

with open("hehe2.csv") as f:
    rows = list(csv.DictReader(f))

cipher = AES.new(
    mode=AES.MODE_ECB, key=bytes.fromhex("57b1f9abcd5ae8a79cb98ce7578c5108")
)

a, b, c, d = [], [], [], []
w = []
x = []
y = []
z = []
for row in rows:
    msg = cipher.decrypt(bytes.fromhex(row["Value"]))
    if msg[0] != 0xCC:
        continue

    # ww, xx, yy, zz = struct.unpack(">hhhh", msg[6:14])
    xx, yy, zz, ww = struct.unpack(">hhhh", msg[6:14])
    a.append(xx)
    b.append(yy)
    c.append(zz)
    d.append(ww)
    mag = math.sqrt(ww**2 + xx**2 + yy**2 + zz**2)
    w.append(ww / mag)
    x.append(xx / mag)
    y.append(yy / mag)
    z.append(zz / mag)

plt.plot(a, label="int16_be(x[6:8])")
plt.plot(b, label="int16_be(x[8:10])")
plt.plot(c, label="int16_be(x[10:12])")
plt.plot(d, label="int16_be(x[12:14])")
plt.legend()
plt.show()

cube_faces = np.array(
    [
        # orange
        [-1.1, -1, -1],
        [-1.1, -1, 1],
        [-1.1, 1, -1],
        [-1.1, 1, 1],
        # Red
        [1.1, -1, -1],
        [1.1, -1, 1],
        [1.1, 1, -1],
        [1.1, 1, 1],
        # Yellow
        [-1, -1.1, -1],
        [-1, -1.1, 1],
        [1, -1.1, -1],
        [1, -1.1, 1],
        # White
        [-1, 1.1, -1],
        [-1, 1.1, 1],
        [1, 1.1, -1],
        [1, 1.1, 1],
        # Blue
        [-1, -1, -1.1],
        [-1, 1, -1.1],
        [1, -1, -1.1],
        [1, 1, -1.1],
        # Green
        [-1, -1, 1.1],
        [-1, 1, 1.1],
        [1, -1, 1.1],
        [1, 1, 1.1],
    ]
)

fig = plt.figure()
fig.set_facecolor((0.1, 0.1, 0.1))
ax = fig.add_subplot(projection="3d")
ax.set_xlim(-2, 2)
ax.set_ylim(-2, 2)
ax.set_zlim(-2, 2)
ax.set_facecolor((0.1, 0.1, 0.1))
scatter = None


green = (0.0, 1.0, 0.0)
blue = (0.0, 0.0, 1.0)
white = (1.0, 1.0, 1.0)
yellow = (1.0, 1.0, 0.0)
red = (1.0, 0.0, 0.0)
orange = (1.0, 0.6, 0.0)


def animate(i):
    global scatter
    # If a line collection is already there, remove it before drawing.
    if scatter:
        scatter.remove()

    rot = Rotation(quat=[x[i], y[i], z[i], w[i]])
    curr_cube = rot.apply(cube_faces)
    X = curr_cube[:, 0]
    Y = curr_cube[:, 1]
    Z = curr_cube[:, 2]

    scatter = ax.scatter3D(
        X,
        Y,
        Z,
        c=[orange] * 4
        + [red] * 4
        + [yellow] * 4
        + [white] * 4
        + [blue] * 4
        + [green] * 4,
    )


FPS = 20
ani = animation.FuncAnimation(fig, animate, interval=1000 / FPS, frames=len(w))
# plt.show()
# ani.save("cube_rotation.mp4")

# flag{x y' z' y2 y' y' x' z z' z' y2 y2 z' x' x2 x y z2 x2 x2}
