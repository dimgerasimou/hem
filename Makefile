# SPDX-License-Identifier: GPL-3.0-or-later
# hem

DESTDIR ?=

SHARE  := $(DESTDIR)/usr/share/hem
BIN    := $(DESTDIR)/usr/bin
UNITS  := $(DESTDIR)/usr/lib/systemd/user
LICDIR := $(DESTDIR)/usr/share/licenses/hem

.PHONY: install uninstall run examples

install:
	@echo "  INSTALL  $(SHARE)"
	@rm -rf $(SHARE)
	@for d in $$(cd src && find . -type d ! -name scripts); do \
		install -Dm644 -t $(SHARE)/$$d $$(find src/$$d -maxdepth 1 -type f); \
	done
	@install -Dm755 -t $(SHARE)/scripts src/scripts/*
	@install -Dm644 -t $(SHARE)/examples config/*.toml
	@install -Dm755 -t $(BIN) bin/hem
	@install -Dm644 -t $(UNITS) systemd/hem.service
	@install -Dm644 LICENSE $(LICDIR)/LICENSE

uninstall:
	@echo "  REMOVE   $(SHARE)"
	@rm -rf $(SHARE) $(BIN)/hem $(UNITS)/hem.service $(LICDIR)

# Run it from here; saving a file in src shows the change right away.
run:
	@HEM_DEV=1 HEM_SHARE=$(CURDIR)/src bin/hem start

# Make config/*.toml again after changing src/schema (needs jq).
examples:
	@tools/examples
