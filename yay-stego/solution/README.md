# yay-stego

challenge.png has the flag stored in the CRC32 checksums at the end of the IDAT chunks

it can be recovered by XORing with the correct checksum (calculatable from the type + data in the chunk)

solve.py implements this :)

This was one part out of three in I think norelect's blue.png? but I also had the idea before doing that challenge so wanted to do it in a challenge of my own (while being less mean :))
