LEX = lex
# YACC = byacc
CFLAGS = -g -Wall

all: beb18


lex.yy.c: calc18.l
	$(LEX) calc18.l

y.tab.c: calc18.y
	$(YACC) -d -v calc18.y

beb18: lex.yy.c y.tab.c y.tab.h comp18.c
	$(CC) $(CFLAGS) -o $@ y.tab.c lex.yy.c comp18.c

test: beb18
	./tests/expressions.sh

clean:
	$(RM) lex.yy.c
	$(RM) y.tab.c y.tab.h
	$(RM) beb18
	$(RM) -rf beb18.dSYM
