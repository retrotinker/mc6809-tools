VERSION=2.1.1

PREFIX=/usr/local
MANDIR=$(PREFIX)/share/man

DIRS=ar as ld sim6809

.PHONY: all check clean install docs rpm srpm FORCE

all: $(DIRS)
	for i in $^ ;\
	do \
		$(MAKE) PREFIX=$(PREFIX) VERSION=$(VERSION) -C $$i || exit 1 ;\
	done

# regression tests: compare outputs with the references in tests/ref;
# the man pages: each formats cleanly and names every option; and
# sim6809's own suites (its self-tests, built with this tree's tools)
check: all
	tests/run.sh
	tests/man.sh
	$(MAKE) -C sim6809 check

# the user's manual, doc/mc6809-tools-manual.pdf (pandoc and LaTeX): run
# after changing doc/manual.md or a man page, and commit the PDF
docs: doc/mc6809-tools-manual.pdf
	$(MAKE) -C sim6809 docs

doc/mc6809-tools-manual.pdf: doc/manual.md doc/man/*.1 doc/mkmanual.sh
	doc/mkmanual.sh

clean: $(DIRS)
	for i in $^ ;\
	do \
		$(MAKE) PREFIX=$(PREFIX) -C $$i clean || exit 1 ;\
	done
	rm -rf rpmbuild tests/out

install: $(DIRS)
	for i in $^ ;\
	do \
		$(MAKE) PREFIX=$(PREFIX) VERSION=$(VERSION) -C $$i install \
			|| exit 1 ;\
	done
	install -d $(DESTDIR)$(MANDIR)/man1
	install -m 644 doc/man/*.1 $(DESTDIR)$(MANDIR)/man1

# Fedora RPMs, in rpmbuild/.  The tarball is the release tag v$(VERSION),
# the same files as the GitHub archive the spec's Source0 names, or HEAD
# while VERSION isn't tagged yet; the spec itself comes from the work tree.
RPMTOP=$(CURDIR)/rpmbuild
TARBALL=$(RPMTOP)/SOURCES/mc6809-tools-$(VERSION).tar.gz
RPMTREE=$(shell git rev-parse -q --verify refs/tags/v$(VERSION) >/dev/null && echo v$(VERSION) || echo HEAD)

$(TARBALL): FORCE
	mkdir -p $(RPMTOP)/SOURCES
	@echo "mc6809-tools-$(VERSION).tar.gz from $(RPMTREE)"
	git archive --format=tar.gz --prefix=mc6809-tools-$(VERSION)/ -o $@ $(RPMTREE)
	cp -p mc6809-tools.rpmlintrc $(RPMTOP)/SOURCES/

rpm: $(TARBALL)
	rm -rf $(RPMTOP)/RPMS $(RPMTOP)/SRPMS
	rpmbuild -ba --define "_topdir $(RPMTOP)" mc6809-tools.spec

srpm: $(TARBALL)
	rpmbuild -bs --define "_topdir $(RPMTOP)" mc6809-tools.spec
