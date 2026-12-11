all: chal readflag

chal: chal.o
	ld -o $@ $<
	strip $@

chal.o: chal.asm
	nasm -f elf64 $<

readflag: readflag.c
	gcc -static -o $@ $<
