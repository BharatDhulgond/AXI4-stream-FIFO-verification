////////////////////////////////////////////////////////////////////////////////
// File        : axis_sink.sv
// Description : Drives TREADY on the DUT master port to create random
//               backpressure (TREADY low for ready_low_pct % of cycles).
////////////////////////////////////////////////////////////////////////////////

class axis_sink;

    virtual axis_if #(.DATA_W(DATA_W)) vif;
    axis_cfg                  cfg;

    function new(virtual axis_if #(.DATA_W(DATA_W)) vif, axis_cfg cfg);
        this.vif = vif;
        this.cfg = cfg;
    endfunction

    task init();
        vif.tready <= 1'b0;
    endtask

    task run();
        forever begin
            @(negedge vif.aclk);
            vif.tready <= ($urandom_range(99) >= cfg.ready_low_pct);
        end
    endtask

endclass
