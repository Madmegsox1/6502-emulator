/*
 * io.h - memory-mapped I/O for the Zig 6502 emulator.
 *
 * The emulator has no bus hooks, so the device is a *polled handshake*:
 * after every instruction the emulator inspects the control registers below
 * and services whatever the firmware asked for.  From the firmware's point of
 * view it behaves like a tiny UART with a "busy" bit plus a halt register.
 *
 *   $7F00  TX_DATA    W   byte to transmit
 *   $7F01  TX_CTRL    RW  write 1 to send TX_DATA; the device clears it to 0
 *                         once the byte has been taken
 *   $7F02  RX_DATA    R   received byte (valid while RX_CTRL == RX_READY)
 *   $7F03  RX_CTRL    RW  RX_IDLE  (0) - nothing loaded, write this to ACK
 *                         RX_READY (1) - RX_DATA holds an unread byte
 *                         RX_EOF   (2) - input exhausted, no more bytes coming
 *   $7F04  HALT       W   write non-zero to stop the CPU
 *   $7F05  EXIT_CODE  W   value reported by the emulator when HALT fires
 *
 * The register block lives at the top of RAM ($7F00-$7FFF) which machine.cfg
 * keeps out of the RAM area so nothing gets allocated over it.
 */
#ifndef IO_H
#define IO_H

#define IO_BASE 0x7F00u

#define IO_REG(off) (*(volatile unsigned char *)(IO_BASE + (off)))

#define TX_DATA   IO_REG(0)
#define TX_CTRL   IO_REG(1)
#define RX_DATA   IO_REG(2)
#define RX_CTRL   IO_REG(3)
#define HALT      IO_REG(4)
#define EXIT_CODE IO_REG(5)

#define TX_SEND   1

#define RX_IDLE   0
#define RX_READY  1
#define RX_EOF    2

/* Transmit */
void tx_putc(unsigned char c);
void tx_puts(const char *s);
void tx_put_u16(unsigned int v);
void tx_put_i16(int v);
void tx_put_u32(unsigned long v);
void tx_put_hex8(unsigned char v);

/* Receive: returns the next byte, or -1 once the input is exhausted. */
int rx_getc(void);
/* Reads up to `max - 1` bytes into `buf` stopping at '\n' (not stored).
 * Returns the number of bytes stored.  buf is always NUL-terminated. */
unsigned char rx_gets(char *buf, unsigned char max);

/* Stop the CPU. `code` is what the emulator reports. Never returns. */
void halt(unsigned char code);

#endif
