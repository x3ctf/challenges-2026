#!/usr/bin/env python

import binascii
import itertools
import struct
from dataclasses import dataclass, field
from io import BufferedWriter, BytesIO


@dataclass
class Chunk:
    length: int
    type: str
    data: bytes
    crc: int = field(default=0)

    def pack(self) -> bytes:
        return (
            struct.pack(">I", self.length)
            + self.type.encode("UTF-8")
            + self.data
            + struct.pack("!I", self.crc)
        )

    def calc_crc(self) -> int:
        return binascii.crc32(self.type.encode() + self.data)


@dataclass
class PngMetadata:
    width: int
    height: int
    bit_depth: int
    color_type: int
    compression_method: int
    filter_method: int
    interlace_method: int

    def __init__(self, data: bytes):
        (
            self.width,
            self.height,
            self.bit_depth,
            self.color_type,
            self.compression_method,
            self.filter_method,
            self.interlace_method,
        ) = struct.unpack(">IIBBBBB", data)

    def pack(self) -> bytes:
        return struct.pack(
            ">IIBBBBB",
            self.width,
            self.height,
            self.bit_depth,
            self.color_type,
            self.compression_method,
            self.filter_method,
            self.interlace_method,
        )


def read_header(pngfile: BytesIO) -> bytes:
    header = pngfile.read(8)
    return header


def write_header(pngfile: BufferedWriter, header: bytes):
    pngfile.write(header)


def read_chunk(pngfile: BytesIO) -> Chunk | None:
    try:
        (length,) = struct.unpack(">I", pngfile.read(4))
        chunk_type = pngfile.read(4).decode()
        chunk_data = pngfile.read(length)
        (crc,) = struct.unpack("!I", pngfile.read(4))
    except struct.error:
        return None

    chunk = Chunk(length, chunk_type, chunk_data, crc)

    return chunk


def write_chunk(pngfile: BufferedWriter, chunk: Chunk):
    pngfile.write(chunk.pack())


def parse_file_chunks(input_file):
    chunks = []
    while (chunk := read_chunk(input_file)) is not None:
        chunks.append(chunk)

    return chunks


def parse_png(input_file) -> tuple[bytes, list[Chunk]]:
    header = read_header(input_file)
    chunks = parse_file_chunks(input_file)
    return header, chunks


def save_png(output_file: BufferedWriter, header: bytes, chunks: list[Chunk]):
    write_header(output_file, header)
    for chunk in chunks:
        write_chunk(output_file, chunk)


def main():
    with open("png_spec.png", "rb") as f:
        header, chunks = parse_png(f)

    flag = b"x3c{norelect_did_it_first_but_i_also_had_the_idea_so_mum_said_its_my_turn_to_do_funny_png_stego}"

    flag_blocks = itertools.batched(flag, 4)
    for chunk in chunks:
        if chunk.type == "IDAT":
            try:
                flag_block = next(flag_blocks)
            except StopIteration:
                break

            chunk.crc ^= int.from_bytes(bytes(flag_block), "big")

    with open("challenge.png", "wb") as f:
        save_png(f, header, chunks)


if __name__ == "__main__":
    main()
