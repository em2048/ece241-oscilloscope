# ece241-oscilloscope
 
Watch the project demo [here](https://drive.google.com/file/d/1pR5l3sMhE6vfJcMB8xiCqkKCCqFwDy9x/view?usp=sharing).
 
A two-mode digital oscilloscope built on the DE1-SoC board. It reads a signal through the on-board LTC2308 ADC, draws it on a 640 x 480 VGA monitor, and shows measurements on the HEX displays.
 
- DC mode (roll): a continuously scrolling graph, for slow or steady signals.
- AC mode (trigger): a stable, triggered waveform on a grid, with Vpp and frequency readings.
## 1. Setup
 
Program the board, then press KEY[0] once to reset.
 
| Input limits | Value |
|---|---|
| AC mode input | 0 to 20 V (up to 20 Vpp) |
| DC mode input | 0 to 4 V |
| Negative voltages | The front end clamps the bottom of the waveform to ground |
 
## 2. Controls
 
| Input | Mode | Function |
|---|---|---|
| KEY[0] | Both | Reset (press) |
| SW[0] | Both | Mode: up = DC, down = AC |
| SW[1] | Both | 50 Hz test signal on GPIO_0[0]: down = square, up = sine |
| SW[4:3] | AC | Manual trigger level (only when SW[8] is up) |
| SW[6:5] | AC | Timebase (time per division) |
| SW[7] | AC | HEX shows: down = Vpp, up = frequency |
| SW[8] | AC | Trigger: down = auto, up = manual |
| SW[9] | AC | Freeze: up = hold the current display |
 
| Output | Meaning |
|---|---|
| LEDR[0] | On = DC mode |
| LEDR[1] | AC: on = last capture triggered, off = it timed out |
| LEDR[9] | AC: on = frozen |
| HEX4 to HEX0 | Reading (see each mode below) |
| VGA | Waveform display |
 
## 3. DC mode (roll mode)
 
Turn SW[0] up. LEDR[0] lights.
 
- The screen shows a scrolling graph of the input over the last ~5.6 seconds.
- Gridlines and labels mark 1, 2, 3 and 4 V.
- HEX3 to HEX0 show the raw ADC reading in decimal (0000 to 4095), updated about 6 times per second.
- Best for signals from DC up to about 10 Hz.
- All other switches except SW[1] and KEY[0] are ignored.
## 4. AC mode (trigger mode)
 
Turn SW[0] down. LEDR[0] turns off.
 
The scope captures one screen of the signal at a time, lined up so a rising edge always sits in the centre of the screen. This makes repeating waveforms appear still.
 
### Display
 
- 12 x 8 dotted grid inside a white border; the waveform is drawn in green.
- Vertical: 5 V per division, centred on the middle of the signal.
- Horizontal: set by SW[6:5]. The trigger point is on the centre vertical line.
### Timebase (SW[6:5])
 
| SW[6] | SW[5] | Time / division | Full screen | Good for |
|---|---|---|---|---|
| 0 | 0 | 0.5 ms | 6 ms | ~170 Hz to 10 kHz |
| 0 | 1 | 1 ms | 12 ms | ~85 Hz to 5 kHz |
| 1 | 0 | 2 ms | 24 ms | ~40 Hz to 2.5 kHz |
| 1 | 1 | 5 ms | 60 ms | ~20 Hz to 1 kHz |
 
### Trigger (SW[8], SW[4:3])
 
The scope triggers on a rising edge through the trigger level.
 
| SW[8] | SW[4:3] | Trigger level |
|---|---|---|
| 0 | (ignored) | Auto: middle of the signal |
| 1 | 00 | 3 V |
| 1 | 01 | 6 V |
| 1 | 10 | 9 V |
| 1 | 11 | 12 V |
 
- A manual level must be between the signal's lowest and highest voltage, or nothing will trigger.
- Changing the manual level slides the waveform left or right: the point where the signal crosses the level is always placed at the centre line.
- If no trigger arrives within 50 ms, the scope captures anyway (LEDR[1] turns off) so the display keeps updating.
### Measurements (SW[7])
 
| SW[7] | HEX4 to HEX0 show | Example |
|---|---|---|
| Down | Peak-to-peak voltage in mV | 15000 = 15 V |
| Up | Frequency in Hz | 01000 = 1 kHz |
 
- Vpp updates with every capture.
- Frequency updates once per second, and restarts its count whenever you change the trigger switches.
### Freeze (SW[9])
 
- Up: holds the current waveform, Vpp and frequency on screen. LEDR[9] lights.
- Down: returns to live updates.
## 5. Quick start (AC mode)
 
1. SW[0] down (AC mode), SW[8] down (auto trigger), SW[9] down (running).
2. Apply a repeating signal between 0 and 20 V, ideally 20 Hz to 10 kHz.
3. Adjust SW[6:5] until a few cycles fill the screen.
4. Flip SW[7] to switch between Vpp and frequency.
5. Flip SW[9] up to freeze the display for a closer look.
## 6. Built-in test signal (SW[1])
 
A 50 Hz test signal (0 to 3.3 V) is output on GPIO_0[0]:
 
- SW[1] down: square wave
- SW[1] up: sine wave (PWM, needs an RC low-pass filter on the pin)
At 50 Hz it is meant for AC mode. Use 5 ms/div (SW[6:5] = 11) to see 3 cycles, or 2 ms/div (SW[6:5] = 10) to see just over 1. The pin connects straight to the ADC, skipping the divide-by-5 front end, so the scope shows it 5 times larger: about 3 divisions tall, and Vpp reads about 16250 (the real signal is 3.3 V). It is too fast for DC mode, which only samples 100 times per second, so it will not show correctly there.
 
## 7. Specifications
 
| | DC mode | AC mode |
|---|---|---|
| Input range | 0 to 4 V | 0 to 20 V |
| Vertical scale | 1 V gridlines | 5 V/div |
| Time window | ~5.6 s, scrolling | 6 to 60 ms (0.5 to 5 ms/div) |
| Frequency range | DC to ~10 Hz | ~20 Hz to 10 kHz |
| Readout | ADC code 0000 to 4095 | Vpp (mV) or frequency (Hz) |
| Display | 640 x 480 VGA | 640 x 480 VGA, 12 x 8 grid |
| ADC | LTC2308, 12-bit | LTC2308, 12-bit |
 
