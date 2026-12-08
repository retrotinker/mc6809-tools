/* disasm.h - the 6809 disassembler shared by sim6809's trace and
   objdump09 -d (mc6809-tools).  MIT, as the rest of sim6809. */
#ifndef DISASM_H
#define DISASM_H

#include <stdint.h>

/* how a field's value is written when no name stands for it */
enum { DF_NONE, DF_HEX2, DF_HEX4, DF_DEC };

/* one decoded instruction: its operand is pre, the field's value (as
   kind says, or a name in its place), then post; the field is the
   operand bytes a linker may fill in, fsize bytes at fpos (0 if none).
   For a branch or a ,PCR offset, value is the address it reaches (rel is
   set); otherwise it is the field's own value (a signed offset for an
   indexed one, kind DF_DEC). */
struct dis6809 {
	int ok;			/* 0: not an instruction ("???") */
	int len;		/* bytes, the prefix and operand included */
	char mn[8];		/* mnemonic, upper case */
	char pre[24], post[24];
	int kind;		/* DF_*: DF_NONE, no field */
	int fpos, fsize;
	int rel;		/* value is a PC-relative target */
	long value;
};

/* decode the instruction at mem[pc] (mem is 64K; addresses wrap) */
void dis6809_decode(const uint8_t *mem, uint16_t pc, struct dis6809 *d);

/* sim6809's trace: the instruction at mem[pc] as text, in buf; returns
   its length */
int disasm(const uint8_t *mem, uint16_t pc, char *buf, int buflen);

#endif
