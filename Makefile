NAME    ?= connect
PREFIX  ?= /usr/local
DESTDIR ?=
BINDIR  ?= $(PREFIX)/bin
ZSHDIR  ?= $(PREFIX)/share/zsh/site-functions
BASHDIR ?= $(PREFIX)/share/bash-completion/completions

.PHONY: install uninstall test lint

install:
	install -d $(DESTDIR)$(BINDIR) $(DESTDIR)$(ZSHDIR) $(DESTDIR)$(BASHDIR)
	install -m 0755 bin/connect $(DESTDIR)$(BINDIR)/$(NAME)
	sed "s/^\#compdef connect\$$/\#compdef $(NAME)/" completions/zsh/_connect > $(DESTDIR)$(ZSHDIR)/_$(NAME)
	chmod 0644 $(DESTDIR)$(ZSHDIR)/_$(NAME)
	sed "s/^complete -F _connect connect\$$/complete -F _connect $(NAME)/" completions/bash/connect > $(DESTDIR)$(BASHDIR)/$(NAME)
	chmod 0644 $(DESTDIR)$(BASHDIR)/$(NAME)

uninstall:
	rm -f $(DESTDIR)$(BINDIR)/$(NAME)
	rm -f $(DESTDIR)$(ZSHDIR)/_$(NAME)
	rm -f $(DESTDIR)$(BASHDIR)/$(NAME)

test:
	bash tests/run.sh

lint:
	shellcheck bin/connect install.sh tests/run.sh completions/bash/connect
