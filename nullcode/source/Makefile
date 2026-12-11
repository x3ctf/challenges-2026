all: chal

chal: chal.o
	ld -o $@ $<
	strip $@

chal.o: chal.asm
	nasm -f elf64 $<
