/*
 * io.c - polled serial + halt driver for the Zig 6502 emulator.
 */
#include "io.h"

void tx_putc(unsigned char c)
{
    /* Wait until the device has taken the previous byte. */
    while (TX_CTRL != 0)
        ;
    TX_DATA = c;
    TX_CTRL = TX_SEND;
}

void tx_puts(const char *s)
{
    while (*s)
        tx_putc((unsigned char)*s++);
}

void tx_put_u32(unsigned long v)
{
    char buf[11];
    unsigned char i = sizeof(buf);

    buf[--i] = '\0';
    do {
        buf[--i] = (char)('0' + (unsigned char)(v % 10));
        v /= 10;
    } while (v);

    tx_puts(&buf[i]);
}

void tx_put_u16(unsigned int v)
{
    tx_put_u32(v);
}

void tx_put_i16(int v)
{
    if (v < 0) {
        tx_putc('-');
        tx_put_u16((unsigned int)(-v));
    } else {
        tx_put_u16((unsigned int)v);
    }
}

void tx_put_hex8(unsigned char v)
{
    static const char digits[] = "0123456789ABCDEF";
    tx_putc(digits[v >> 4]);
    tx_putc(digits[v & 0x0F]);
}

int rx_getc(void)
{
    unsigned char status;
    unsigned char c;

    for (;;) {
        status = RX_CTRL;
        if (status == RX_READY) {
            c = RX_DATA;
            RX_CTRL = RX_IDLE;   /* ACK - device loads the next byte */
            return c;
        }
        if (status == RX_EOF)
            return -1;
    }
}

unsigned char rx_gets(char *buf, unsigned char max)
{
    unsigned char n = 0;
    int c;

    while (n + 1 < max) {
        c = rx_getc();
        if (c < 0 || c == '\n')
            break;
        buf[n++] = (char)c;
    }
    buf[n] = '\0';
    return n;
}

void halt(unsigned char code)
{
    EXIT_CODE = code;
    HALT = 1;
    for (;;)
        ;
}
