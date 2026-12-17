////////////////////////////////////////////////////////////////////////////////
// File        : axis_if.sv
// Description : AXI4-Stream interface used by the class-based testbench.
//               One instance for the input (S_AXIS) side and one for the
//               output (M_AXIS) side of the DUT.
//
//  Timing scheme (race-free, same idea as the base FIFO testbench):
//   - Drivers change signals on the NEGEDGE of aclk.
//   - The DUT samples on the POSEDGE.
//   - Monitors sample through mon_cb @(posedge aclk) with #1step input skew,
//     i.e. the values just before the edge, which is when the handshake
//     (TVALID && TREADY) is decided.
////////////////////////////////////////////////////////////////////////////////
`timescale 1ns/1ps

interface axis_if #(
    parameter int DATA_W = 32
) (
    input logic aclk,
    input logic aresetn
);

    logic              tvalid;
    logic              tready;
    logic [DATA_W-1:0] tdata;
    logic              tlast;

    clocking mon_cb @(posedge aclk);
        default input #1step;
        input aresetn, tvalid, tready, tdata, tlast;
    endclocking

endinterface
