# lowpoly

One pipeline for low poly papercraft, made of separate stages. Each stage is its own repository
(a git submodule in `stages/`) and reads and writes files with a fixed format, so you choose a
path through them:

| Stage | Repository | Takes | Gives |
|---|---|---|---|
| trace | [lowpoly-trace](https://github.com/HI-IDN/lowpoly-trace) | PDF template | traced SVG, edge table, check page, Cricut export (`lowpoly-export/1`) |
| fold | [lowpoly-fold](https://github.com/HI-IDN/lowpoly-fold) | traced SVG | 3D model (`fold3d.json`, OBJ), glue check, 3D viewer |
| unfold | [lowpoly-unfold](https://github.com/HI-IDN/lowpoly-unfold) | 3D model | generated glue tabs, build order, head fit, re-cut pieces |
| nest | [papercraft-nester](https://github.com/tungufoss/papercraft-nester) | Cricut export | packed sheets, cut / score / draw order per sheet |

```sh
git clone --recursive https://github.com/HI-IDN/lowpoly.git && cd lowpoly
make install        # every stage's Python package (Poppler and Tesseract come from the OS)
make example        # lowpoly-trace's synthetic example into work/example/

make traced         # PDF -> trace -> export, with the PDF's own tabs
make checked        # PDF -> trace -> fold (every glue checked in 3D) -> export
make reworked       # PDF -> trace -> fold -> unfold (generated tabs, build order) -> export
make nested         # reworked, then the cut order per sheet (INVENTORY=... also packs fresh sheets)
make obj OBJ=m.obj  # any low-poly OBJ -> template PDF to run the paths on
make view           # the folded model beside the pattern, on localhost
```

Your own model: `make checked CONFIG=/path/to/data/<model>/<model>.yaml`. Outputs go next to the
YAML. Single stages (`trace`, `fold`, `export`, `assembly`, `headfit`, `recut`, `cutpath`, `nest`)
are listed at the top of the [Makefile](Makefile); `make test` runs every stage's own checks and
`make tools` updates the stages.

## Licence and credit

Code: MIT, per stage. The stages were developed on the Bowser papercraft mask by Remy Del Toro
(© 2017), free for personal use; no repository here includes the template.
