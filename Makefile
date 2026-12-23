override OPENAPI := node_modules/.bin/redocly
override PREVIEW_HTML = .preview/$(VERSION).html
override BUNDLED_SPECS := $(foreach dir,$(wildcard specs/*),dist/$(notdir $(dir)).json)

VERSION = v1

all: $(BUNDLED_SPECS)

$(BUNDLED_SPECS): dist/%.json: specs/%/spec.yaml $(shell find specs/$* -type f)
	@mkdir -p $(dir $@)
	@$(OPENAPI) bundle $< --output $@ --ext json

# `redocly preview-docs` loads the CDN's latest Redoc, which since Redoc 3 is
# a module build the 1.x preview page can't run, so it shows a blank page.
# `build-docs` uses the Redoc in node_modules instead. The loop rebuilds the
# page whenever a file under the spec changes; refresh the browser to see it.
.PHONY: preview
preview:
	@mkdir -p $(dir $(PREVIEW_HTML))
	@$(OPENAPI) build-docs specs/$(VERSION)/spec.yaml --output $(PREVIEW_HTML)
	@echo "Open $(abspath $(PREVIEW_HTML)) in a browser."
	@# Only macOS `open` opens a file; Debian's `open` is openvt. Neither opener
	@# may hold up the watch loop, so it runs in the background.
	@if [ "$$(uname)" = Darwin ]; then open $(PREVIEW_HTML); elif command -v xdg-open >/dev/null; then xdg-open $(PREVIEW_HTML) >/dev/null 2>&1 & fi
	@echo "Watching specs/$(VERSION) for changes. Press Ctrl+C to stop."
	@while sleep 1; do \
		if [ -n "$$(find specs/$(VERSION) -type f -newer $(PREVIEW_HTML) -print -quit)" ]; then \
			$(OPENAPI) build-docs specs/$(VERSION)/spec.yaml --output $(PREVIEW_HTML) || touch $(PREVIEW_HTML); \
		fi; \
	done

.PHONY: lint
lint:
	@$(OPENAPI) lint specs/$(VERSION)/spec.yaml
