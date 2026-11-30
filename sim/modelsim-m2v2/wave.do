onerror {resume}
quietly WaveActivateNextPane {} 0
add wave -noupdate -label CLOCK_50 -radix binary /testbench/CLOCK_50
add wave -noupdate -label resetn -radix binary /testbench/resetn
add wave -noupdate -label freeze -radix binary /testbench/freeze
add wave -noupdate -divider col_tick
add wave -noupdate -label tb -radix unsigned /testbench/tb
add wave -noupdate -label acc -radix unsigned -format Analog-Step -height 60 -max 250000.0 -min 0.0 /testbench/U1/acc
add wave -noupdate -label tick -radix binary /testbench/tick
add wave -noupdate -divider trig_level
add wave -noupdate -label manual -radix binary /testbench/manual
add wave -noupdate -label sel -radix unsigned /testbench/sel
add wave -noupdate -label level -radix unsigned -format Analog-Step -height 100 -max 3100.0 -min 0.0 /testbench/level
add wave -noupdate -divider edge_detect
add wave -noupdate -label ch0 -radix unsigned -format Analog-Step -height 100 -max 3100.0 -min 0.0 /testbench/ch0
add wave -noupdate -label high -radix binary /testbench/U3/high
add wave -noupdate -label crossing -radix binary /testbench/crossing
add wave -noupdate -divider capture
add wave -noupdate -label {state (0 ARM, 1 PREFILL, 2 WAIT, 3 POST, 4 HOLD)} -radix unsigned /testbench/U4/state
add wave -noupdate -label trigd -radix binary /testbench/trigd
add wave -noupdate -label {cnt (PREFILL 0-311, POST 0-310)} -radix unsigned /testbench/U4/cnt
add wave -noupdate -label {tcount (timeout at 2499999)} -radix unsigned /testbench/U4/tcount
add wave -noupdate -label writing -radix binary /testbench/U4/writing
add wave -noupdate -label {wptr (write address)} -radix unsigned -format Analog-Step -height 40 -max 623.0 -min 0.0 /testbench/U4/wptr
add wave -noupdate -label trig_addr -radix unsigned /testbench/U4/trig_addr
add wave -noupdate -label cur_max -radix unsigned /testbench/U4/cur_max
add wave -noupdate -label cur_min -radix unsigned /testbench/U4/cur_min
add wave -noupdate -label max_l -radix unsigned /testbench/max_l
add wave -noupdate -label min_l -radix unsigned /testbench/min_l
add wave -noupdate -divider {vpp_calc and freq_counter}
add wave -noupdate -label {gate (freq window counter)} -radix unsigned -format Analog-Step -height 40 -max 50000000.0 -min 49000000.0 /testbench/U6/gate
add wave -noupdate -label {edges (crossings this window)} -radix unsigned /testbench/U6/edges
add wave -noupdate -label {SW7 (1 = freq, 0 = Vpp)} -radix binary /testbench/SW7
add wave -noupdate -label value -radix unsigned /testbench/value
TreeUpdate [SetDefaultTree]
WaveRestoreCursors {{Cursor 1} {0 ps} 0}
quietly wave cursor active 1
configure wave -namecolwidth 150
configure wave -valuecolwidth 60
configure wave -justifyvalue left
configure wave -signalnamewidth 0
configure wave -snapdistance 10
configure wave -datasetprefix 0
configure wave -rowmargin 4
configure wave -childrowmargin 2
configure wave -gridoffset 0
configure wave -gridperiod 1
configure wave -griddelta 40
configure wave -timeline 0
configure wave -timelineunits ms
update
WaveRestoreZoom {0 ps} {30 ms}
