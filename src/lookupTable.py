import math

lines = []
for i in range(64):
    val = round(128 + 127 * math.sin(2 * math.pi * i / 64))
    lines.append(f"sine_lut[{i}] = 8'd{val};")

# Print 4 assignments per line, matching the style in the code
for row in range(0, 64, 4):
    print("\t" + " ".join(lines[row:row+4]))
