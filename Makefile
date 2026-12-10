# lowpoly: one pipeline over the stage repositories in stages/ (git submodules).
# Each stage reads and writes files with a fixed format, so a path is a choice of stages:
#
#   make traced    PDF -> trace -> export                          the PDF's own tabs
#   make checked   PDF -> trace -> fold (glue check) -> export     the trace checked in 3D
#   make reworked  PDF -> trace -> fold -> unfold -> export        generated tabs, build order
#   make nested    reworked, then papercraft-nester orders the paths on each sheet
#                  (and packs fresh sheets when INVENTORY=path/inventory.json is given)
#   make obj OBJ=model.obj   any low-poly OBJ -> template PDF + flawed copy (lowpoly-trace's
#                  `make obj`), to run the paths above on
#
# Single stages: trace, fold, view, export, export-traced, assembly, headfit, recut
# (MATERIAL= or PIECES=), cutpath, nest. `make test` runs every stage's own checks.
# `make example` copies lowpoly-trace's synthetic example to work/example/ (the default CONFIG).
# A real model: make checked CONFIG=/path/to/data/<model>/<model>.yaml
#
#   make tools     fetch or update the stages (git submodule update --init --remote)
#   make install   Python packages for every stage (Poppler and Tesseract come from the OS)

PYTHON  ?= python3
TRACE   := stages/lowpoly-trace
FOLD    := stages/lowpoly-fold
UNFOLD  := stages/lowpoly-unfold
NEST    := stages/papercraft-nester
CONFIG  ?= work/example/example.yaml
PROJECT ?= $(basename $(notdir $(CONFIG)))
OUT     ?= $(patsubst %/,%,$(dir $(CONFIG)))
CFG     := $(abspath $(CONFIG))
PATHSEP := $(if $(filter Windows_NT,$(OS)),;,:)
SRC      = $(CURDIR)/$(1)/src
# The export takes generated tabs and build order from lowpoly-unfold when it is importable;
# export-traced leaves unfold off the path, so the PDF's tabs stay.
BASEPATH := $(call SRC,$(TRACE))$(PATHSEP)$(call SRC,$(FOLD))$(PATHSEP)$(call SRC,$(NEST))
export PYTHONPATH := $(BASEPATH)$(PATHSEP)$(call SRC,$(UNFOLD))$(if $(PYTHONPATH),$(PATHSEP)$(PYTHONPATH))

.PHONY: traced checked reworked nested obj trace fold view export export-traced assembly headfit \
        recut cutpath nest example test tools install clean

traced: trace export-traced
checked: trace fold export-traced
reworked: trace fold assembly export
nested: reworked cutpath $(if $(INVENTORY),nest)

trace:
	"$(MAKE)" -C $(TRACE) CONFIG=$(CFG)

fold:
	"$(MAKE)" -C $(FOLD) CONFIG=$(CFG) TRACE=$(CURDIR)/$(TRACE) $(if $(COLD),COLD=$(COLD))

view:
	"$(MAKE)" -C $(FOLD) view CONFIG=$(CFG) VIEW_ROOT=$(CURDIR) VIEWER_PATH=$(FOLD)/app/fold3d-viewer.html

export-traced:
	PYTHONPATH="$(BASEPATH)" $(PYTHON) -m lowpoly_trace.export --config $(CFG) --output $(abspath $(OUT)) --traced-tabs

export:
	$(PYTHON) -m lowpoly_unfold.export --config $(CFG) --output $(abspath $(OUT))

assembly:
	"$(MAKE)" -C $(UNFOLD) assembly CONFIG=$(CFG)

headfit:
	"$(MAKE)" -C $(UNFOLD) headfit CONFIG=$(CFG) $(if $(HEAD),HEAD=$(HEAD)) $(if $(COMPARE),COMPARE=$(COMPARE))

recut:
	"$(MAKE)" -C $(UNFOLD) segment CONFIG=$(CFG) $(if $(MATERIAL),MATERIAL=$(MATERIAL)) $(if $(PIECES),PIECES=$(PIECES))

cutpath:
	$(PYTHON) -m papercraft_nester.cli cutpath --svg $(OUT)/$(PROJECT)-export.svg --output $(OUT)/$(PROJECT)-cutplan.svg $(CUTPATH_ARGS)

nest:
	@test -n "$(INVENTORY)" || { echo "usage: make nest INVENTORY=path/inventory.json"; exit 2; }
	$(PYTHON) -m papercraft_nester.cli nest --svg $(OUT)/$(PROJECT)-export.svg --manifest $(CFG) \
	  --inventory $(INVENTORY) --output $(OUT)/$(PROJECT)-nested.svg --export $(OUT)/$(PROJECT)-nested-export.svg
	$(PYTHON) -m papercraft_nester.cli cutpath --svg $(OUT)/$(PROJECT)-nested-export.svg --output $(OUT)/$(PROJECT)-nested-cutplan.svg $(CUTPATH_ARGS)

obj:
	"$(MAKE)" -C $(TRACE) obj OBJ=$(abspath $(OBJ)) $(if $(NAME),NAME=$(NAME)) $(if $(FAULTS),FAULTS="$(FAULTS)")

example:
	mkdir -p work/example
	cp $(TRACE)/data/example/example.yaml $(TRACE)/data/example/example.pdf work/example/

test:
	"$(MAKE)" -C $(TRACE) check
	"$(MAKE)" -C $(FOLD) check TRACE=$(CURDIR)/$(TRACE)
	"$(MAKE)" -C $(UNFOLD) check TRACE=$(CURDIR)/$(TRACE)

tools:
	git submodule update --init --remote

install:
	$(PYTHON) -m pip install -e $(TRACE) -e "$(FOLD)" -e "$(UNFOLD)" -e $(NEST)

clean:
	rm -rf work

# Docs: one template (docs-template/) for every site in the pipeline.
#   make docs-sync   rewrite each stage's docs/_quarto.yml from its docs/site.yml, with the shared
#                    look, footer and Pipeline menu (commit the result in each stage)
#   make docs        render this site and publish it to the docs branch
.PHONY: docs-sync docs
docs-sync:
	$(PYTHON) docs-template/site.py docs $(foreach s,$(TRACE) $(FOLD) $(UNFOLD),$(if $(wildcard $(s)/docs/site.yml),$(s)/docs))

docs:
	sh docs/publish.sh
