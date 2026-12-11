bmp
===================

Description
-----------
Yes. Another image file format stego. Last one? I don't think so.

Solution
--------

Run `file` to see what kind of file it is:

```txt
../handout/chall.bmp: PC bitmap, Windows 3.x format, 255 x 255 x 24, image size 195840, cbSize 195931, bits offset 91
```

Look at the file format (or run strings) and see some text in a gap between the header and the image pixel data:

```sh
strings ../handout/chall.bmp -n 10
```

```txt
there is nothing to see here, move on
S>0C`Gdj%;
GE{$!v=m*&
)[91K~#cE]f
B-+q\]wb$fY
]];{,8Dh+n
Y?.u'KmLaL
```

Because the width of 255 pixels doesn't neatly align at a 4 byte boundary, there is some padding (3 bytes per line). Combining all 3 padding bytes from all rows will reconstruct an ELF file that when executed will xor some hardcoded string in the binary with a key passed in as an argument. 

However, reversing of this binary is not trivial, as the ELF header is minimal, no libraries are used, only direct syscalls are made.

```c

/* WARNING: Control flow encountered bad instruction data */

void processEntry entry(undefined8 param_1,long param_2,undefined8 param_3,long param_4)

{
  bool bVar1;
  ulong uVar2;
  ulong uVar3;
  byte *pbVar4;
  long lVar5;
  long lVar6;
  
  if (1 < param_2) goto LAB_0040008e;
  do {
    syscall();
LAB_0040008e:
    uVar3 = 0;
    do {
      uVar2 = uVar3;
      uVar3 = (ulong)((int)uVar2 + 1);
    } while (*(char *)(param_4 + uVar2) != '\0');
  } while ((int)uVar2 == 0);
  pbVar4 = (byte *)0x4000fb;
  uVar3 = 0;
  lVar5 = 37;
  do {
    *pbVar4 = *pbVar4 ^ *(byte *)(param_4 + uVar3);
    pbVar4 = pbVar4 + 1;
    uVar3 = (ulong)((int)uVar3 + 1);
    if (uVar3 == uVar2) {
      uVar3 = 0;
    }
    lVar6 = lVar5 + -1;
    bVar1 = 0 < lVar5;
    lVar5 = lVar6;
  } while (lVar6 != 0 && bVar1);
  syscall();
  syscall();
                    /* WARNING: Bad instruction - Truncating control flow here */
  halt_baddata();
}
```

Looking at the assembly is easier.

Running the program with the key `there is nothing to see here, move on` will print the flag:

```txt
x3c{9778392782fd0a9534f4f19ab8c6e4b7}
```
