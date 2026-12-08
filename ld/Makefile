
LIBDIR	=$(PREFIX)/bin
# CFLAGS and LDFLAGS may come from the environment (rpmbuild's)
CFLAGS	?=-O
LDFLAGS	?=
# the version -v prints (VERSION, from the top-level Makefile)
VERDEF=$(if $(VERSION),-DVERSION='"$(VERSION)"')
ALL_CFLAGS=-std=gnu89 $(VERDEF) $(CFLAGS)

DEFS	=-DREL_OUTPUT

OBJS= dumps.o io.o ld.o readobj.o table.o typeconv.o linksyms.o mkar.o \
      writex86.o script.o srec.o

all: ld09 objdump09 objcopy09

ld09: $(OBJS)
	$(CC) $(ALL_CFLAGS) $(LDFLAGS) $(OBJS) -o $@

# -d's decoder is sim6809's (C11, MIT)
SIMSRC	=../sim6809/src

objdump09: objdump86.c disasm.o $(SIMSRC)/disasm.h
	$(CC) $(ALL_CFLAGS) -I$(SIMSRC) $(LDFLAGS) objdump86.c disasm.o -o $@

disasm.o: $(SIMSRC)/disasm.c $(SIMSRC)/disasm.h
	$(CC) -std=c11 $(CFLAGS) -c $(SIMSRC)/disasm.c -o $@

objcopy09: objcopy.c srec.c srec.h
	$(CC) $(ALL_CFLAGS) $(LDFLAGS) objcopy.c srec.c -o $@

install: ld09 objdump09 objcopy09
	install -d $(DESTDIR)$(LIBDIR)
	install -m 755 ld09 $(DESTDIR)$(LIBDIR)
	install -m 755 objdump09 $(DESTDIR)$(LIBDIR)
	ln -f $(DESTDIR)$(LIBDIR)/objdump09 $(DESTDIR)$(LIBDIR)/nm09
	ln -f $(DESTDIR)$(LIBDIR)/objdump09 $(DESTDIR)$(LIBDIR)/size09
	install -m 755 objcopy09 $(DESTDIR)$(LIBDIR)

clean realclean clobber:
	rm -f *.o ld09 objdump09 objcopy09

$(OBJS): align.h byteord.h config.h const.h globvar.h obj.h \
	 syshead.h type.h x86_aout.h
ld.o linksyms.o script.o writex86.o: script.h
script.o srec.o: srec.h

.c.o:
	$(CC) $(ALL_CFLAGS) $(DEFS) -c $< -o $@

# (VERSION is set there)
io.o: ../Makefile
