#!/usr/bin/env bash
# Compile, elaborate and run the testbench with Vivado XSim.
# Usage (from the sim/ folder, with Vivado settings sourced):
#   ./run_xsim.sh          # batch run
#   ./run_xsim.sh gui      # open the waveform GUI
set -e
cd "$(dirname "$0")"

xvlog -sv -i ../tb -f files.f -log xvlog.log
xelab tb_top -debug typical -s axis_fifo_sim -log xelab.log
if [ "$1" == "gui" ]; then
    xsim axis_fifo_sim -gui -log xsim.log
else
    xsim axis_fifo_sim -runall -log xsim.log
fi
