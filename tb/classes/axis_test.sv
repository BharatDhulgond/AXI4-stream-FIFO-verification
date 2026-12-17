////////////////////////////////////////////////////////////////////////////////
// File        : axis_test.sv
// Description : Base test. Configures the knobs, builds the environment,
//               releases reset, runs traffic and prints the result.
//
// TODO (planned tests):
//   - directed: fill to full with TREADY=0, drain, single-beat packets
//   - backpressure sweeps (ready_low_pct 0 / 50 / 90)
//   - reset in the middle of a packet
////////////////////////////////////////////////////////////////////////////////

class axis_test;

    axis_cfg cfg;
    axis_env env;

    function new(virtual axis_if #(.DATA_W(DATA_W)) s_vif,
                 virtual axis_if #(.DATA_W(DATA_W)) m_vif);
        cfg = new();
        env = new(cfg, s_vif, m_vif);
    endfunction

    task run();
        env.run();
        env.scb.report();
        $display(" IN_MON  beats = %0d   OUT_MON beats = %0d",
                 env.in_mon.beats, env.out_mon.beats);
        if (env.scb.error_count == 0 && env.scb.exp_q.size() == 0)
            $display(" ***************  TEST PASSED  ***************");
        else
            $display(" ***************  TEST FAILED  ***************");
    endtask

endclass
