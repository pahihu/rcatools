#ifndef _1802_H
#define _1802_H

typedef unsigned char Byte;
typedef unsigned short Word;

#define Lo(x)           ((x) & 15)
#define Hi(x)           Lo((x) >> 4)
#define HiLo(x,y)       ((Lo(x) << 4) + Lo(y))
#define LO(x)           (0xFF & (x))
#define HI(x)           LO((x) >> 8)
#define HILO(x,y)       ((LO(x) << 8) + LO(y))

#define DC3     0x13

extern FILE *fdd[];
extern int fddro[];
extern int nfdd;

extern int ucase(int c);
extern int isdig(int c);
extern int ishex(int c);
extern int digit(int c);

#define CMD_X 20
#define CMD_Y 16
extern void ut20xy(FILE*,Word,Word,int,Word);
extern int cmdShell(void);

#endif
