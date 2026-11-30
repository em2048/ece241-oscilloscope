onerror {resume}
quietly WaveActivateNextPane {} 0
add wave -noupdate -label CLOCK_50 -radix binary /testbench/CLOCK_50
add wave -noupdate -label resetn -radix binary /testbench/resetn
add wave -noupdate -divider col_tick
add wave -noupdate -label tb -radix unsigned /testbench/tb
add wave -noupdate -label acc -radix unsigned -format Analog-Step -height 60 -max 50000.0 -min 0.0 /testbench/U1/acc
add wave -noupdate -label tick -radix binary /testbench/tick
add wave -noupdate -divider trig_level
add wave -noupdate -label manual -radix binary /testbench/manual
add wave -noupdate -label sel -radix unsigned /testbench/sel
add wave -noupdate -label level -radix unsigned -format Analog-Step -height 100 -max 3100.0 -min 0.0 /testbench/level
add wave -noupdate -divider edge_detect
add wave -noupdate -label ch0 -radix unsigned -format Analog-Step -height 100 -max 3100.0 -min 0.0 /testbench/ch0
add wave -noupdate -label above -radix binary /testbench/U3/above
add wave -noupdate -label below -radix binary /testbench/U3/below
add wave -noupdate -label high -radix binary /testbench/U3/high
add wave -noupdate -label crossing -radix binary /testbench/crossing
TreeUpdate [SetDefaultTree]
WaveRestoreCursors {{Cursor 1} {0 ps} 0}
quietly wave cursor active 1
configure wave -namecolwidth 100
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
WaveRestoreZoom {0 ps} {6 ms}
