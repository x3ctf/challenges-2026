envelope
===================

This is a short writeup of the challenge. We do not require a detailed walkthrough, but a brief description of the challenge and the solution is required.

Description
-----------
A flask webapp for storing and "encrypting" files. The encryption is hilariously weak and only serves as busywork for the script doing the encryption, which is the real attack vector.

Solution
--------
User uploads a malicious shared library with an override of a hot function (e.g. `malloc`) and a .env file which includes it in an `LD_PRELOAD` environment variable. The encryption mode form field is not checked for accuracy, allowing the attacker to reference their own .env file, preloading the malicious library which gets called almost immediately upon encryption script execution.

Execution: upload burner file (asdf), file called out and libbad_2.so (genius naming) and yep.env, both with their original names. then, post to `$HOST/encrypt` with body `file=YXNkZg%3D%3D&method=files/yep`. download out and profit
