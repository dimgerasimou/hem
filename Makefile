# SPDX-License-Identifier: GPL-3.0-or-later
# hem

DESTDIR ?=

SHARE  := $(DESTDIR)/usr/share/hem
LIB    := $(DESTDIR)/usr/lib/hem
BIN    := $(DESTDIR)/usr/bin
UNITS  := $(DESTDIR)/usr/lib/systemd/user
LICDIR := $(DESTDIR)/usr/share/licenses/hem

BASHCOMP := $(DESTDIR)/usr/share/bash-completion/completions/hem
ZSHCOMP  := $(DESTDIR)/usr/share/zsh/site-functions/_hem
FISHCOMP := $(DESTDIR)/usr/share/fish/vendor_completions.d/hem.fish

CFLAGS ?= -O2
POLKIT  = $(shell pkg-config --cflags --libs polkit-agent-1 gio-unix-2.0)

# the plugins of other packages stay
remove = find $(SHARE) -mindepth 1 -maxdepth 1 ! -name plugins -exec rm -rf {} + 2>/dev/null; \
	rm -rf $(patsubst src/%,$(SHARE)/%,$(wildcard src/plugins/*)); \
	rmdir $(SHARE)/plugins $(SHARE) 2>/dev/null || true

.PHONY: all install uninstall run examples

all: build/hem-password

build/hem-password: agent/hem-password.c
	@echo "  CC       $@"
	@mkdir -p build
	@$(CC) -std=c23 -Wall -Wextra $(CPPFLAGS) $(CFLAGS) -o $@ $< $(LDFLAGS) $(POLKIT)

install: all
	@echo "  INSTALL  $(SHARE)"
	@$(remove)
	@for d in $$(cd src && find . -type d ! -name scripts); do \
		install -Dm644 -t $(SHARE)/$$d $$(find src/$$d -maxdepth 1 -type f); \
	done
	@install -Dm755 -t $(SHARE)/scripts src/scripts/*
	@install -Dm644 -t $(SHARE)/examples config/*.toml
	@install -Dm755 -t $(LIB) build/hem-password
	@install -Dm755 -t $(BIN) bin/hem
	@install -Dm644 -t $(UNITS) systemd/hem.service
	@install -Dm644 completions/hem.bash $(BASHCOMP)
	@install -Dm644 completions/_hem $(ZSHCOMP)
	@install -Dm644 completions/hem.fish $(FISHCOMP)
	@install -Dm644 LICENSE $(LICDIR)/LICENSE

uninstall:
	@echo "  REMOVE   $(SHARE)"
	@$(remove)
	@rm -rf $(LIB) $(BIN)/hem $(UNITS)/hem.service $(LICDIR) $(BASHCOMP) $(ZSHCOMP) $(FISHCOMP)

# Run it from here; saving a file in src shows the change right away.
run: all
	@HEM_DEV=1 HEM_LIB=$(CURDIR)/build HEM_SHARE=$(CURDIR)/src bin/hem start

# Make config/*.toml again after changing src/schema (needs jq).
examples:
	@tools/examples
