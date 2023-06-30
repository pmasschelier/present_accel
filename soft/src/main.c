#include <stdint.h>
#include "simple_printf.h"
#include "nios2_irq.h"
#include "interval_timer.h"

typedef struct
{
	uint32_t k[4];
	uint32_t src;
	uint32_t dest;
	uint32_t num;
	uint32_t ctrl;
} DMA_t;

#define CRYPT_DSA (*(volatile DMA_t *)0x00009000)

#define NB_BLOCKS 32 // NOMBRE DE BLOCKS DE 64 BITS À CHIFFRER

uint32_t result_buffer[2 * NB_BLOCKS];

uint32_t data[] = {
	0xbade0000, 0xbade0001, 0xbade0002, 0xbade0003, 0xbade0004, 0xbade0005, 0xbade0006, 0xbade0007,
	0xbade0008, 0xbade0009, 0xbade000a, 0xbade000b, 0xbade000c, 0xbade000d, 0xbade000e, 0xbade000f,
	0xbade0010, 0xbade0011, 0xbade0012, 0xbade0013, 0xbade0014, 0xbade0015, 0xbade0016, 0xbade0017,
	0xbade0018, 0xbade0019, 0xbade001a, 0xbade001b, 0xbade001c, 0xbade001d, 0xbade001e, 0xbade001f,
	0xbade0020, 0xbade0021, 0xbade0022, 0xbade0023, 0xbade0024, 0xbade0025, 0xbade0026, 0xbade0027,
	0xbade0028, 0xbade0029, 0xbade002a, 0xbade002b, 0xbade002c, 0xbade002d, 0xbade002e, 0xbade002f,
	0xbade0030, 0xbade0031, 0xbade0032, 0xbade0033, 0xbade0034, 0xbade0035, 0xbade0036, 0xbade0037,
	0xbade0038, 0xbade0039, 0xbade003a, 0xbade003b, 0xbade003c, 0xbade003d, 0xbade003e, 0xbade003f
};

void cryptEnd(void)
{
	simple_printf("CRYPTING ENDED...\n");
	for (int i = 0; i < 2 * NB_BLOCKS; i++)
	{
		if (i != 0)
			simple_printf(".");
		simple_printf("%x", result_buffer[i]);
	}
	simple_printf("\n");
	CRYPT_DSA.ctrl = 0;
}

void* memcpy(void* dest, const void* src, unsigned int n);

int main(void)
{
	// RegisterISR(6, cryptEnd);
	// irq_enable();

	simple_printf("Let's start...\n");

	CRYPT_DSA.ctrl = 0;
	CRYPT_DSA.k[0] = 0xdeadbeef;
	CRYPT_DSA.k[1] = 0xc01dcafe;
	CRYPT_DSA.k[2] = 0xbadec0de;
	CRYPT_DSA.k[3] = 0x8badf00d;

	CRYPT_DSA.src = (uint32_t)&data[0];
	CRYPT_DSA.dest = (uint32_t)result_buffer;
	CRYPT_DSA.num = NB_BLOCKS;

	simple_printf("\nBENCHMARK PRESENT DMA POLLING :\n");

	unsigned int t;
	CRYPT_DSA.ctrl = 1;
	interval_timer_start();
	while (CRYPT_DSA.ctrl != 0)
		asm volatile("nop");
	t = interval_timer_val();
	simple_printf("duration : %u \n", t);

	simple_printf("\nBENCHMARK MEMCPY :\n");

	interval_timer_start();
	memcpy(result_buffer, data, 8 * NB_BLOCKS);
	t = interval_timer_val();
	simple_printf("duration : %u \n", t);

	// never return
	for (;;)
		;

	return 0;
}
