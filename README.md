# AXI4-Stream FIFO: Design and Functional Verification

A parameterized synchronous FIFO with AXI4-Stream interfaces, verified with a
layered, class-based SystemVerilog testbench (no UVM), SystemVerilog
Assertions and functional coverage. Simulated with Vivado XSim.

The base FIFO (`rtl/FIFO.sv`) is carried over from an earlier synchronous FIFO
design and verification project
([FIFO-design-and-verification](https://github.com/Rajdeep-2005/FIFO-design-and-verification)).
This project wraps it with AXI4-Stream handshaking and builds a new,
transaction-level (packet-based) testbench around it.

> **Status: work in progress.** See the [status table](#status) below.

---

## Block diagram

```plaintext
                         axis_fifo
          +---------------------------------------------------+
          |                                                   |
S_AXIS    |   wr_en = TVALID && TREADY       rd_en = !empty &&|
TVALID -->|   din   = {TLAST, TDATA}         (!out_valid ||   |    M_AXIS
TREADY <--|-- !full                           TREADY)         |
TDATA  -->|        +--------------------------+               |--> TVALID (out_valid)
TLAST  -->|------->|  FIFO (DEPTH x DATA_W+1) |--> data_out --|--> TDATA
          |        |  registered read output  |   (output     |--> TLAST
          |        +--------------------------+    register)  |<-- TREADY
          |                                                   |
          +---------------------------------------------------+
                     aclk, aresetn (active-low, async)
```

## Features

| Item | Description |
|------|-------------|
| Parameters | `DATA_W` (default 32), `DEPTH` (default 8, must be >= 2) |
| Slave port | `S_AXIS_TVALID`, `S_AXIS_TREADY`, `S_AXIS_TDATA`, `S_AXIS_TLAST` |
| Master port | `M_AXIS_TVALID`, `M_AXIS_TREADY`, `M_AXIS_TDATA`, `M_AXIS_TLAST` |
| Backpressure | `S_AXIS_TREADY = !full`. Output stalls when `M_AXIS_TREADY = 0` |
| Output hold logic | The base FIFO's registered `data_out` is used as the output register. A new word is popped only when that register is free or being consumed, so `TDATA`/`TLAST` stay stable while `TVALID=1` and `TREADY=0` |
| Throughput | 1 beat per clock when `M_AXIS_TREADY` stays high |
| Capacity | `DEPTH` words in the FIFO + 1 in the output register |
| TLAST | Stored next to the data (`{TLAST, TDATA}` per word) |
| TKEEP | Planned |

## Repository structure

```plaintext
axi4-stream-fifo-verification/
├── rtl/
│   ├── FIFO.sv               # base parameterized synchronous FIFO
│   └── axis_fifo.sv          # AXI4-Stream wrapper + output hold logic
├── tb/
│   ├── axis_if.sv            # AXI4-Stream interface + monitor clocking block
│   ├── axis_tb_pkg.sv        # package that includes all classes
│   ├── axis_fifo_sva.sv      # SVA, bound to the DUT with `bind`
│   ├── tb_top.sv             # clock/reset, interfaces, DUT, bind, test
│   └── classes/
│       ├── axis_cfg.sv        # parameters + test knobs
│       ├── axis_packet.sv     # transaction: one packet (beats + TLAST)
│       ├── axis_generator.sv  # constrained-random packets -> mailbox
│       ├── axis_driver.sv     # drives S_AXIS, random TVALID gaps
│       ├── axis_sink.sv       # drives M_AXIS_TREADY, random backpressure
│       ├── axis_monitor.sv    # passive monitor, beats -> packets on TLAST
│       ├── axis_scoreboard.sv # queue-based in-order packet checker
│       ├── axis_env.sv        # builds and connects everything
│       └── axis_test.sv       # base test
├── sim/
│   ├── files.f               # compile order
│   ├── run_xsim.sh           # Linux
│   └── run_xsim.bat          # Windows
└── docs/
    └── verification_plan.md
```

## Testbench architecture

```plaintext
 +--------------------------------- axis_env ----------------------------------+
 |                                                                             |
 |  generator --mbx--> driver --> s_if ==> [ axis_fifo DUT ] ==> m_if <-- sink |
 |                                  |            ^  bind            |   (TREADY)|
 |                                  |        axis_fifo_sva          |           |
 |                                  v                               v           |
 |                              in_monitor                     out_monitor      |
 |                                  |  mbx (expected)               |  mbx      |
 |                                  +---------> scoreboard <--------+           |
 |                                         (queue, in-order compare)           |
 +-----------------------------------------------------------------------------+
```

- **Transaction:** a whole packet (`axis_packet`): a randomized list of beats,
  length 1 to `max_pkt_len`; the last beat carries `TLAST`.
- **Mailboxes** connect generator to driver, and both monitors to the
  scoreboard. **Events** signal end of generation and each checked packet.
- **Virtual interfaces** give the classes access to the two AXI4-Stream ports.
- **Timing:** drivers change signals on the negedge; the DUT samples on the
  posedge; monitors sample through a clocking block with `#1step` input skew.

## How to run (Vivado XSim)

```bash
# Linux: source Vivado settings first, e.g. source /tools/Xilinx/Vivado/<ver>/settings64.sh
cd sim
./run_xsim.sh          # batch
./run_xsim.sh gui      # waveforms
```

```bat
:: Windows: open a shell where Vivado's settings64.bat has been called
cd sim
run_xsim.bat
```

## Status

| Area | Status |
|------|--------|
| Base synchronous FIFO RTL | Done (from the earlier project) |
| AXI4-Stream wrapper (TVALID/TREADY/TDATA/TLAST, output hold logic) | First version |
| Layered class TB (generator, driver, sink, monitors, scoreboard, env, test) | First version |
| Randomized TVALID gaps and TREADY backpressure | First version |
| SVA: handshake stability, no-X, reset | First set written |
| Scenario coverage counters (XSim does not simulate `cover property`) | First version |
| Functional coverage (covergroups, crosses, illegal_bins) | Planned |
| Directed tests (full/empty corners, reset mid-packet) | Planned |
| TKEEP support | Planned |
| Results (cycles run, coverage %, bugs found) | To be added after regression runs |

See [docs/verification_plan.md](docs/verification_plan.md) for the full plan.
