# The hero image

`schematic.png` and `waveforms.png` are screenshots of rigeda: the switched capacitor biquad `biquad_tran`
(switchcap/test/biquad) after Tools > Switched capacitor simulation, and the waveform viewer zoomed to three
periods of the 40 kHz input: the output v(N5) and v(source), the smooth source added from the Lua terminal (its
value at each time point of the plot). waveforms.png is at 100% display scale, schematic.png at 200%, hence the
second scale. `../hero.png` is made from them:

```
lua tools/mirror.lua images/hero.png images/hero-src/schematic.png images/hero-src/waveforms.png 2400 1.31
```
