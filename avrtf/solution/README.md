avrtf
===================

Description
-----------
The challenge is a webpage which contains a circuitjs simulation which basically implements a lookup table which is accessed over spi, has a oled display which is accessed over i2c and a avr8js emulator running a very minimal terminal + flag verification logic.
The lut itself is implemented as a combination of a big analog switch (can select 1 of 32 analog voltage sources), a sar adc (converts the voltage to bits), and a spi peripheral enabling comunication with the emulator.

Solution
--------
- Look at source and find both circuitjs circuit and avr8js code
- Decompile the avr firmware
- Figure out that the circuit is implementing a LUT with 32 values and what it's bytes are.
- Reversing the firmware and find the code which uses the lut.
- Reverse the scrambling to recover the flag
- Profit!!!!