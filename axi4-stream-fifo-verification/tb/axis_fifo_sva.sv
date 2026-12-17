////////////////////////////////////////////////////////////////////////////////
// File        : axis_fifo_sva.sv
// Description : SVA for the AXI4-Stream FIFO, attached with `bind`
//               (see tb_top.sv) so the RTL stays clean.
//
// Status: first set of handshake rules. More planned, see docs/verification_plan.md.
////////////////////////////////////////////////////////////////////////////////
`timescale 1ns/1ps

module axis_fifo_sva #(
    parameter int DATA_W = 32,
    parameter int DEPTH  = 8
) (
    input logic              aclk,
    input logic              aresetn,
    input logic              s_axis_tvalid,
    input logic              s_axis_tready,
    input logic [DATA_W-1:0] s_axis_tdata,
    input logic              s_axis_tlast,
    input logic              m_axis_tvalid,
    input logic              m_axis_tready,
    input logic [DATA_W-1:0] m_axis_tdata,
    input logic              m_axis_tlast
);

    default clocking cb @(posedge aclk); endclocking

    // ---- master (output) side: DUT obligations ------------------------------

    // Once TVALID is high it stays high until the beat is accepted
    m_valid_stable_a : assert property (
        disable iff (!aresetn) m_axis_tvalid && !m_axis_tready |=> m_axis_tvalid)
        else $error("[SVA] M_AXIS_TVALID dropped before TREADY");

    // TDATA/TLAST must not change while the beat is stalled
    m_data_stable_a : assert property (
        disable iff (!aresetn) m_axis_tvalid && !m_axis_tready |=> $stable(m_axis_tdata) && $stable(m_axis_tlast))
        else $error("[SVA] M_AXIS_TDATA/TLAST changed while stalled");

    // No X on the master port while TVALID is high
    m_no_x_a : assert property (
        disable iff (!aresetn) m_axis_tvalid |-> !$isunknown({m_axis_tdata, m_axis_tlast}))
        else $error("[SVA] X on M_AXIS while TVALID=1");

    // TVALID low during reset (no disable iff on purpose)
    m_valid_reset_a : assert property (
        !aresetn |-> !m_axis_tvalid)
        else $error("[SVA] M_AXIS_TVALID high in reset");

    // ---- slave (input) side: environment rules (assumptions on the TB) ------

    s_valid_stable_a : assert property (
        disable iff (!aresetn) s_axis_tvalid && !s_axis_tready |=> s_axis_tvalid)
        else $error("[SVA] S_AXIS_TVALID dropped before TREADY (TB bug)");

    s_data_stable_a : assert property (
        disable iff (!aresetn) s_axis_tvalid && !s_axis_tready |=> $stable(s_axis_tdata) && $stable(s_axis_tlast))
        else $error("[SVA] S_AXIS_TDATA/TLAST changed while stalled (TB bug)");

    // ---- covers ------------------------------------------------------------

    s_backpressure_c : cover property (disable iff (!aresetn) s_axis_tvalid && !s_axis_tready);
    m_backpressure_c : cover property (disable iff (!aresetn) m_axis_tvalid && !m_axis_tready);
    m_last_c         : cover property (disable iff (!aresetn) m_axis_tvalid && m_axis_tready && m_axis_tlast);
`ifndef VERILATOR   // sequence repetition: supported by XSim, not by Verilator 5.0x
    m_stall_3_c      : cover property (disable iff (!aresetn)
                           (m_axis_tvalid && !m_axis_tready) [*3] ##1 m_axis_tready);
    back_to_back_c   : cover property (disable iff (!aresetn)
                           (m_axis_tvalid && m_axis_tready) [*4]);
`endif

    // TODO: ordering/latency, full/empty, TLAST passthrough, TKEEP (later)

endmodule
