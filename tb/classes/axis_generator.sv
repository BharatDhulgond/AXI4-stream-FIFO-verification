////////////////////////////////////////////////////////////////////////////////
// File        : axis_generator.sv
// Description : Creates randomized packets and sends them to the driver
//               through a mailbox. Triggers gen_done when finished.
////////////////////////////////////////////////////////////////////////////////

class axis_generator;

    axis_cfg               cfg;
    mailbox #(axis_packet) gen2drv;
    event                  gen_done;

    function new(axis_cfg cfg, mailbox #(axis_packet) gen2drv);
        this.cfg     = cfg;
        this.gen2drv = gen2drv;
    endfunction

    task run();
        axis_packet pkt;
        repeat (cfg.num_packets) begin
            pkt         = new();
            pkt.max_len = cfg.max_pkt_len;
            if (!pkt.randomize())
                $fatal(1, "[GEN] packet randomization failed");
            gen2drv.put(pkt);
        end
        -> gen_done;
    endtask

endclass
