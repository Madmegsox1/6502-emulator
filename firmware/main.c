/*
 * main.c - test firmware for the Zig 6502 emulator.
 *
 * Exercises the I/O device (io.h) and a spread of cc65-generated code paths:
 * the C stack, recursion, function pointers (JMP indirect), the 16/32-bit
 * runtime (multiply, divide, shifts), and DATA/BSS initialisation performed
 * by crt0.s.  Every result is printed so the emulator test can compare the
 * transcript byte for byte, and the number of failed self-checks is returned
 * through the EXIT_CODE register.
 *
 * Expected transcript for input "Hello, 6502!\n" is in the emulator's
 * src/tests.zig ("Firmware - cc65 I/O").
 */
#include <ctype.h>
#include <string.h>

#include "io.h"

/* --- data the startup code must set up ---------------------------------- */

/* DATA segment: initial value lives in ROM, copydata moves it to RAM. */
static unsigned int data_counter = 1000;
static char data_text[] = "data";

/* BSS segment: must read as zero after zerobss. */
static unsigned int bss_counter;
static char bss_text[8];

/* RODATA: stays in ROM. */
static const unsigned char rodata_table[8] = { 1, 1, 2, 3, 5, 8, 13, 21 };

/* --- helpers ------------------------------------------------------------ */

static unsigned char failures;

static void check(const char *name, unsigned long got, unsigned long want)
{
    tx_puts(name);
    tx_puts(": ");
    tx_put_u32(got);
    if (got == want) {
        tx_puts(" ok\n");
    } else {
        tx_puts(" FAIL (want ");
        tx_put_u32(want);
        tx_puts(")\n");
        ++failures;
    }
}

static unsigned int fact(unsigned char n)
{
    return n <= 1 ? 1 : n * fact(n - 1);
}

static unsigned char fib(unsigned char n)
{
    return n < 2 ? n : fib(n - 1) + fib(n - 2);
}

static unsigned char add3(unsigned char a) { return a + 3; }
static unsigned char dbl(unsigned char a)  { return a * 2; }

typedef unsigned char (*op_fn)(unsigned char);
static const op_fn ops[2] = { add3, dbl };

/* --- program ------------------------------------------------------------ */

static char line[32];

int main(void)
{
    unsigned char len;
    unsigned char i;
    unsigned int sum;
    unsigned char acc;

    tx_puts("6502 cc65 firmware\n");

    /* 1. Echo a line from the input, then an upper-cased copy. */
    len = rx_gets(line, sizeof(line));

    tx_puts("echo: ");
    tx_puts(line);
    tx_putc('\n');

    tx_puts("upper: ");
    for (i = 0; i < len; ++i)
        tx_putc((unsigned char)toupper(line[i]));
    tx_putc('\n');

    sum = 0;
    for (i = 0; i < len; ++i)
        sum += (unsigned char)line[i];

    check("len", len, 12);
    check("sum", sum, 814);
    check("strlen", strlen(line), len);

    /* 2. Input is exhausted: a further read must report EOF. */
    check("eof", (unsigned long)(rx_getc() == -1), 1);

    /* 3. Startup code: DATA copied from ROM, BSS zeroed. */
    check("data", data_counter, 1000);
    check("bss", bss_counter, 0);
    check("bss_text", bss_text[0] | bss_text[7], 0);
    check("data_text", (unsigned long)(strcmp(data_text, "data") == 0), 1);
    data_counter += 234;
    check("data_rw", data_counter, 1234);
    strcpy(bss_text, "bss");
    check("bss_rw", (unsigned long)(strcmp(bss_text, "bss") == 0), 1);

    /* 4. Arithmetic through the cc65 runtime library. */
    check("mul16", 123u * 456u, 56088ul);
    check("div16", 56088u / 123u, 456);
    check("mod16", 56088u % 100u, 88);
    check("shl16", 1u << 15, 32768ul);
    check("mul32", 65536ul * 1000ul, 65536000ul);
    check("div32", 100000ul / 7ul, 14285);
    check("mod32", 100000ul % 7ul, 5);
    check("neg16", (unsigned int)(-12345 / 100), (unsigned int)-123);

    /* 5. Stack-heavy code: recursion. */
    check("fact", fact(8), 40320ul);
    check("fib", fib(12), 144);

    /* 6. Indirect calls through a function-pointer table (JMP (abs)). */
    acc = 5;
    for (i = 0; i < 2; ++i)
        acc = ops[i](acc);
    check("fnptr", acc, 16);

    /* 7. RODATA table walk. */
    sum = 0;
    for (i = 0; i < sizeof(rodata_table); ++i)
        sum += rodata_table[i];
    check("rodata", sum, 54);

    /* 8. Hex formatting. */
    tx_puts("hex: ");
    tx_put_hex8(0x00);
    tx_putc(' ');
    tx_put_hex8(0xA5);
    tx_putc(' ');
    tx_put_hex8(0xFF);
    tx_putc('\n');

    tx_puts("failures: ");
    tx_put_u16(failures);
    tx_putc('\n');

    tx_puts("done\n");
    halt(failures);

    return 0;
}
