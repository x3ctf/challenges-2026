package main

import (
	_ "embed"
	"math/rand/v2"
	"os"
)

//go:embed flag.bin
var xbuf []byte

func main() {
	var rng rand.PCG
	var buf [1]byte
	rng.Seed(seed1^seed3^seed5^seed7^seed9^seed11^seed13^seed15, seed2^seed4^seed6^seed8^seed10^seed12^seed14^seed16)
	for _, v := range xbuf {
		num := (rng.Uint64() & 0xff_00_00)
		num >>= 16
		buf[0] = byte(num) ^ v
		_, _ = os.Stdout.Write(buf[:])
	}
}
