# Methods

The equations follow chapter 6 of my dissertation and version 0.4 of the BL2 standard analysis.

## Energy and time of a proton

### Spec amp maximum

The largest sample of the spec amp waveform gives the arrival time. The proton energy is its height above the average of the waveform. The average leaves out every sample closer than 360 samples to the maximum, because the pulse itself would raise it.

### Gaussian fit

A single Gaussian on a flat baseline is fitted to the same waveform:

```text
y = y0 + A exp(−((x − x0) / w)²)
```

`A` is the energy and `x0` the time. The width `w` is √2 times the usual σ. The fit uses all 2,048 samples. It can also use only the samples around the peak. The errors come from the scatter of the samples about the curve. The starting point is the maximum of the waveform. The fit is Igor's own `CurveFit gauss`, and all cores of the computer work on different events.

A fit that does not converge stays in the table as an event without a result. The Deep count page shows how many there are.

### Trapezoid filter

This method uses the preamp waveform. Each proton makes a step that decays with a time constant of about 70 µs. The recursive filter of Jordanov and Knoll turns the step into a trapezoid:

```text
d[i] = v[i] − v[i−k] − v[i−k−m] + v[i−2k−m]
p[i] = p[i−1] + d[i]
s[i] = s[i−1] + p[i] + M d[i]
z[i] = s[i] / (M k)
```

Here `v` is the waveform without its baseline, `k` the rise time, `m` the flat top and `M` the decay time, all in samples. The baseline is the average of samples 50 to 399, before the protons arrive. The division by `M k` makes the height of the flat top close to the height of the step.

I use two filters. The long one has `k` = 140 and `m` = 80 and gives the energy. The panel goes down from its maximum to 70 % on both sides and reads the energy halfway between the two crossings. The short one has `k` = 60 and no flat top and gives the time. A step at sample `n` puts its maximum at `n + k − 1`, so the panel subtracts `k − 1 + m/2` to get the start of the step.

The recursion starts at the first sample of the record. If it starts at the second one, `d[0]` is lost and the output drifts slowly through the whole record.

A pulse close to the end of the record has no second crossing. Its energy is then the largest value of the filter, and the wave `trap_complete` is 0.

## Energy scale

The 59.54 keV line of Am-241 sits at `x0` millivolts in the spec amp channel, which gives

```text
gain = 59.54 keV / (x0 / 1000 V)
keV for one count = gain × range / 65536
```

The Gaussian fit uses the same scale. The preamp has its own gain. By default the panel scales the trapezoid energies so that the single-proton peak lies at the same energy as in the spec amp spectrum. The scale can also be typed. It changes the axis and has no effect on the count, because the windows and bands are stored in digitizer counts.

## Time windows

| Region | Samples | Time after the trigger | Use |
| --- | --- | --- | --- |
| I | 226 to 546 | −3 to 29 µs | checks only |
| II | 586 to 906 | 33 to 65 µs | signal |
| III | 906 to 1226 | 65 to 97 µs | background |

Both the first and the last sample belong to a window, as in the standard analysis of the experiment. When the two windows touch, the sample that they share counts in both. The length of a window is therefore the number of its samples, 321 for a window from 586 to 906. This matters when two people compare their counts: with one million trap openings the end samples change the total by a few protons. The option **Count both end samples** leaves the last sample out when it is switched off.

The shaped spec amp pulse reaches its maximum about 14 µs after the preamp step. The trapezoid method therefore needs earlier windows. Its presets are the same windows moved by 140 samples, and a third preset counts from the opening of the door at 22 µs. The best windows depend on the shaping time and the ramp, so please look at the timing spectrum of your own data before you count.

## Counting protons

`S` is the number of events in the signal window, `B` the number in the background window and `r` the length of the signal window divided by that of the background window. `X` is what is left after the background is subtracted. In all equations `σ` is the uncertainty of the quantity written after it.

```text
X = S − r B        σX² = S + r² B
```

**Poisson counting, from the timing spectrum.** `X` is the number of trap openings with at least one proton. Two protons in one opening are counted once, so the number is corrected with Poisson statistics for `M` trap openings. `P` is the number of protons and `ln` the natural logarithm:

```text
P = −M ln(1 − X/M)        σP = σX / (1 − X/M)
```

The correction is made once for the sum of all runs of a series.

**Direct counting, from the energy spectrum.** Two protons in one opening make a pulse of about twice the height. The spectrum is divided into bands for one, two, three and more protons, up to eight, and every event counts as the number of protons of its band. `n` is the number of protons that belongs to a band, `Sn` and `Bn` are the events of the two windows in that band, `Σ` is the sum over all bands and `D` is the number of protons:

```text
D = Σ n (Sn − r Bn)        σD² = Σ n² (Sn + r² Bn)
```

The band edges lie at 0.3, 1.5, 2.5, 3.5 and 4.5 times the single-proton peak of each series. The peak comes from a Gaussian fit to the spectrum after background subtraction. The first band starts low to keep the protons that lost energy in the dead layer of the detector. The edges can also come from the peak of all series together, follow my 2023 procedures, or be typed, also with gaps between the bands.

A `_5` file holds every opening, so most of its events are only noise. Poisson counting then needs the energy cut too. When the panel reads `_5` files, it sets a cut at 0.3 times the single-proton peak and checks **also Poisson counting**.

## Neutron monitor

For each detector the counts above the four thresholds give

```text
alphas  = c2 − c3
tritons = c3 − c4
N = (c2 − c4) − h c4        σN² = c2 + (1 + h)² c4
```

`h` is the length of the region from c2 to c4 divided by the length of the region above c4, and the standard analysis uses 1. The alpha and the triton come from the same reaction, so their ratio should be one and should not change with time. The panel fits a line to the ratio of each detector and marks the runs with a difference above three standard deviations.

<p align="center"><a href="images/neutron_ways.png"><img src="images/neutron_ways.png" width="680" alt="Neutron count from alphas, tritons and their sum"></a></p>

## Rates and lifetime

The trap also collects protons for the first 22 µs of the 200 µs reset period and for the last 72 µs. The neutron monitor counts all the time. For `M` openings the two times are

```text
tp = M (t + 94 µs)        tn = M (t + 200 µs)
```

with the nominal trapping time `t`. The ratio of the proton rate to the alpha and triton rate rises with the trap length `L`:

```text
(P / tp) / (N / tn) = c + L εp / (τ ε0 v0)
ε0 v0 = 2 (Ω/4π) σ0 ρ NA v0 / m
```

The slope of a weighted straight line gives the lifetime.

The constants at the start are those of version 0.4 of the BL2 standard analysis. Nico et al., Phys. Rev. C 71, 055502 (2005), used slightly different ones.

| Input | Standard analysis v0.4 | Nico et al. (2005) |
| --- | --- | --- |
| Solid angle, Ω/4π | 0.004196 ± 0.000004 | 0.004196 ± 0.1 % |
| Areal density of ⁶Li in the deposit, ρ | 39.30 ± 0.10 µg/cm² | same |
| ⁶Li cross section at 2200 m/s, σ0 | 938.5 ± 1.3 b (ENDF/B-VII.0) | 941.0 ± 1.3 b (ENDF/B-VI) |
| ⁶Li atomic weight, m | 6.01512289 g/mol | 6.01512 g/mol |
| Thermal neutron velocity, v0 | 2200 m/s | same |
| Proton detection efficiency, εp | 1 | same |

Only the cross section matters. With 941.0 b the lifetime is 0.27 %, or 2.4 s, shorter than with 938.5 b. The menu **ε0 and v0 from** on the Lifetime page switches between the two sets and your own values, and the report names the set in use.

Every value and every uncertainty can be typed under **Constants and efficiencies...**. When a monitor efficiency `ε0` is typed there, it replaces the second equation.

The next plot changes one choice at a time and shows how far the lifetime moves: other constants, nominal lengths, the nonlinearity factors, the other count and the other two methods.

<p align="center"><a href="images/lifetime_choices.png"><img src="images/lifetime_choices.png" width="680" alt="Change of the lifetime when one choice of the analysis is changed"></a></p>

The uncertainty of the lifetime has up to four independent parts, which are added in quadrature:

```text
counting              τ × σ(slope) / slope
monitor efficiency    τ × σ(ε0) / ε0,   (σ(ε0)/ε0)² = Σ (σ(x)/x)² for x = Ω, ρ, σ0, m
proton efficiency     τ × σ(εp) / εp
trap lengths          τ × σ(L) / L of the slope
```

The first part holds the counting errors of the protons and of the alphas and tritons, because the fit is weighted with the error of each ratio. The last two are zero at the start. For the trap lengths, type the error of a single electrode or spacer. The measured lengths of the Mark II trap have 0.005 mm, which gives 0.12 s. The same pieces belong to several trap lengths, so the panel moves each piece by its error, takes the change of the slope, and adds the squares.

## Trap length

The central trap starts behind the door electrodes. Its length is the sum of the grounded electrodes and the spacers behind them:

```text
L = Σ (electrode i + spacer i)        i = first ... first + n − 1
```

For the Mark II trap the panel uses the measured lengths of Table I in Nico et al., Phys. Rev. C 71, 055502 (2005). The door has three electrodes, so the first central one is number 4. The measured lengths of the Mark III trap are blinded until the end of the experiment. The panel uses its nominal values, 26.6 mm for an electrode and 4.8 mm for a spacer, and has an empty table for the measured ones.

The simpler choice is `L = n × (electrode + spacer)`, which is `n` × 21.6 mm for the Mark II trap. The two differ by less than 0.3 %.

## Trap nonlinearity

The field at the ends of the trap changes with the number of electrodes, so the ratio does not grow perfectly along a line. My dissertation has a factor for each trap length from a simulation, in Table 5.3 for the Mark III trap and Table 5.4 for the Mark II trap. When the switch is on, the ratio is multiplied by the factor, and the error of the factor is added in quadrature. It is off at the start. **Lengths of the trap...** shows the factors and lets you change them.

## Systematic corrections

The table on the Lifetime page takes a correction in seconds and an uncertainty for each effect. The corrections are added to the lifetime. Their uncertainties are added in quadrature to that of the monitor values. All of them are off at the start. The same effect counts once: the nonlinearity either as a factor for each trap length or as a row of the table, and the protons that scatter back either in εp or in the table. See [Using the panel](Panel.md#6-lifetime).

## Stability checks

**Windows and cut.** The panel moves one edge at a time and counts again. The points share almost all of their events. The error of a change is therefore the square root of the difference of the two variances, `√|σ² − σ0²|`, and not the error of the count itself. This is a good approximation as long as one selection contains the other.

**Run by run.** The energy and the arrival time are the medians of the single protons in each run. Their error is 1.253 times the spread divided by the square root of the number of protons. The baseline and noise are averages over all events of the run.

**Proton peaks.** A Gaussian is fitted to each peak of the net spectrum. Two protons should give twice the energy of one. The peak lies a little lower when the two arrive at slightly different times.

**One series left out.** The fit is repeated without each series in turn. No single series should decide the result.

## Three neutron counts

Each capture gives one alpha and one triton. The panel compares `2α`, `2t` and `α + t`, each after background subtraction. The background under each of the two peaks is taken as half of `h c4`.

## Neutrons in the trap

The monitor counts neutrons with the weight 1/v, because slow neutrons are captured more often. A neutron also spends a time proportional to 1/v in each centimeter of the trap. The speed therefore drops out of the average number of neutrons inside the trap:

```text
n = L (N / tn) / (ε0 v0)
```

The report gives this number for each series. It also gives `N / ε0`, the number of neutrons through the deposit if all of them had 2200 m/s. The true number needs the wavelength spectrum of the beam.

## What is not included

The fit gives the lifetime before systematic corrections. The proton detection efficiency is one until you type another value. The panel does not calculate backscattering, the beam halo, neutron absorption or the wavelength dependence of the monitor. Their values go into the table of corrections.
