////////////////////////////////////////////////////////////////////////////////
// File        : axis_driver.sv
// Description : AXI4-Stream source. Takes packets from the generator and
//               drives them beat by beat on the DUT slave port, inserting
//               random TVALID gaps. Once TVALID is high, TDATA/TLAST are
//               held until the beat is accepted (TREADY), per AXI4-Stream.
////////////////////////////////////////////////////////////////////////////////

class axis_driver;

    virtual axis_if vif;
    axis_cfg                  cfg;
    mailbox #(axis_packet)    gen2drv;
    int unsigned              pkts_sent = 0;

    function new(virtual axis_if vif, axis_cfg cfg,
                 mailbox #(axis_packet) gen2drv);
        this.vif     = vif;
        this.cfg     = cfg;
        this.gen2drv = gen2drv;
    endfunction

    task init();
        vif.tvalid <= 1'b0;
        vif.tdata  <= '0;
        vif.tlast  <= 1'b0;
    endtask

    task run();
        axis_packet pkt;
        forever begin
            gen2drv.get(pkt);
            drive_packet(pkt);
            pkts_sent++;
            // go idle if nothing is queued, else next packet is back-to-back
            if (gen2drv.num() == 0) begin
                @(negedge vif.aclk);
                vif.tvalid <= 1'b0;
                vif.tlast  <= 1'b0;
            end
        end
    endtask

    task drive_packet(axis_packet pkt);
        int unsigned len = pkt.data.size();
        for (int unsigned i = 0; i < len; i++) begin
            // random idle cycles before the beat (source-side throttling)
            while ($urandom_range(99) < cfg.valid_gap_pct) begin
                @(negedge vif.aclk);
                vif.tvalid <= 1'b0;
            end
            @(negedge vif.aclk);
            vif.tvalid <= 1'b1;
            vif.tdata  <= pkt.data[i];
            vif.tlast  <= (i == len - 1);
            // hold the beat until it is accepted at a posedge
            @(posedge vif.aclk);
            while (!(vif.tvalid && vif.tready))
                @(posedge vif.aclk);
        end
    endtask

endclass
