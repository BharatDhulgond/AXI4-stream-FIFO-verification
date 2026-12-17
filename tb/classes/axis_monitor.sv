////////////////////////////////////////////////////////////////////////////////
// File        : axis_monitor.sv
// Description : Passive AXI4-Stream monitor. Collects every accepted beat
//               (TVALID && TREADY at a posedge), groups beats into packets
//               using TLAST and sends each packet to the scoreboard through
//               a mailbox. The same class is used on the input and output
//               side of the DUT.
////////////////////////////////////////////////////////////////////////////////

class axis_monitor;

    string                    name;
    virtual axis_if #(.DATA_W(DATA_W)) vif;
    mailbox #(axis_packet)    mon2scb;
    int unsigned              beats = 0;
    int unsigned              pkts  = 0;

    function new(string name, virtual axis_if #(.DATA_W(DATA_W)) vif,
                 mailbox #(axis_packet) mon2scb);
        this.name    = name;
        this.vif     = vif;
        this.mon2scb = mon2scb;
    endfunction

    task run();
        bit [DATA_W-1:0] beat_q[$];
        axis_packet      pkt;
        forever begin
            @(vif.mon_cb);
            if (vif.mon_cb.aresetn !== 1'b1) begin
                beat_q.delete();           // drop partial packet on reset
                continue;
            end
            if (vif.mon_cb.tvalid && vif.mon_cb.tready) begin
                beat_q.push_back(vif.mon_cb.tdata);
                beats++;
                if (vif.mon_cb.tlast) begin
                    pkt      = new();
                    pkt.data = new[beat_q.size()];
                    foreach (beat_q[i]) pkt.data[i] = beat_q[i];
                    beat_q.delete();
                    pkts++;
                    mon2scb.put(pkt);
                end
            end
            // TODO: sample functional coverage here (axis_coverage)
        end
    endtask

endclass
