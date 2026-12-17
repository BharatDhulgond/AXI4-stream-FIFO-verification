////////////////////////////////////////////////////////////////////////////////
// File        : axis_fifo_sva.sv
// Description : SVA for the AXI4-Stream FIFO, attached with `bind`
//               (see tb_top.sv) so the RTL stays clean.
//
//  Coverage of handshake scenarios:
//   Vivado XSim does not simulate `cover property` (it ignores them with
//   warning XSIM 43-4127), so each scenario is counted with a clocked
//   counter instead and printed in a final report. A scenario with a count
//   of 0 is reported as a COVER HOLE.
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

    // =========================================================================
    // Master (output) side: DUT obligations
    // =========================================================================

    // Once TVALID is high it stays high until the beat is accepted
    property m_valid_stable_p;
        @(posedge aclk) disable iff (!aresetn)
            (m_axis_tvalid && !m_axis_tready) |=> m_axis_tvalid;
    endproperty

    // TDATA/TLAST must not change while the beat is stalled
    property m_data_stable_p;
        @(posedge aclk) disable iff (!aresetn)
            (m_axis_tvalid && !m_axis_tready) |=> ($stable(m_axis_tdata) && $stable(m_axis_tlast));
    endproperty

    // No X on the master port while TVALID is high
    property m_no_x_p;
        @(posedge aclk) disable iff (!aresetn)
            m_axis_tvalid |-> !$isunknown({m_axis_tdata, m_axis_tlast});
    endproperty

    // TVALID low during reset (no disable iff on purpose)
    property m_valid_reset_p;
        @(posedge aclk) !aresetn |-> !m_axis_tvalid;
    endproperty

    // =========================================================================
    // Slave (input) side: protocol rules the TB driver must follow
    // =========================================================================
    property s_valid_stable_p;
        @(posedge aclk) disable iff (!aresetn)
            (s_axis_tvalid && !s_axis_tready) |=> s_axis_tvalid;
    endproperty

    property s_data_stable_p;
        @(posedge aclk) disable iff (!aresetn)
            (s_axis_tvalid && !s_axis_tready) |=> ($stable(s_axis_tdata) && $stable(s_axis_tlast));
    endproperty

    m_valid_stable_a : assert property (m_valid_stable_p)
        else $error("[SVA] M_AXIS_TVALID dropped before TREADY");
    m_data_stable_a  : assert property (m_data_stable_p)
        else $error("[SVA] M_AXIS_TDATA/TLAST changed while stalled");
    m_no_x_a         : assert property (m_no_x_p)
        else $error("[SVA] X on M_AXIS while TVALID=1");
    m_valid_reset_a  : assert property (m_valid_reset_p)
        else $error("[SVA] M_AXIS_TVALID high in reset");
    s_valid_stable_a : assert property (s_valid_stable_p)
        else $error("[SVA] S_AXIS_TVALID dropped before TREADY (TB bug)");
    s_data_stable_a  : assert property (s_data_stable_p)
        else $error("[SVA] S_AXIS_TDATA/TLAST changed while stalled (TB bug)");

    // =========================================================================
    // Scenario coverage (counters, XSim-friendly replacement for cover property)
    // =========================================================================
    int unsigned s_backpressure_cnt = 0;  // input stalled: FIFO full
    int unsigned m_backpressure_cnt = 0;  // output stalled by the sink
    int unsigned m_stall_3_cnt      = 0;  // output stalled 3+ cycles, then accepted
    int unsigned m_last_cnt         = 0;  // TLAST beat accepted on the output
    int unsigned back_to_back_cnt   = 0;  // 4 output beats in 4 consecutive cycles
    int unsigned stall_run          = 0;
    int unsigned xfer_run           = 0;

    always @(posedge aclk) begin
        if (!aresetn) begin
            stall_run <= 0;
            xfer_run  <= 0;
        end
        else begin
            if (s_axis_tvalid && !s_axis_tready) s_backpressure_cnt <= s_backpressure_cnt + 1;
            if (m_axis_tvalid && !m_axis_tready) m_backpressure_cnt <= m_backpressure_cnt + 1;
            if (m_axis_tvalid && m_axis_tready && m_axis_tlast) m_last_cnt <= m_last_cnt + 1;

            // consecutive stall cycles, then the beat is accepted
            if (m_axis_tvalid && !m_axis_tready)
                stall_run <= stall_run + 1;
            else begin
                if (m_axis_tvalid && m_axis_tready && stall_run >= 3)
                    m_stall_3_cnt <= m_stall_3_cnt + 1;
                stall_run <= 0;
            end

            // consecutive transfer cycles
            if (m_axis_tvalid && m_axis_tready) begin
                xfer_run <= xfer_run + 1;
                if (xfer_run + 1 >= 4) back_to_back_cnt <= back_to_back_cnt + 1;
            end
            else
                xfer_run <= 0;
        end
    end

    function automatic void show(string name, int unsigned cnt);
        if (cnt == 0) $display("  %-16s : %0d   <-- COVER HOLE", name, cnt);
        else          $display("  %-16s : %0d", name, cnt);
    endfunction

    final begin
        $display("------------------ SCENARIO COVERAGE ------------------");
        show("s_backpressure", s_backpressure_cnt);
        show("m_backpressure", m_backpressure_cnt);
        show("m_stall_3",      m_stall_3_cnt);
        show("m_last",         m_last_cnt);
        show("back_to_back_4", back_to_back_cnt);
        $display("-------------------------------------------------------");
    end

    // TODO: ordering/latency, full/empty, TLAST passthrough, TKEEP (later)

endmodule
