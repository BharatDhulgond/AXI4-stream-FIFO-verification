////////////////////////////////////////////////////////////////////////////////
// File        : axis_fifo.sv
// Description : AXI4-Stream FIFO. Wraps the parameterized synchronous FIFO
//               (rtl/FIFO.sv) with AXI4-Stream slave and master ports.
//
//  Slave side  (S_AXIS) : TVALID / TREADY / TDATA / TLAST
//  Master side (M_AXIS) : TVALID / TREADY / TDATA / TLAST
//
//  Storage
//   - TLAST is stored next to TDATA, so each FIFO word is {TLAST, TDATA}.
//
//  Write side
//   - S_AXIS_TREADY = !full. A beat is written when TVALID && TREADY.
//
//  Read side (output hold logic)
//   - The base FIFO has a REGISTERED read output: data_out updates one clock
//     after rd_en, and it holds its value when no read happens.
//   - data_out is therefore used directly as the output register, with a
//     valid flag (out_valid) next to it.
//   - A new word is popped only when the output register is free
//     (!out_valid) or is being consumed this cycle (M_AXIS_TREADY).
//     So while M_AXIS_TVALID=1 and M_AXIS_TREADY=0, no read happens and
//     TDATA/TLAST stay stable, as AXI4-Stream requires.
//   - Full throughput (1 beat/clock) when TREADY stays high.
//   - Storage capacity is DEPTH words in the FIFO + 1 in the output register.
//
//  Reset: active-low ARESETn (asynchronous, inherited from the base FIFO).
//
//  Planned: TKEEP (stored like TLAST).
////////////////////////////////////////////////////////////////////////////////
`timescale 1ns/1ps

module axis_fifo #(
    parameter int DATA_W = 32,
    parameter int DEPTH  = 8          // must be >= 2
) (
    input  logic              aclk,
    input  logic              aresetn,

    // AXI4-Stream slave (input)
    input  logic              s_axis_tvalid,
    output logic              s_axis_tready,
    input  logic [DATA_W-1:0] s_axis_tdata,
    input  logic              s_axis_tlast,

    // AXI4-Stream master (output)
    output logic              m_axis_tvalid,
    input  logic              m_axis_tready,
    output logic [DATA_W-1:0] m_axis_tdata,
    output logic              m_axis_tlast
);

    localparam int WORD_W = DATA_W + 1;   // {tlast, tdata}

    logic              wr_en, rd_en;
    logic [WORD_W-1:0] din, dout;
    logic              full, empty;
    logic              out_valid;

    // ------------------------------------------------------------ write side
    assign s_axis_tready = !full;
    assign wr_en         = s_axis_tvalid && s_axis_tready;
    assign din           = {s_axis_tlast, s_axis_tdata};

    // ------------------------------------------------------------- read side
    // Pop when there is data and the output register is free or draining.
    assign rd_en = !empty && (!out_valid || m_axis_tready);

    always_ff @(posedge aclk or negedge aresetn) begin
        if (!aresetn)
            out_valid <= 1'b0;
        else if (rd_en)
            out_valid <= 1'b1;            // new word lands in data_out
        else if (m_axis_tready)
            out_valid <= 1'b0;            // word consumed, nothing behind it
    end

    assign m_axis_tvalid = out_valid;
    assign m_axis_tdata  = dout[DATA_W-1:0];
    assign m_axis_tlast  = dout[DATA_W];

    // ------------------------------------------------------------- base FIFO
    FIFO #(
        .FIFO_WIDTH (WORD_W),
        .FIFO_DEPTH (DEPTH)
    ) u_fifo (
        .clk         (aclk),
        .rst_n       (aresetn),
        .wr_en       (wr_en),
        .rd_en       (rd_en),
        .data_in     (din),
        .data_out    (dout),
        .wr_ack      (),
        .overflow    (),
        .underflow   (),
        .full        (full),
        .empty       (empty),
        .almostfull  (),
        .almostempty ()
    );

endmodule
