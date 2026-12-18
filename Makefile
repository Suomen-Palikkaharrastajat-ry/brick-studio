HLINT ?= hlint
FOURMOLU ?= fourmolu
GENERATOR_NIX ?= generator-nix
VITE ?= vite --configLoader native
WATCH_PORT ?= 5174
PREVIEW_PORT ?= 4174

.DEFAULT_GOAL := help

.PHONY: help
help: ## Show available targets
	@grep -hE '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*?## "}; !seen[$$1]++ {printf "\033[36m%-30s\033[0m %s\n", $$1, $$2}'

# ── Vendor / submodules ──────────────────────────────────────────────────────

.PHONY: vendor
vendor: ## Init and update all git submodules and configure symlinks
	@[ -z "$$CI" ] || git config --global url."https://github.com/".insteadOf "git@github.com:"
	@if [ -d .git ]; then \
		if [ -z "$$CI" ] && [ -d ../master-builder/.git ]; then \
			git -c submodule."vendor/master-builder".url="$(abspath ../master-builder)" -c protocol.file.allow=always submodule update --init; \
		else \
			git submodule update --init; \
		fi; \
	elif [ ! -d vendor/master-builder ]; then \
		mkdir -p vendor && git clone https://github.com/Suomen-Palikkaharrastajat-ry/master-builder.git vendor/master-builder; \
	fi
	mkdir -p studio-app/review/src
	ln -sfn ../vendor/master-builder/packages studio-app/packages
	ln -sfn ../../../vendor/master-builder/review/src/LlmAgent studio-app/review/src/LlmAgent

# ── Development environment ──────────────────────────────────────────────────

.PHONY: shell
shell: ## Enter devenv shell
	devenv shell

.PHONY: develop
develop: devenv.local.nix devenv.local.yaml ## Bootstrap devenv shell + VS Code
	devenv shell --profile=devcontainer -- code .

# ── Sources ──────────────────────────────────────────────────────────────────

HS_SOURCES := $(shell find src generator -name '*.hs') brick-studio.cabal $(wildcard cabal.project*)
SHARED_ELM_SOURCES := $(shell find packages/brick-frame-viewport/src packages/brick-frame-simulation/src packages/brick-frame-simulator/src packages/brick-frame-ui/src packages/brick-frame-studio/src -name '*.elm' ! -name 'ColorData.elm')
STUDIO_APP_SOURCES := $(shell find studio-app/src -name '*.elm') $(SHARED_ELM_SOURCES) packages/brick-frame-data/src/EmbeddedParts.elm
VIEWPORT_JS_SOURCES := $(shell find packages/brick-frame-viewport/runtime -name '*.js') packages/brick-frame-viewport/geometry-worker.js
SHARED_PACKAGE_DIRS := packages/brick-frame-data/src/EmbeddedParts.elm packages/brick-frame-game packages/brick-frame-viewport packages/brick-frame-simulation packages/brick-frame-ui packages/brick-frame-studio packages/brick-frame-simulator/src/LDraw/Document.elm packages/brick-frame-simulator/src/LDraw/Export.elm packages/brick-frame-simulator/src/LDraw/Export packages/brick-frame-simulator/src/LDraw/Format.elm packages/brick-frame-simulator/src/LDraw/Writer.elm packages/brick-frame-simulator/src/Render/Pick.elm packages/brick-frame-simulator/src/Render/Shader.elm packages/brick-frame-simulator/src/Render/Style.elm packages/brick-frame-simulator/tests/LDraw/DocumentTest.elm packages/brick-frame-simulator/tests/LDraw/ExportTest.elm packages/brick-frame-simulator/tests/LDraw/Fixtures.elm packages/brick-frame-simulator/tests/Render/PickTest.elm packages/brick-frame-simulator/tests/Render/StyleTest.elm packages/brick-frame-simulator/src/LDraw/Flex.elm packages/brick-frame-simulator/src/LDraw/Steps.elm packages/brick-frame-simulator/src/Gear/Joint.elm packages/brick-frame-simulator/src/Gear/Physics.elm packages/brick-frame-simulator/src/LDraw/Connectivity.elm packages/brick-frame-simulator/src/LDraw/MovedParts.elm packages/brick-frame-simulator/tests/LDraw/MovedPartsTest.elm packages/brick-frame-simulator/src/LDraw/ColorAvailability.elm packages/brick-frame-simulator/tests/LDraw/StepsTest.elm packages/brick-frame-simulator/tests/LDraw/FlexTest.elm packages/brick-frame-simulator/tests/LDraw/ConnectivityTest.elm packages/brick-frame-simulator/tests/LDraw/CuratedCoverageTest.elm packages/brick-frame-simulator/tests/LDraw/CuratedParts.elm packages/brick-frame-simulator/tests/LDraw/PartGeometryFacts.elm packages/brick-frame-simulator/tests/LDraw/CuratedGeometryTest.elm packages/brick-frame-simulator/tests/LDraw/KnownMismatches.elm packages/brick-frame-simulator/tests/LDraw/ColorAvailabilityTest.elm packages/brick-frame-simulator/tests/Gear/JointTest.elm packages/brick-frame-simulator/tests/Gear/PhysicsTest.elm packages/brick-frame-simulator/src/LDraw/Catalog.elm packages/brick-frame-simulator/src/LDraw/BOM.elm packages/brick-frame-simulator/tests/LDraw/BOMTest.elm packages/brick-frame-simulator/src/Gear/Components.elm packages/brick-frame-simulator/tests/Gear/ComponentsTest.elm packages/brick-frame-simulator/src/LDraw/PrimitiveClass.elm packages/brick-frame-simulator/tests/LDraw/PartPrimitives.elm packages/brick-frame-simulator/tests/LDraw/FallbackFactsTest.elm
ELM_PACKAGE_SOURCES := $(shell find vendor/master-builder/packages -name '*.elm' -o -name '*.css' 2>/dev/null)

brick-data-generator: $(HS_SOURCES)
	cabal build --disable-tests generator
	cp $$(cabal list-bin --disable-tests generator) $@

GENERATED_ELM := packages/brick-frame-data/src/Data.elm packages/brick-frame-simulator/src/LDraw/ColorData.elm

.PHONY: generate
generate: ## Run Haskell generator to produce generated Elm data modules
	@if command -v $(GENERATOR_NIX) >/dev/null 2>&1; then \
		$(GENERATOR_NIX); \
	else \
		$(MAKE) brick-data-generator && ./brick-data-generator; \
	fi
	elm-format --yes $(GENERATED_ELM)

.PHONY: studio-dev
studio-dev: studio-app/.elm-tailwind/.stamp ## Start the studio Vite dev server (http://localhost:WATCH_PORT)
	cd studio-app && $(VITE) --host 0.0.0.0 --port $(WATCH_PORT)

.PHONY: dev
dev: studio-dev ## Start Vite dev server (WATCH_PORT)

.PHONY: watch
watch: dev ## Alias for dev (start Vite dev server on WATCH_PORT)

.PHONY: elm-tailwind-gen
elm-tailwind-gen: studio-app/.elm-tailwind/.stamp ## Generate typed Tailwind Elm modules into studio-app

studio-app/.elm-tailwind/.stamp: studio-app/elm.json studio-app/vite.config.mjs studio-app/main.css $(STUDIO_APP_SOURCES) $(ELM_PACKAGE_SOURCES) packages/brick-frame-data/src/Data.elm
	cd studio-app && elm-tailwind-classes gen
	mkdir -p studio-app/.elm-tailwind
	touch $@

build/.studio-stamp: studio-app/.elm-tailwind/.stamp $(STUDIO_APP_SOURCES) $(ELM_PACKAGE_SOURCES) $(VIEWPORT_JS_SOURCES) studio-app/elm.json studio-app/vite.config.mjs studio-app/index.html studio-app/main.js studio-app/main.css packages/brick-frame-ui/theme.css
	mkdir -p build
	cd studio-app && $(VITE) build --outDir ../build/studio
	touch $@

.PHONY: studio-build
studio-build: build/.studio-stamp ## Production build of studio-app → build/studio/

.PHONY: build
build: studio-build ## Build studio-app

.PHONY: all
all: clean build ## Clean and rebuild everything

.PHONY: preview
preview: build ## Preview production build locally (PREVIEW_PORT)
	cd studio-app && $(VITE) preview --outDir ../build/studio --host 0.0.0.0 --port $(PREVIEW_PORT)

.PHONY: serve
serve: preview ## Alias for preview

# ── Test & Quality ───────────────────────────────────────────────────────────

.PHONY: elm-test
elm-test: elm-tailwind-gen ## Run studio-app unit tests
	cd studio-app && elm-test

.PHONY: test-lib
test-lib: ## Run shared package unit tests (simulator, viewport, simulation, ui, studio, game)
	cd packages/brick-frame-simulator && elm-test
	cd packages/brick-frame-viewport && elm-test
	cd packages/brick-frame-simulation && elm-test
	cd packages/brick-frame-ui && elm-test
	cd packages/brick-frame-studio && elm-test
	cd packages/brick-frame-game && elm-test

.PHONY: test-game-js
test-game-js: ## Run the shared game runtime JS unit tests (multiplayer, vehicle registry, tilt, audio)
	node --test packages/brick-frame-game/runtime/*.test.mjs

.PHONY: test-viewport-js
test-viewport-js: ## Run the shared viewport runtime JS unit tests (webgl helpers, thumbnails, snapshots, hash codec)
	node --test packages/brick-frame-viewport/runtime/*.test.mjs

.PHONY: js-test
js-test: test-game-js test-viewport-js ## Run all shared runtime JS unit tests

.PHONY: test
test: check ## Run all tests (Haskell, studio-app, shared packages, and JS)
	$(MAKE) check-curated-parts
	$(MAKE) check-part-geometry-facts
	cabal test
	$(MAKE) elm-test
	$(MAKE) test-lib
	$(MAKE) js-test

CATALOG ?= ../brick-catalog/data/curated-parts.json
CURATED_PARTS_URL ?= https://catalog.palikkaharrastajat.fi/indices/parts-curated.json
CURATED_PARTS_ELM := packages/brick-frame-simulator/tests/LDraw/CuratedParts.elm
MOVED_PARTS_ELM := packages/brick-frame-simulator/src/LDraw/MovedParts.elm

.PHONY: curated-parts
curated-parts: ## Regenerate CuratedParts.elm (CATALOG, else the live index) and MovedParts.elm (CATALOG only)
	@src="$(CATALOG)"; [ -f "$$src" ] || { echo "curated-parts: $(CATALOG) not found, using $(CURATED_PARTS_URL)"; src="$(CURATED_PARTS_URL)"; }; \
	node scripts/generate-curated-parts.mjs "$$src" | elm-format --stdin > $(CURATED_PARTS_ELM).tmp && mv $(CURATED_PARTS_ELM).tmp $(CURATED_PARTS_ELM)
	@if [ ! -f "$(CATALOG)" ]; then echo "curated-parts: $(CATALOG) not found, keeping $(MOVED_PARTS_ELM)"; exit 0; fi; \
	node scripts/generate-curated-parts.mjs --moved "$(CATALOG)" | elm-format --stdin > $(MOVED_PARTS_ELM).tmp && mv $(MOVED_PARTS_ELM).tmp $(MOVED_PARTS_ELM)

.PHONY: check-curated-parts
check-curated-parts: ## Check CuratedParts.elm and MovedParts.elm against CATALOG (skips when the catalog is absent)
	@if [ ! -f "$(CATALOG)" ]; then echo "check-curated-parts: $(CATALOG) not found, skipping"; exit 0; fi; \
	node scripts/generate-curated-parts.mjs "$(CATALOG)" | elm-format --stdin | diff -u -I '^Generated from' $(CURATED_PARTS_ELM) - \
		|| { echo "check-curated-parts: $(CURATED_PARTS_ELM) is out of date; run make curated-parts"; exit 1; }; \
	node scripts/generate-curated-parts.mjs --moved "$(CATALOG)" | elm-format --stdin | diff -u -I '^Generated from' $(MOVED_PARTS_ELM) - \
		|| { echo "check-curated-parts: $(MOVED_PARTS_ELM) is out of date; run make curated-parts"; exit 1; }

CATALOG_DIR ?= ../brick-catalog
PART_GEOMETRY_FACTS_ELM := packages/brick-frame-simulator/tests/LDraw/PartGeometryFacts.elm
PART_PRIMITIVES_ELM := packages/brick-frame-simulator/tests/LDraw/PartPrimitives.elm
PRIMITIVE_CLASS_ELM := packages/brick-frame-simulator/src/LDraw/PrimitiveClass.elm
FACTS_GEN := node scripts/generate-part-geometry-facts.mjs "$(CATALOG_DIR)"

.PHONY: part-geometry-facts
part-geometry-facts: ## Regenerate PartGeometryFacts.elm, PartPrimitives.elm and LDraw/PrimitiveClass.elm from CATALOG_DIR's dist/bundles (run npm run build there first)
	$(FACTS_GEN) | elm-format --stdin > $(PART_GEOMETRY_FACTS_ELM).tmp && mv $(PART_GEOMETRY_FACTS_ELM).tmp $(PART_GEOMETRY_FACTS_ELM)
	$(FACTS_GEN) --part-primitives | elm-format --stdin > $(PART_PRIMITIVES_ELM).tmp && mv $(PART_PRIMITIVES_ELM).tmp $(PART_PRIMITIVES_ELM)
	$(FACTS_GEN) --primitive-classes | elm-format --stdin > $(PRIMITIVE_CLASS_ELM).tmp && mv $(PRIMITIVE_CLASS_ELM).tmp $(PRIMITIVE_CLASS_ELM)

.PHONY: check-part-geometry-facts
check-part-geometry-facts: ## Check PartGeometryFacts.elm, PartPrimitives.elm and LDraw/PrimitiveClass.elm against CATALOG_DIR's bundles (skips when they are absent)
	@if [ ! -d "$(CATALOG_DIR)/dist/bundles" ]; then echo "check-part-geometry-facts: $(CATALOG_DIR)/dist/bundles not found, skipping"; exit 0; fi; \
	$(FACTS_GEN) | elm-format --stdin | diff -u -I '^Generated from' $(PART_GEOMETRY_FACTS_ELM) - > /dev/null \
		|| { echo "check-part-geometry-facts: $(PART_GEOMETRY_FACTS_ELM) is out of date; run make part-geometry-facts"; exit 1; }; \
	$(FACTS_GEN) --part-primitives | elm-format --stdin | diff -u -I '^Generated from' $(PART_PRIMITIVES_ELM) - > /dev/null \
		|| { echo "check-part-geometry-facts: $(PART_PRIMITIVES_ELM) is out of date; run make part-geometry-facts"; exit 1; }; \
	$(FACTS_GEN) --primitive-classes | elm-format --stdin | diff -u -I '^Generated from' $(PRIMITIVE_CLASS_ELM) - > /dev/null \
		|| { echo "check-part-geometry-facts: $(PRIMITIVE_CLASS_ELM) is out of date; run make part-geometry-facts"; exit 1; }

.PHONY: elm-check
elm-check: ## Check Elm formatting
	cd studio-app && elm-format --validate src/ tests/
	elm-format --validate $(SHARED_PACKAGE_DIRS)

.PHONY: elm-format
elm-format: ## Auto-format Elm source files
	cd studio-app && elm-format --yes src/ tests/
	elm-format --yes $(SHARED_PACKAGE_DIRS)

.PHONY: elm-review
elm-review: ## Run elm-review on studio-app
	cd studio-app && elm-review

.PHONY: review
review: elm-review ## Alias for elm-review

.PHONY: elm-review-fix
elm-review-fix: ## Run elm-review with auto-fix
	cd studio-app && elm-review --fix

.PHONY: review-fix
review-fix: elm-review-fix ## Alias for elm-review-fix

.PHONY: check
check: ## Check formatting, hlint, and elm-review
	$(HLINT) src generator
	$(MAKE) elm-check
	$(MAKE) elm-review

.PHONY: format
format: ## Auto-format Haskell and Elm source files
	find src generator -name '*.hs' | xargs $(FOURMOLU) --mode inplace
	$(MAKE) elm-format
	treefmt

.PHONY: fmt
fmt: format ## Alias for format

.PHONY: clean
clean: ## Remove build artifacts
	cabal clean
	rm -rf build brick-data-generator .hpc studio-app/.elm-tailwind studio-app/elm-stuff studio-app/.vite packages/*/elm-stuff packages/brick-frame-data/src/.data-nix-stamp build/.studio-stamp
