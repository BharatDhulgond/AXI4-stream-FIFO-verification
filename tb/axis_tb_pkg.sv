////////////////////////////////////////////////////////////////////////////////
// File        : axis_tb_pkg.sv
// Description : Testbench package. Pulls in every class (no UVM).
////////////////////////////////////////////////////////////////////////////////
`timescale 1ns/1ps

package axis_tb_pkg;

    `include "classes/axis_cfg.sv"
    `include "classes/axis_packet.sv"
    `include "classes/axis_generator.sv"
    `include "classes/axis_driver.sv"
    `include "classes/axis_sink.sv"
    `include "classes/axis_monitor.sv"
    `include "classes/axis_scoreboard.sv"
    `include "classes/axis_env.sv"
    `include "classes/axis_test.sv"

endpackage
