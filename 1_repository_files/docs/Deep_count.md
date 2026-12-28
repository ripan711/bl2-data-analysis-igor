# The deep count

The lifetime needs two totals, the protons and the neutrons. This page explains how the records in the files add up to them.

## Where a record goes

Each record of a run in use gets one class, stored in the waves `spec_class`, `gauss_class` and `trap_class`:

| Class | Place |
| --- | --- |
| 1 to 8 | In the signal window, with the energy of 1 to 8 protons |
| 9 | In the signal window, below the lowest band |
| 10 | In the signal window, above the last band or in a gap between two bands |
| 11 | In the signal window, taken out by the energy cut |
| 12 | In the background window only |
| 13 | Before the signal window |
| 14 | After the background window |
| 15 | Between the two windows |
| 16 | No pulse found |

The sum of the classes must be the number of records in the files. The numerical checks and the report test this for each series and method.

## From the records to the protons

Each event also has two weights, `spec_timing` and `spec_direct`, and the same for the other methods. The sum of the first is the number of openings with protons, background subtracted. The sum of the second is the result of direct counting. In the signal window an event with two protons has the weights 1 and 2. In the background window the weights are negative and include the ratio of the window lengths. You can add up the weights of any group of events and see what it does to the total.

The timing count then gets the Poisson correction. Direct counting does not need it. The two use the same events, so their difference has a much smaller error than either count, and the page shows it with the correct one.

## One other choice

The table **Count with one choice changed** repeats the count with

- the start and the end of the signal window moved,
- a longer background window, and the background taken from before the signal,
- other lower edges for the first band, bands from the peak of all series, fixed bands in keV and the bands of 2023,
- the other rule for the last sample of a window,
- an energy cut at the lowest or highest band edge.

`√|σ² − σ0²|` is the error of each change. A change of several times this error means that the count depends on the choice, and it is worth finding out why. A window that starts too late, for example, loses protons in every method.

The scans on the same page move one edge in small steps.

| One other choice at a time | End of the signal window |
| --- | --- |
| [![Change of the count for each other choice](images/other_choices.png)](images/other_choices.png) | [![Proton count for different ends of the signal window](images/scan_window_end.png)](images/scan_window_end.png) |

## Events that need a second look

| Line | What it can mean |
| --- | --- |
| Spec amp or preamp at the end of the range | A pulse larger than the digitizer can hold. Its energy is a lower limit |
| Two or more preamp steps | Two protons with a visible time between them |
| Two or more steps, one proton | One of the two pulses may be noise, or the second one lies outside the pulse of the first |
| One step, two or more protons | Two protons too close to separate in time |
| Trapezoid is not complete | The pulse is too close to the end of the waveform |
| Gaussian fit without a result | The waveform has no clear peak |
| Methods see different numbers | The energy lies close to a band edge |

Choose the same line in the event menu of the Waveforms page to look at these events one by one.

## Protons outside of the window

The plot **Pulses outside of the arrival peak** gives the rate of pulses before and after the signal. Pulses with the energy of a proton that arrive at any time come from neutrons that decay in flight while the door is open. The background subtraction removes them.

## The neutrons

For each detector and for all four together the page gives the counts between the thresholds, the number from twice the alphas, from twice the tritons and from their sum. The runs of the proton count and the neutron count are the same, so both belong to the same trap openings.

The last lines give the neutrons through the deposit as if all of them had 2200 m/s, and the average number of neutrons in the trap at one time. [Methods](Methods.md) has the equations.

## All series

**Full report** writes this count for every series, adds up the protons and neutrons of all series, and lists the lifetime for each method and way to count.
