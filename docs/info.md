## How it works

This is an 8-bit, single-cycle CPU with four 8-bit registers, four instruction
slots, and 16 bytes of data memory. The SPI wrapper loads a program, executes
four instructions, and returns data-memory byte zero during the next load.

| Opcode | Operation |
| --- | --- |
| 000 | ADD |
| 001 | SUB |
| 010 | AND |
| 011 | OR |
| 100 | XOR |
| 101 | ADDI |
| 110 | LD |
| 111 | ST |

Bits 7:5 select the operation. Bits 4:3 identify the first register and bits
2:1 select the second register for register operations and ST. Register ALU
instructions write back to the first register. ADDI and LD use bits 2:0 as an
unsigned immediate. LD writes the addressed byte to the first register. ST uses
the first register as the address and the second as the data. Both use the
low four bits of the computed address, so addresses wrap modulo 16.

```mermaid
flowchart LR
    Master -->|MOSI, SCLK, CS_N| SPI
    SPI -->|Received bytes| FSM[Load / execute FSM]
    FSM -->|Instruction writes| IMEM[Instruction memory]
    FSM -->|Execution state| PC
    FSM -->|Execution state| Decode[Control decode]
    PC --> IMEM
    IMEM --> Decode
    IMEM --> RF[Register file]
    IMEM -->|Immediate| ALU
    Decode --> ALU
    RF --> ALU
    RF -->|Store address and data| DMEM[Data memory]
    ALU -->|Load address| DMEM
    ALU --> WB[Writeback mux]
    DMEM --> WB
    WB --> RF
    DMEM -->|Byte zero| SPI
    SPI -->|MISO| Master
```

## How to test

Connect SPI mode 0, MSB first. Use the dedicated MISO output with a single
slave connection. The test uses a 50 MHz core clock and 3.125 MHz SCLK.

After reset, assert CS_N and send `A3 AC 02 F0`, then deassert CS_N. These
instructions add 3 and 4 and store 7 at data-memory address zero. Allow the CPU
to finish with CS_N high. Start a new four-byte transaction and expect `07`
on MISO during its first byte. The first transaction after reset returns zero.
Registers and data memory persist between programs.
