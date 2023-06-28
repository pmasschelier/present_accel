#include <stdint.h>
#include "simple_printf.h"
#include "nios2_irq.h"

typedef struct {
    uint32_t k[4];
    uint32_t src;
    uint32_t dest;
    uint32_t num;
    uint32_t ctrl;
} DMA_t;

#define CRYPT_DSA (*(volatile DMA_t *)0x00009000)

#define NB_BLOCKS 4 // NOMBRE DE BLOCKS DE 64 BITS À CHIFFRER

uint32_t result_buffer[2 * NB_BLOCKS];

void cryptEnd(void)
{
	simple_printf("CRYPTING ENDED...\n");
	for(int i = 0; i < 2 * NB_BLOCKS; i++) {
		if(i != 0)
			simple_printf(".");
		simple_printf("%x", result_buffer[i]);
	}
	simple_printf("\n");
	CRYPT_DSA.ctrl = 0;
}

uint32_t data[] = {0xbade0000, 0xbade0001, 0xbade0002, 0xbade0003, 0xbade0004, 0xbade0005, 0xbade0006, 0xbade0007};

int main(void)
{
	irq_enable();
	RegisterISR(6, cryptEnd);

	simple_printf("Let's start...\n");

	CRYPT_DSA.ctrl = 0;
	CRYPT_DSA.k[0] = 0xdeadbeef;
	CRYPT_DSA.k[1] = 0xc01dcafe;
	CRYPT_DSA.k[2] = 0xbadec0de;
	CRYPT_DSA.k[3] = 0x8badf00d;
	// static const char * data = "Hello World!....";
	CRYPT_DSA.src = (uint32_t) &data[0];
	CRYPT_DSA.dest = (uint32_t) result_buffer;
    CRYPT_DSA.num = NB_BLOCKS;
	CRYPT_DSA.ctrl = 1;

	// never return
	for (;;);

	return 0;
}
