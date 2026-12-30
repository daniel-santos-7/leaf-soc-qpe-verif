# Leaf SoC QPE: Verification

Gate-level area estimate and Verilog simulation of the [Leaf SoC QPE](https://github.com/daniel-santos-7/leaf-soc-qpe) releases, with RAM1 built from technology SRAM macros.

The SoC itself is developed in the main repository. This one downloads a release package, which carries the design converted to Verilog, and runs it with the SRAM models of the target technology.

## Technology files

**The technology files are not included**, because they cannot be redistributed. Without them, `make run` and `make area` stop with `tech/sram_dp.v is missing`. To use another technology, supply these files in `tech/`, or in the directory given by `TECH_DIR`:

| File | Used by | Contents |
|------|---------|----------|
| `sram_dp.v` | `run`, `area` | Module `sram_dp`, which maps the RAM1 interface (2048 x 16, dual port) onto the SRAM cell. With `SRAM_DP_BLACKBOX` defined, it also declares the cell as a black box for Yosys |
| `ram.v` | `run` | Simulation model of the cell |
| `ram1_preload.vh` | `run` | Included by the testbench: loads `work/vsim/ram1_<bank>_<lo\|hi>.hex` into the cells after reset |

## Dependencies

- [Icarus Verilog](https://github.com/steveicarus/iverilog), for the simulation
- [Yosys](https://github.com/YosysHQ/yosys), for the area estimate
- Python 3
- [GitHub CLI](https://cli.github.com/), logged in, to download the release

## Usage

Run from the root of the repository.

```bash
make run PROGRAM=hello-world.bin   # simulate a program loaded into RAM1
make area                          # print the area of each module
make clean                         # delete work/
```

`PROGRAM` is a raw image of up to 32 KB, linked to run from RAM1. The programs in the main repository's `sw/` directory can be used. The simulation prints what the SoC sends over the UART; read that output to tell whether the program passed.

| Variable | Default | Meaning |
|----------|---------|---------|
| `PROGRAM` | none | Program to simulate, required by `run` |
| `RUN_CYCLES` | `500000` | Clock cycles to simulate after boot |
| `AREA_DEPTH` | `3` | Hierarchy levels in the area table |
| `SOC_VERSION` | `v0.1.0` | Release to download |
| `SOC_PACKAGE` | release of `SOC_VERSION` | Local `.tar.gz` package to use instead |
| `TECH_DIR` | `tech` | Directory of the technology files |

The area is an estimate in transistors, from generic CMOS gates. The SRAM macros count as zero.

## License

[MIT](LICENSE)
