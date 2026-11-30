# stop any simulation that is currently running
quit -sim

# create the default "work" library
vlib work;

# compile the Verilog source code in the src folder
vlog ../../src/col_tick.v ../../src/trig_level.v ../../src/edge_detect.v ../../src/sample_ram.v ../../src/capture.v ../../src/vpp_calc.v ../../src/freq_counter.v
# compile the Verilog code of the testbench
vlog *.v
# start the Simulator, including some libraries that may be needed
vsim work.testbench -Lf 220model -Lf altera_mf_ver -Lf verilog
# show waveforms specified in wave.do
do wave.do
# advance the simulation the desired amount of time
run 40 ms
