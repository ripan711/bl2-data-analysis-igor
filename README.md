# BL2 Data Analysis in Igor Pro

Ripan Biswas | Igor Pro 9 | Version 9.8

I developed this Igor Pro program to read the raw detector data of a neutron lifetime experiment, count the protons and the neutrons, and calculate how long a free neutron lives.

<p align="center"><a href="docs/images/turning_surface.gif"><img src="docs/images/turning_surface.gif" width="760" alt="Energy and arrival time of the protons as a turning 3-D surface"></a></p>

The free neutron lifetime is an important parameter in the Big Bang Nucleosynthesis (BBN) model and in the search for new physics beyond the Standard Model. The Beam Neutron Lifetime 2 (BL2) experiment at the National Institute of Standards and Technology (NIST) measures it with a cold neutron beam and a proton trap.

I worked on BL2 as a graduate student at Tulane University. To understand its systematics, I looked at the data in many ways, and during this work I wrote many Igor procedures. This package is a polished and combined version of them.

[![The analysis panel with the energy and time map of nine electrodes and the four results](docs/images/panel_overview.png)](docs/images/panel_overview.png)

Everything runs from this one panel. The plots are normal Igor graphs that can be edited for a paper.

| 1. Pulses from the detector | 2. Protons in energy and time | 3. The neutron lifetime |
| --- | --- | --- |
| [![Spec amp pulses of single protons on top of each other](docs/images/spec_amp_pile.png)](docs/images/spec_amp_pile.png) | [![Map of the protons by energy and arrival time](docs/images/energy_time_map_alone.png)](docs/images/energy_time_map_alone.png) | [![Rate ratio against trap length with a straight line fit](docs/images/lifetime_fit.png)](docs/images/lifetime_fit.png) |

All plots on this page were made in Igor from **synthetic data**: 700 runs with 250,389 events and a lifetime of 887.7 s put in. The program gives back **888.4 ± 6.8 s**. No measured data are in this repository.

If you do not have Igor on your computer, you can [download Igor Pro 9](https://www.wavemetrics.com/software/igor-pro-9) and use it fully for 30 days without a license. The [Python version](https://github.com/ripan711/bl2-data-analysis-python) of this analysis gives the same numbers and runs [online in the browser](https://bl2-data-analysis.streamlit.app/).

[How the experiment works](docs/Experiment.md) · [Using the panel](docs/Panel.md) · [Methods and equations](docs/Methods.md) · [Deep count](docs/Deep_count.md) · [Waves and tables](docs/Waves.md) · [Names and symbols](docs/Names.md) · [Data format](docs/Data_format.md) · [Google Drive and external drives](docs/Google_Drive.md) · [Checks](docs/Checks.md)

## At a glance

| Part | What is in it |
| --- | --- |
| Input | Proton files, neutron monitor files and system readings, read directly from the binary `.dat` files. Any series, any number of runs, from this computer, an external drive or Google Drive |
| Energy and time | Spec amp maximum, Gaussian fit and trapezoid filter. Use one, two or all three |
| Proton count | Poisson counting from the timing spectrum, and direct counting from the energy spectrum with one to eight protons in an event. Both subtract the background |
| Neutron monitor | Alphas and tritons of four detectors, with checks for every run |
| Trap | Measured and nominal lengths of the Mark II trap, nominal lengths of the Mark III trap, or your own table. Every length can be changed |
| Result | Weighted fit of the rate ratio against trap length, with residuals, uncertainties and a table for the systematic corrections. All constants and efficiencies can be changed |
| Deep count | Where each record went, how far the count moves with other choices, and which events need a second look |
| Plots | 44 plots as normal Igor graphs, a 3-D surface that turns with the mouse, and new plots from any wave |
| Names | A notebook with the meaning of every symbol, setting, wave and column. The panel shows tips, and every wave has a note |
| Tables | Events, runs and neutron counts of each series, and a summary with one row for each series |
| Saving | Tables, waves, pictures as PNG, PDF or SVG, a report, and one Igor file that opens the whole analysis again |
| Synthetic data | 700 finished runs in seven series to download, and a button that makes new ones with your own lifetime |
| Checks | 155 numerical checks from the Igor menu, 43 of them without any data |
| Code | 13,700 lines in one procedure file. Nothing else to install |

## Start

1. Install Igor Pro 9 for [Mac or Windows](https://www.wavemetrics.com/software/igor-pro-9), if you do not have it. The first 30 days need no license.
2. Download [the program with the synthetic data](https://github.com/ripan711/bl2-data-analysis-igor/releases/download/v9.8/bl2-data-analysis-igor-with-data.zip) and unzip it.
3. In Igor, choose **File > Open File > Procedure**, open `BL2_v9_8.ipf` and press **Compile**. The panel opens by itself.
4. Press **Example data** and choose **Finished analysis of 700 runs**.
5. Choose **BL2 > First tour**. It goes from one pulse to the neutron lifetime in five steps.

The panel shows the series of nine electrodes. The four numbers at the bottom are the protons from Poisson counting, the protons from direct counting, the neutrons and the lifetime. They change at once when a setting changes.

**Program without the data.** `BL2_v9_8.ipf` alone is the whole program. When the data are somewhere else, **Example data** asks for the folder once, or downloads them.

**Make your own data.** Press **Make data...**, choose the number of runs and type a neutron lifetime. The program writes the files of the experiment with noise, background and two or three protons in one opening, reads them with all three methods, and shows how close the analysis comes to the number that you typed.

## The experiment in short

BL2 measures two things at the same time: the average number of neutrons within a well-defined fiducial volume of a cold neutron beam, and the decay-event rate within that volume. Together they give the lifetime. The goal is a precision of 2 s or better.

The protons from the decays are caught in a segmented quasi-Penning trap, with an 800 V potential well inside a 4.6 T superconducting magnet. The trapping time is typically 10 ms and can be from 3 ms to 100 ms. Then the trap opens, and the protons reach a silicon surface barrier detector. The neutrons are counted with a thin ⁶LiF deposit in the beam. A neutron that is absorbed there makes an alpha and a triton, and four more surface barrier detectors count them.

The length of the trap can be changed, and the lifetime comes from the way the proton rate grows with the length. The difficult part is to find the exact number of protons in the recorded data, and most of this program is about that. My [thesis](https://ui.adsabs.harvard.edu/abs/2024PhDT........16B/abstract) has the details.

## From one waveform to a proton

One opening of the trap gives two waveforms with 2,048 samples each, one from the spectroscopy amplifier (spec amp) and one from the preamplifier (preamp). A proton is easy to see in the first one and almost hidden in the noise of the second one.

| Spec amp | Preamp |
| --- | --- |
| [![Spec amp waveform with the maximum and the Gaussian fit](docs/images/spec_amp_waveform.png)](docs/images/spec_amp_waveform.png) | [![Preamp waveform with the two trapezoid filters](docs/images/preamp_waveform.png)](docs/images/preamp_waveform.png) |

The program can find the energy and the arrival time in three ways:

- **Maximum:** the highest sample of the spec amp waveform, measured from its baseline.
- **Gaussian fit:** a curve through the whole peak. It is the slowest of the three, so it can be added later.
- **Trapezoid filter:** two filters on the preamp signal, a long one for the energy and a short one for the time. It sees the proton about 14 µs before the peak of the spec amp, because the amplifier needs that time to shape the pulse.

One menu at the top of the panel sets which of them the plots, the counts and the fit use.

A single preamp waveform shows mostly noise. With hundreds of them in one plot, the step and its slow decay become clear.

<p align="center"><a href="docs/images/preamp_pile.png"><img src="docs/images/preamp_pile.png" width="680" alt="Preamp waveforms of single protons on top of each other"></a></p>

## What the detector sees

In this map, each event of the series is placed by its energy and its arrival time. One proton makes the dark spot near 20 keV. Two or three protons that come out together have two or three times that energy, so their spots lie farther to the right. The protons arrive together, inside the pink window. Events at other times are background. The line of them at the energy of one proton comes from neutrons that decay in flight while the door is open.

<p align="center"><a href="docs/images/energy_time_map.png"><img src="docs/images/energy_time_map.png" width="820" alt="Arrival time against energy with the signal and background windows"></a></p>

| Arrival time | Energy |
| --- | --- |
| [![Arrival time spectrum with the three regions](docs/images/timing_spectrum.png)](docs/images/timing_spectrum.png) | [![Energy spectrum with one, two and three protons](docs/images/energy_spectrum.png)](docs/images/energy_spectrum.png) |

The windows can be typed, or drawn with the mouse. Select a box in a plot, click inside it and choose **BL2: use as signal window**.

## Counting the protons

In this series there are 48,598 events in the signal window and 338 in the background window, so 48,260 trap openings gave at least one proton. An opening can also give two or three protons, and the program counts them in two ways.

**Poisson counting** uses the arrival time spectrum. Two protons in one opening count as one event there, so the number is corrected with Poisson statistics. With one million trap openings this gives **49,463 ± 232** protons.

**Direct counting** uses the energy spectrum. The number of protons in an event is read from its pulse height, in bands for one, two, three and four protons. This gives **49,467 ± 230**.

[![Energy spectrum divided into bands for one to four protons](docs/images/proton_counting.png)](docs/images/proton_counting.png)

| Protons in one opening | The three methods |
| --- | --- |
| [![Openings with one to four protons compared with Poisson statistics](docs/images/protons_per_opening.png)](docs/images/protons_per_opening.png) | [![Energy spectra of the three methods on one scale](docs/images/three_methods.png)](docs/images/three_methods.png) |

Openings with one, two and three protons appear as often as Poisson statistics predicts. The spectra of the three methods agree, with slightly different widths.

An energy cut can be set for direct counting. The panel shows the number of events in both windows, with and without the cut, and saves them with the counts. The button **How it counts...** opens a notebook that goes through both ways step by step, with a plot for each step and the meaning of every symbol.

## The deep count

The page **Deep count** shows what happened to the records, counted or not. Each one belongs to one line of the plot below: a proton band, below or above the bands, the background window, before the signal, after the background, or no pulse at all. The lines add up to the number of records in the files.

[![Where every record of the series goes](docs/images/every_record.png)](docs/images/every_record.png)

The program also repeats the count with one choice changed at a time, to show how much the result depends on it. **Full report** writes these numbers for all series into a notebook and adds the main plots. [The deep count](docs/Deep_count.md) has these plots and explains each line.

## The neutron monitor

When ⁶Li absorbs a neutron, an alpha and a triton fly out. So the two counts should be equal in every detector, and the program follows their ratio from run to run. A slow change can mean that a threshold has moved or that there is noise in the signal.

[![Alpha to triton ratio of four detectors](docs/images/alpha_triton.png)](docs/images/alpha_triton.png)

The neutron count can use twice the alphas, twice the tritons or the sum of both. The three agree when both peaks are complete. [Methods](docs/Methods.md#neutron-monitor) shows them for each detector.

## The neutron lifetime

<p align="center"><a href="docs/images/spectra_by_length.png"><img src="docs/images/spectra_by_length.png" width="680" alt="Energy spectra for trap lengths from three to nine electrodes"></a></p>

With more electrodes the trap is longer, and more neutrons decay inside it. The program divides the proton rate by the alpha and triton rate and plots this ratio against the trap length. The points follow a straight line, and the lifetime comes from its slope. The two ends of the trap add the same amount at every length, so they only shift the line.

[![Rate ratio against trap length with a straight line fit and residuals](docs/images/lifetime_fit.png)](docs/images/lifetime_fit.png)

The three methods and the two ways of counting give lifetimes that agree within their errors.

<p align="center"><a href="docs/images/lifetime_by_method.png"><img src="docs/images/lifetime_by_method.png" width="680" alt="Lifetime from three extraction methods and two ways of counting"></a></p>

Real data also need the systematic corrections of the experiment, and the lifetime page has a table for them. My [proton trap simulator](https://github.com/ripan711/proton-trap-simulator-igor) calculates one of them, the trap nonlinearity. The factors from my dissertation can be switched on for each trap length. [Methods](docs/Methods.md#rates-and-lifetime) shows how far the lifetime moves with this and other choices.

## Plots and tables for a paper

**Open as a graph** makes a copy of the plot in the panel, with its own waves. It stays as it is when the analysis changes. Double-click an axis, a curve or a text to edit it, as in any Igor graph. **Edit the front graph** opens a small panel for titles, axis ranges, colored areas and text. **Plot any waves** draws a histogram, points, a line or a map from any column of the tables, for all events or only for one kind of event.

[![The page with the tables, the pictures and the saved files](docs/images/panel_tables.png)](docs/images/panel_tables.png)

Each series has its own data folder in Igor and its own tables of events, runs and neutron counts. The **Summary** table has one row for each series with its files, trap length, times, windows, counts, uncertainties and ratios. **Save the whole analysis** writes the tables, a report and one Igor file that opens everything again.

## Your own data

[![Files page with the folder, the file types and the choice of runs](docs/images/panel_files.png)](docs/images/panel_files.png)

1. On the page **Files**, choose where the data are and then the folder with the `.dat` files. The `_1` files are the proton files and the `_6` files the neutron files, as in my dissertation. Other endings can be chosen.
2. Check the series and the runs, choose the methods and press **Read the files**.
3. Look at the arrival time spectrum on the page **Protons** and set the windows.
4. Enter the electrodes and the trapping time on the page **Trap and series**.
5. Read the next folder in the same way. The new series is added to the others, and the lifetime fit gets one more point.

The panel reads the files and never changes them. A run with a damaged file is left out and named, with the reason, in a message and in the report. [Using the panel](docs/Panel.md) goes through each page, and [Data format](docs/Data_format.md) describes the files byte by byte.

## Folders

```text
BL2_v9_8.ipf               the whole program
docs/                      guides and pictures
example_data/files/        raw files of 14 synthetic runs
example_data/analysis/     energy and time of 250,389 synthetic events
```

The folder `example_data` comes with the download under [Start](#start). The menu **BL2 > Save the pictures of the guide** makes the pictures of this page again.

## References

1. R. Biswas, *Precise Measurement of the Free Neutron Lifetime Using an Improved In-beam Technique*, PhD dissertation, Tulane University (2024), [ProQuest No. 31555667](https://ui.adsabs.harvard.edu/abs/2024PhDT........16B/abstract).
2. J. S. Nico et al., "Measurement of the neutron lifetime by counting trapped protons in a cold neutron beam", [Phys. Rev. C 71, 055502 (2005)](https://doi.org/10.1103/PhysRevC.71.055502).
3. S. F. Hoogerheide et al., including R. Biswas, "Progress on the BL2 beam measurement of the neutron lifetime", [EPJ Web Conf. 219, 03002 (2019)](https://doi.org/10.1051/epjconf/201921903002).
4. J. P. Caylor, *The Upgraded Measurement of the Neutron Lifetime Using the In-Beam Method*, PhD dissertation, University of Tennessee, Knoxville (2022), [TRACE](https://trace.tennessee.edu/utk_graddiss/7195/).

This is my own program and not an official release of NIST or the BL2 collaboration.

Copyright © 2024–2026 Ripan Biswas. All rights reserved. See [LICENSE](LICENSE).
