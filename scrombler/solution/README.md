# Scrombler

scrombler is a Rust binary which implements a seeded arnold-cat-map shuffle.

The shuffle is seeded on the seconds portion of Rust's Instant type.
This represents time since the user's computer booted, I happened to boot up my PC to work on
this challenge and so the seed is actually very small.

In addition to the seed being small a hint to filter down the search space is given - `rng.random_range(1..1000) = 267`.
This can be used to filter seeds.

From there a candidate solution image can be generated from the rng seeded with that number of seconds and it happens
that the third eligible seed is correct.

A solution script can be found in ./solve

The flag image is:
![A picture of my cat in my panier bag with the flag in grey text over her face.](./image_665.png)

## Other solutions

This function is actually periodic so I suspect you could solve it by playing with the parameters by hand if you wrote
something interactive :)
