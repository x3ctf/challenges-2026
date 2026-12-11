Heapsorry
===================


Description
-----------

Maybe heap is not boring afterall..
NOTE: This challenge is inspired from one of the CTFs of 202*. Find that ctf, and you get the flag...


Solution
--------
There is UAF vuln in the edit option. Intended solution is to exploit that UAF to partially write the bk of small_bin while doing tcache_stashing unlink attack to get the arbitrary chunk allocation on the stdout and after that all the leak and FSOP to get shell.
