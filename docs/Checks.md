# Checks

**BL2 > Run the numerical checks** compares the procedures with known answers. It does not change the loaded data. The history window names each check that fails. There are 43 checks with known answers, and 155 when the finished example is loaded.

- Pulses with a single high sample at the start, in the middle and at the end of the waveform
- A Gaussian without noise, which must come back with its height, center, width and baseline
- A preamp step with an exponential decay, a step of twice the height, and two steps 30 µs apart
- The Poisson correction, quantiles, the probability of chi squared, a weighted average
- A straight line fit with known slope and errors, and the lifetime that follows from it
- All 2,049 sample positions converted to µs and time bins and back
- Windows that overlap or leave the waveform, which must be refused

For the loaded data the checks add up every count in more than one way. The classes must add up to the number of records, the runs to the series, the event weights and the bands to the two totals, and the alphas and tritons to their sum.

## Numbers of the example

These values belong to the finished example with the standard settings and Poisson counting.

| Series | Electrodes | Protons, Poisson counting | Protons, direct counting | Alphas + tritons |
| --- | ---: | ---: | ---: | ---: |
| 9101 | 3 | 19,329 ± 143 | 19,288 ± 142 | 14,118,175 ± 3,780 |
| 9102 | 4 | 24,362 ± 161 | 24,353 ± 160 | 14,146,790 ± 3,784 |
| 9103 | 5 | 29,270 ± 177 | 29,224 ± 175 | 14,175,694 ± 3,788 |
| 9104 | 6 | 34,693 ± 193 | 34,624 ± 191 | 14,145,423 ± 3,784 |
| 9105 | 7 | 39,274 ± 206 | 39,255 ± 204 | 14,130,888 ± 3,782 |
| 9106 | 8 | 44,413 ± 219 | 44,392 ± 217 | 14,138,191 ± 3,783 |
| 9107 | 9 | 49,463 ± 232 | 49,467 ± 230 | 14,173,897 ± 3,787 |

| Method | Lifetime, Poisson counting (s) | Lifetime, direct counting (s) |
| --- | ---: | ---: |
| Spec amp maximum | 888.4 ± 6.8 | 887.8 ± 6.7 |
| Gaussian fit | 888.3 ± 6.8 | 887.6 ± 6.7 |
| Trapezoid filter | 888.0 ± 6.8 | 887.2 ± 6.7 |

The generator used 887.7 s.

The Python version of the analysis gives the same values. If your copy of Igor does not, please tell me which series and method differ.
