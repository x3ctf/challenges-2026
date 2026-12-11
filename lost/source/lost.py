#!/usr/bin/env python

import itertools
import secrets

import zipfile_aes


def main():
    flag = b"x3c{if_you_can_solve_this_then_you_too_might_be_ready_for_chinese_misc_challenges_good_luck_soldier o7}"

    key = secrets.token_bytes(100)

    with zipfile_aes.AESZipFile("lost.zip", "w", encryption=zipfile_aes.WZ_AES) as zf:
        zf.setencryption(
            zipfile_aes.WZ_AES,
            conditionally_include_crc=True,
            min_bytes_to_include_crc=0,
        )
        zf.setpassword(key)

        for i, chunk in enumerate(itertools.batched(flag, 4)):
            zf.writestr(f"part_{i}", bytes(chunk))


if __name__ == "__main__":
    main()
