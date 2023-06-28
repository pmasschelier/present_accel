#include <stdint.h>
#include "simple_printf.h"
#include "nios2_irq.h"

typedef struct {
	uint32_t data;
	uint32_t enable;
	uint32_t irq_mask;
	uint32_t irq_pol;
	uint32_t irq_ack;
} prog_gpio_t;

// define macros to access to the data registers of
// the LEDs and SWs PIOs
#define PROG_GPIO (*(volatile prog_gpio_t *)0x00009000)

void updateLED(void)
{
	PROG_GPIO.data = PROG_GPIO.data;
	PROG_GPIO.irq_ack = 0;
}

int main(void)
{
	irq_enable();
	RegisterISR(5, updateLED);

	simple_printf("Let's start...\n");

	PROG_GPIO.enable = 0xffff;
	PROG_GPIO.data = 0xffff;

	PROG_GPIO.irq_mask = 0x3ff;
	PROG_GPIO.irq_pol = 0;

	// never return
	for (;;);

	return 0;
}
