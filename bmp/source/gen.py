from pathlib import Path
import struct, random

random.seed(1337)

chall_bmp_path = Path(__file__).resolve().parent.parent / "handout" / "chall.bmp"
a_out_path = Path(__file__).resolve().parent / "a.out"

print(chall_bmp_path)

with open(a_out_path, "rb") as f:
    elf_bytes = f.read()
    print(f"ELF is {len(elf_bytes)} bytes long")

with open(chall_bmp_path, "wb") as f:
    width = 255
    height = 255

    # pixel_data += b"\xca\xfe\x00" * width * height
    pixel_data = b""
    for h in range(height):
        for w in range(width):
            pixel_data += bytes([random.randint(0,255), random.randint(0,255), random.randint(0,255)])
        padding = elf_bytes[0:3]
        elf_bytes = elf_bytes[3:]

        padding += b"\x00" * (3-len(padding))
        pixel_data += padding

    dib_header = struct.pack("<I", 40) # Size of the header
    dib_header += struct.pack("<I", width) # Width
    dib_header += struct.pack("<I", height) # Height
    dib_header += struct.pack("<H", 1) # Number of color planes
    dib_header += struct.pack("<H", 24) # Number of bits per pixel
    dib_header += struct.pack("<I", 0) # Compression
    dib_header += struct.pack("<I", len(pixel_data)) # Size of the image
    dib_header += struct.pack("<i", 0) # biXPelsPerMeter
    dib_header += struct.pack("<i", 0) # biYPelsPerMeter
    dib_header += struct.pack("<i", 0) # biClrUsed
    dib_header += struct.pack("<i", 0) # biClrImportant

    bmp_header = b"BM" # Signature
    bmp_header += struct.pack("<I", 0) # File size in bytes
    bmp_header += struct.pack("<H", 0) # Reserved
    bmp_header += struct.pack("<H", 0) # Reserved
    bmp_header += struct.pack("<I", 0) # Start of pixel data

    flag_data_1 = b"there is nothing to see here, move on"

    bmp = bytearray(bmp_header + dib_header + flag_data_1 + pixel_data)

    bmp[2:6] = struct.pack("<I", len(bmp)) # File size in bytes
    bmp[10:14] = struct.pack("<I", len(bmp_header + dib_header + flag_data_1)) # Start of pixel data
    
    f.write(bmp)
