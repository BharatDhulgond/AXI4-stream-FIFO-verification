@echo off
REM Compile, elaborate and run the testbench with Vivado XSim (Windows).
REM Run from the sim\ folder in a shell where Vivado's settings64.bat was called.
REM   run_xsim.bat        batch run
REM   run_xsim.bat gui    open the waveform GUI
cd /d %~dp0

call xvlog -sv -i ../tb -f files.f -log xvlog.log || exit /b 1
call xelab tb_top -debug typical -s axis_fifo_sim -log xelab.log || exit /b 1
if "%1"=="gui" (
    call xsim axis_fifo_sim -gui -log xsim.log
) else (
    call xsim axis_fifo_sim -runall -log xsim.log
)
