////////////////////////////////////////////////////////////////////////////////
// File        : axis_cfg.sv
// Description : Shared parameters and test knobs.
////////////////////////////////////////////////////////////////////////////////

// Keep in sync with tb_top
parameter int DATA_W = 32;
parameter int DEPTH  = 8;

class axis_cfg;
    int unsigned num_packets   = 200;  // packets sent by the generator
    int unsigned max_pkt_len   = 16;   // beats per packet: 1 .. max_pkt_len
    int unsigned valid_gap_pct = 30;   // % of cycles the source idles (TVALID=0)
    int unsigned ready_low_pct = 30;   // % of cycles the sink stalls (TREADY=0)
endclass
