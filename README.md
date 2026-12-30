# Leaf SoC QPE: Verification

Verilog simulation of the [Leaf SoC QPE](https://github.com/daniel-santos-7/leaf-soc-qpe) releases, with RAM1 built from technology SRAM macros.

The SoC itself is developed in the main repository. This one downloads a release package, which carries the design converted to Verilog, and runs it with the SRAM models of the target technology.

## Technology files

**The technology files are not included**, because they cannot be redistributed. Without them, `make run` stops with `tech/sram_dp.v is missing`. To use another technology, supply these files in `tech/`, or in the directory given by `TECH_DIR`:

| File | Contents |
|------|----------|
| `sram_dp.v` | Module `sram_dp`, which maps the RAM1 interface (2048 x 16, dual port) onto the SRAM cell |
| `ram.v` | Simulation model of the cell |
| `ram1_preload.vh` | Included by the testbench: loads `work/vsim/ram1_<bank>_<lo\|hi>.hex` into the cells after reset |

## Dependencies

- [Icarus Verilog](https://github.com/steveicarus/iverilog), for the simulation
- Python 3
- [GitHub CLI](https://cli.github.com/), logged in, to download the release

## Usage

Run from the root of the repository.

```bash
make run PROGRAM=hello-world.bin       # simulate a program loaded into RAM1
make work/leaf-soc-qpe-v0.1.0.tar.gz   # download the release package
make rtl/leaf_soc.v                    # extract the SoC's Verilog from the release
make clean                             # delete work/ and rtl/leaf_soc.v
```

The download and `make rtl/leaf_soc.v` do not need the technology files, and `make run` runs both when needed. To download another release, set `SOC_VERSION` to the version in the file name. An existing `rtl/leaf_soc.v` is kept, unless `SOC_VERSION` or `SOC_PACKAGE` is given.

`PROGRAM` is a raw image of up to 32 KB, linked to run from RAM1. The programs in the main repository's `sw/` directory can be used. The simulation prints what the SoC sends over the UART; read that output to tell whether the program passed.

| Variable | Default | Meaning |
|----------|---------|---------|
| `PROGRAM` | none | Program to simulate, required by `run` |
| `RUN_CYCLES` | `500000` | Clock cycles to simulate after boot |
| `SOC_VERSION` | `v0.1.0` | Release to download |
| `SOC_PACKAGE` | `work/leaf-soc-qpe-<SOC_VERSION>.tar.gz` | Local `.tar.gz` package to use instead of the download |
| `TECH_DIR` | `tech` | Directory of the technology files |

## License

[MIT](LICENSE)
