# Cryptographic accelerator

Implementation of the hardware cryptographic accelerator proposed by [Tarik Graba](https://perso.telecom-paristech.fr/graba/se209/proj/proj-avalon-accel.html).

## Objectives

This project contains a module implementing two interfaces:
- A *target interface* for software configuration
- An *initiator interface* for DMA (Direct Memory Access)

```verilog
module avalon_accel(
	input  clk,
	input  reset_n,
	// target interface
	input         avs_write,
	input  [31:0] avs_writedata,
	output [31:0] avs_readdata,
	input  [4:0]  avs_address,
	// initiator interface
	output        avm_write,
	output        avm_read,
	input         avm_waitrequest,
	output [31:0] avm_writedata,
	input  [31:0] avm_readdata,
	output logic [31:0] avm_address,
	// interrupt
	output logic irq
);
```

From the programmer point of view you have to:
- Configure the accelerator with memory-mapped IO
    - Write the key
    - Write the source base address
    - Write the destination base address
    - Write the data size in bytes
- Run the accelerator by writing to the control register
- Wait for the encryption to complete
    - By polling the status register
    - By waiting for an interruption

```c
typedef struct
{
	uint32_t k[4];
	uint32_t src;
	uint32_t dest;
	uint32_t num;
	uint32_t ctrl;
} DMA_t;

#define CRYPT_DSA (*(volatile DMA_t *)0x00009000)

```

![DMA accelerator](dma.svg)

