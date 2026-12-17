////////////////////////////////////////////////////////////////////////////////
// File        : axis_env.sv
// Description : Environment. Builds and connects generator, driver, sink,
//               input/output monitors and scoreboard (mailboxes), runs them
//               and waits until every generated packet has been checked.
////////////////////////////////////////////////////////////////////////////////

class axis_env;

    axis_cfg                  cfg;
    virtual axis_if #(.DATA_W(DATA_W)) s_vif;   // DUT slave port  (TB drives data)
    virtual axis_if #(.DATA_W(DATA_W)) m_vif;   // DUT master port (TB drives ready)

    mailbox #(axis_packet) gen2drv, in2scb, out2scb;

    axis_generator  gen;
    axis_driver     drv;
    axis_sink       sink;
    axis_monitor    in_mon, out_mon;
    axis_scoreboard scb;

    function new(axis_cfg cfg, virtual axis_if #(.DATA_W(DATA_W)) s_vif,
                 virtual axis_if #(.DATA_W(DATA_W)) m_vif);
        this.cfg   = cfg;
        this.s_vif = s_vif;
        this.m_vif = m_vif;
        gen2drv = new();
        in2scb  = new();
        out2scb = new();
        gen     = new(cfg, gen2drv);
        drv     = new(s_vif, cfg, gen2drv);
        sink    = new(m_vif, cfg);
        in_mon  = new("IN_MON",  s_vif, in2scb);
        out_mon = new("OUT_MON", m_vif, out2scb);
        scb     = new(in2scb, out2scb);
    endfunction

    task init();
        drv.init();
        sink.init();
    endtask

    task run();
        fork
            gen.run();
            drv.run();
            sink.run();
            in_mon.run();
            out_mon.run();
            scb.run();
        join_none

        // done when every generated packet has been checked
        @(gen.gen_done);
        while (scb.match_count + scb.error_count < cfg.num_packets)
            @(scb.pkt_checked);
    endtask

endclass
