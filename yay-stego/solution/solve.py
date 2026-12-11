#!/usr/bin/env python

import pathlib
import binascii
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
    chall_png = pathlib.Path(__file__).parents[1] / "handout/challenge.png"

    with chall_png.open("rb") as f:
        _, chunks = parse_png(f)

    flag = b""

    for chunk in chunks:
        if chunk.type == "IDAT":
            flag += (chunk.calc_crc() ^ chunk.crc).to_bytes(4, "big")

    print(flag.rstrip(b"\x00").decode())


if __name__ == "__main__":
    main()
