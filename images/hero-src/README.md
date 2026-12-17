# The hero image

`schematic.png` and `waveforms.png` are screenshots of rigeda: the switched capacitor biquad `biquad_tran`
(switchcap/test/biquad) after Tools > Switched capacitor simulation, and the waveform viewer zoomed to three
periods of the 40 kHz input. `../hero.png` is made from them:

```
lua tools/mirror.lua images/hero.png images/hero-src/schematic.png images/hero-src/waveforms.png 2400 0.62
```
