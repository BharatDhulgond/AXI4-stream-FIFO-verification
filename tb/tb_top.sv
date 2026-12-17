////////////////////////////////////////////////////////////////////////////////
// File        : tb_top.sv
// Description : Top-level testbench. Clock/reset, two AXI4-Stream interfaces,
//               DUT, SVA bind, and the class-based test.
////////////////////////////////////////////////////////////////////////////////
`timescale 1ns/1ps

module tb_top;

    import axis_tb_pkg::*;

    // ---------------------------------------------------------- clock/reset
    bit   aclk = 1'b0;
    logic aresetn;
    always #5 aclk = ~aclk;               // 10 ns period (100 MHz)

    // ------------------------------------------------------------ interfaces
    axis_if #(.DATA_W(DATA_W)) s_if (aclk, aresetn);   // into DUT
    axis_if #(.DATA_W(DATA_W)) m_if (aclk, aresetn);   // out of DUT

    // ------------------------------------------------------------------ DUT
    axis_fifo #(
        .DATA_W (DATA_W),
        .DEPTH  (DEPTH)
    ) dut (
        .aclk          (aclk),
        .aresetn       (aresetn),
        .s_axis_tvalid (s_if.tvalid),
        .s_axis_tready (s_if.tready),
        .s_axis_tdata  (s_if.tdata),
        .s_axis_tlast  (s_if.tlast),
        .m_axis_tvalid (m_if.tvalid),
        .m_axis_tready (m_if.tready),
        .m_axis_tdata  (m_if.tdata),
        .m_axis_tlast  (m_if.tlast)
    );

    // ---------------------------------------------------- bind assertions
    bind axis_fifo axis_fifo_sva #(
        .DATA_W (DATA_W),
        .DEPTH  (DEPTH)
    ) u_sva (
        .aclk          (aclk),
        .aresetn       (aresetn),
        .s_axis_tvalid (s_axis_tvalid),
        .s_axis_tready (s_axis_tready),
        .s_axis_tdata  (s_axis_tdata),
        .s_axis_tlast  (s_axis_tlast),
        .m_axis_tvalid (m_axis_tvalid),
        .m_axis_tready (m_axis_tready),
        .m_axis_tdata  (m_axis_tdata),
        .m_axis_tlast  (m_axis_tlast)
    );

    // ----------------------------------------------------------------- test
    axis_test test;

    initial begin
        $display("==================================================");
        $display("  AXI4-Stream FIFO Verification");
        $display("==================================================");
        test    = new(s_if, m_if);
        aresetn = 1'b0;
        test.env.init();
        repeat (3) @(negedge aclk);
        aresetn = 1'b1;
        test.run();
        $finish;
    end

    // safety net in case something hangs
    initial begin
        #2ms;
        $fatal(1, "[TOP] simulation timeout");
    end

endmodule
