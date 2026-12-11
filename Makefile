all: a18 sim18 d18 beb18

a18:
	(cd a18; make)

sim18: a18
	(cd sim18; make)

d18:
	(cd disasm; make)

beb18:
	(cd calc18; make)

clean:
	(cd a18; make clean)
	(cd sim18; make clean)
	(cd disasm; make clean)
	(cd calc18; make clean)

# vim:set ts=2 sw=2 noet:
