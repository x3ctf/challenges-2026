# lost

This challenge is based on a Chinese Misc CTF classic - if you know the CRC of four bytes or less of data you know what the data is!
Doesn't matter how big your key is :)

To solve simply brute force all three and four-byte printable ascii data combinations and the CRCs they produce, this can be done in one pass so O(2^32 + 2^24) work.
And then for each flag part simply map the CRC back to the plain data.

On my machine this took ~40ms.

This idea is implemented by solve.py and the brute rust crate.
