# Verification plan: AXI4-Stream FIFO

Status legend: **Planned**, **In progress**, **Done**.

## 1. Features to verify

| ID | Feature | Check method | Status |
|----|---------|--------------|--------|
| F1 | Every accepted input beat comes out once, in order | Scoreboard (queue) | In progress |
| F2 | Packet boundaries: TLAST comes out on the same beat it went in | Scoreboard (packet compare) | In progress |
| F3 | `S_AXIS_TREADY` low when full, no beat lost or duplicated | Scoreboard + SVA | In progress |
| F4 | `M_AXIS_TVALID` stays high until `TREADY` | SVA `m_valid_stable_a` | In progress |
| F5 | `M_AXIS_TDATA`/`TLAST` stable while stalled | SVA `m_data_stable_a` | In progress |
| F6 | No X on `M_AXIS` while `TVALID` is high | SVA `m_no_x_a` | In progress |
| F7 | `M_AXIS_TVALID` low in reset; FIFO empty after reset | SVA + directed test | Planned |
| F8 | Full throughput (1 beat/clock) with `TREADY` held high | Directed test + cover | Planned |
| F9 | Reset in the middle of a packet | Directed test | Planned |
| F10 | TKEEP passed through with its beat | Scoreboard + SVA | Planned |

## 2. Stimulus

| Scenario | Knobs (`axis_cfg`) | Status |
|----------|--------------------|--------|
| Random packets, mixed lengths incl. single-beat | `max_pkt_len`, length `dist` | In progress |
| Random source gaps | `valid_gap_pct` | In progress |
| Random sink backpressure | `ready_low_pct` | In progress |
| Heavy backpressure (fill to full) | `ready_low_pct = 90` | Planned |
| No backpressure (drain path, throughput) | `ready_low_pct = 0` | Planned |
| Directed: fill to full with `TREADY=0`, then drain | directed test | Planned |
| Directed: reset mid-packet | directed test | Planned |

## 3. Assertions (SVA, `tb/axis_fifo_sva.sv`)

| Assertion | Description | Status |
|-----------|-------------|--------|
| `m_valid_stable_a` | TVALID held until handshake | Written |
| `m_data_stable_a` | TDATA/TLAST held while stalled | Written |
| `m_no_x_a` | No X on output while valid | Written |
| `m_valid_reset_a` | TVALID low in reset | Written |
| `s_valid_stable_a`, `s_data_stable_a` | Input-side protocol (checks the TB driver) | Written |
| Full/empty vs TREADY/TVALID, internal count range | DUT internals | Planned |

Scenario coverage (counters in `axis_fifo_sva.sv`, printed at the end of
the run, since Vivado XSim ignores `cover property`): input backpressure,
output backpressure, 3+ cycle stall then accept, TLAST beat, 4 back-to-back
beats. A count of 0 is flagged as a cover hole.

## 4. Functional coverage (planned)

- Coverpoints: packet length bins (1, 2-4, 5-15, max), FIFO fill level
  (empty, mid, almost full, full), stall length on the output.
- Crosses: `TVALID x TREADY` on both ports, fill level x handshake.
- `illegal_bins`: output handshake while the FIFO and output register are
  empty, input accepted while full.

## 5. Completion criteria

- All tests pass with 0 scoreboard errors and 0 assertion failures.
- 100% of the coverage bins above hit (or each hole explained).
- Bugs found during the work are logged here with their fix.

## 6. Bug log

| # | Found by | Description | Fix |
|---|----------|-------------|-----|
| - | - | (to be filled in) | - |
