#! /bin/sh
gcc -fPIC ./bad_2.s -c -o bad_2.o
gcc -shared -o libbad_2.so bad_2.o
