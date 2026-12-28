# Names and symbols

**BL2 > Names and symbols** in Igor opens this list as a notebook, and **Names...** at the top of the panel opens it at the page that is on the screen. There are two shorter ways:

- Rest the mouse on a control of the panel. A tip explains it.
- Click a wave in the Data Browser. Its note has the unit and the meaning, and for a matrix the meaning of every column.

## Start here

### How the names are built

| Name | Meaning |
| --- | --- |
| spec_, gauss_, trap_ | The method that made the number: spec amp maximum, Gaussian fit or trapezoid filter |
| _sd | Uncertainty (one standard deviation) of the wave or column with the same name before it |
| _kev, _us, _mb, _s, _ms, _cm | The unit: keV, microseconds, megabytes, seconds, milliseconds, centimeters |
| event_, run_, total_ | One point for each event, one point for each run, or the sum of the whole series |
| S9107 | The data folder of series 9107. Tables have the number at the end, for example runs_9107 |
| Gain, Density, Door | A setting. Set[%Gain] in root:BL2:Set holds its value |
| [%poisson] | A column or a row of a matrix by its name, for example total_spec[%poisson] |
| NaN or an empty cell | There is no value, for example a fit that did not converge |

### Symbols in the equations and plots

| Name | Unit | Meaning |
| --- | --- | --- |
| τ | s | Neutron lifetime |
| L | cm | Trap length, the grounded electrodes with the spacers behind them |
| P | protons | Protons counted in a series, with the Poisson correction or from the energy peaks |
| N or α + t | counts | Alphas and tritons of the four detectors after background subtraction |
| M | openings | Number of trap openings. In the trapezoid filter M is the decay time |
| t | ms | Trapping time of one opening. In α + t it stands for the triton |
| tp, tn | s | Counting time of the protons and of the neutron monitor, for all openings together |
| c |  | Value of the fitted line at zero trap length. It comes from the two ends of the trap |
| εp |  | Proton detection efficiency, the part of the trapped protons that is counted |
| ε0 |  | Efficiency of the neutron monitor for thermal neutrons, alphas and tritons for one neutron |
| v0 | m/s | Thermal neutron velocity, 2200 m/s |
| Ω/4π |  | Solid angle of the four detectors as a part of the full sphere |
| σ0 | barn | Cross section of Li-6 at the velocity v0 |
| ρ | µg/cm² | Areal density of the Li-6 in the deposit |
| NA | 1/mol | Avogadro's number |
| m | g/mol | Atomic weight of Li-6. In the trapezoid filter m is the length of the flat top |
| S, B | counts | Events in the signal window and in the background window |
| r |  | Length of the signal window divided by the length of the background window |
| X | openings | Openings with protons after background subtraction, S − r B |
| D | protons | Direct counting, the sum over the energy bands of n (Sn − r Bn) |
| h |  | Length of the region with the two peaks of the neutron monitor divided by the length of the region above them |
| c1, c2, c3, c4 | counts | Neutron monitor counts above the four thresholds. c1 and c2 are below the alphas, c3 is between alphas and tritons, c4 is above the tritons |
| A, x0, w, y0 |  | Height, center, width and baseline of the fitted Gaussian y0 + A exp(−((x − x0)/w)²) |
| k, m, M | samples | Rise time, flat top and decay time of the trapezoid filter |
| σ |  | Standard deviation. For a Gaussian peak σ = w/√2. In 3σ it counts how many uncertainties two numbers are apart |
| χ² |  | Chi squared, the sum of the squared distances from the fit, each divided by its uncertainty |
| dof |  | Degrees of freedom, the number of points minus the number of fitted values |
| P (next to χ²) |  | Probability of a χ² at least this large if the fit is right |

### The main equations

| Equation | Meaning |
| --- | --- |
| X = S − r B | Openings with protons, from the counts in the two time windows |
| P = −M ln(1 − X/M) | Poisson correction, because an opening with two protons counts once in the timing spectrum |
| D = Σ n (Sn − r Bn) | Direct counting from the energy spectrum, bands for n = 1, 2, 3 ... protons |
| N = (c2 − c4) − h c4 | Alphas and tritons with their background subtracted |
| tp = M (t + 94 µs) | Counting time of the protons |
| tn = M (t + 200 µs) | Counting time of the neutron monitor |
| (P/tp)/(N/tn) = c + slope × L | Straight line through the rate ratio of the series |
| τ = εp / (slope × ε0 v0) | Neutron lifetime from the slope of this line |
| ε0 v0 = 2 (Ω/4π) σ0 ρ NA v0 / m | Efficiency of the neutron monitor from its parts |

### Units and words

| Name | Meaning |
| --- | --- |
| a.u. | One count of the digitizer. 65,536 counts cover the full range, 4 V at the start |
| sample | One reading of the digitizer, 0.1 µs. A waveform has 2,048 of them, counted from 0 |
| bin | Time in samples that is counted from the trigger, so bin 330 is 33 µs |
| keV | Energy scale from the 59.54 keV line of Am-241 |
| trigger | Sample 256. All times in µs start there |
| opening | One cycle of the trap: trap the protons, open the door, count them |
| event | One record of a proton file, the spec amp and the preamp waveform of one trap opening |
| run | One proton file and one neutron monitor file with the same run number |
| series | Many runs with the same trap length and the same settings |
| spec amp | Shaping amplifier. Its pulse height gives the proton energy |
| preamp | Charge preamplifier. Each proton makes a step in its signal |
| door, mirror | The electrodes that close the two ends of the trap |
| grounded or central electrodes | The electrodes between door and mirror. Their number sets the trap length |
| net | After background subtraction |
| rail | End of the digitizer range. A pulse that reaches it is cut off |

## The panel

### Top row

| On the panel | Name | Unit | Meaning |
| --- | --- | --- | --- |
| Series | `series0` |  | Series that the plots and the count show |
| Energy and time from | `method0` |  | Method for energy and arrival time: spec amp maximum, Gaussian fit or trapezoid filter |
| Protons counted by | `count0` |  | Poisson counting from the timing spectrum, or direct counting from the energy spectrum |
| Units, energy | `energy0` |  | keV, a.u. (digitizer counts) or V |
| Units, time | `time0` |  | µs after the trigger, bins (samples after the trigger), or samples from the start of the waveform |
| Names... | `names0` |  | Opens this notebook at the page that is on the panel |
| Size... | `size0` |  | Makes the panel larger or smaller |
| Menu above the plot | `plot0` |  | Plots of this page |
| < | `before0` |  | Plot before this one |
| > | `after0` |  | Next plot |
| Map colors | `colors0` |  | Goes through five color tables for the maps |
| Open as a graph | `graph0` |  | Copy of the plot in a window of its own, which you can change and save |
| Protons, Poisson counting | `cardA` |  | Events of the proton window minus the background, with the Poisson correction. Uses all energies |
| Protons, direct counting | `cardB` |  | Net events of each energy band times 1, 2, 3 ... protons, added up |
| Neutrons, alphas + tritons | `cardC` |  | Counts of the four detectors after background subtraction |
| Neutron lifetime | `cardD` | s | Lifetime from all series that are in use, with the systematic corrections that are switched on |

### Page 1, Files

| On the panel | Name | Unit | Meaning |
| --- | --- | --- | --- |
| Where the files are | `DataPlace` |  | This computer, an external drive or Google Drive. The next file window opens there |
| Choose a folder... | `folder` |  | Finds all .dat files in a folder and in the folders inside it |
| Choose files... | `files` |  | Takes single files |
| Protons _ | `ProtonType` |  | Ending of the proton files. _1 has the openings with a pulse, _5 has every opening |
| Neutrons _ | `NeutronType` |  | Ending of the neutron monitor files |
| Both, Protons, Neutrons | `What` |  | Reads both files of each run, or only one kind |
| List of series | `seriesList` |  | Series in the folder. The check mark says what is read |
| List of runs | `runList` |  | Runs of the chosen series. The last column says when a file is missing or damaged |
| Only runs | `RunText` |  | Run numbers to read, for example 1-50, 60, 75-80. Empty means all |
| At most | `MaxRuns` | runs | Largest number of runs read from each series. 0 means no limit |
| Maximum | `DoSpec` |  | Extract energy and time from the spec amp maximum |
| Gaussian fit | `DoGauss` |  | Extract energy and time from a Gaussian fit to the spec amp pulse |
| Trapezoid filter | `DoTrap` |  | Extract energy and time from the preamp signal with the trapezoid filter |
| Keep the series read before | `KeepOld` |  | New series are added to the ones in this experiment |
| Save after reading | `AutoSave` |  | Writes the folder BL2 analysis next to the data |
| All events too | `SaveText` |  | Saves also a .csv table with one row for each event. These files are large |
| Read the files | `read` |  | Reads the marked runs and extracts every event |
| Add a method | `addMethod` |  | Extracts one more method for the events that are loaded |
| Example data | `example` |  | Opens the synthetic data that belong to the program |
| Make data... | `make` |  | Makes new synthetic data with your own lifetime |
| Open saved... | `openAll` |  | Opens an analysis that was saved before |
| Tables | `showTable` |  | Opens the table that is chosen on page 8 |

### Page 2, Waveforms

| On the panel | Name | Unit | Meaning |
| --- | --- | --- | --- |
| Menu of events | `EventKind` |  | Which events Previous and Next go through |
| Event | `Event` |  | Row of the event in the series, from 0 |
| Previous | `previous` |  | Event of this kind before the one on the screen |
| Next | `next` |  | Next event of this kind |
| Search from | `SearchA` | sample | First sample of the search for the maximum |
| to | `SearchB` | sample | End of the search. This sample is not included |
| Skip ± | `Guard` | samples | Samples on both sides of the maximum that the baseline leaves out |
| Whole waveform, or peak only | `FitPart` |  | Samples used in the Gaussian fit |
| Whole waveform | `FitWhole` |  | 1 when the fit uses the whole waveform |
| Samples ± | `HalfRange` | samples | Half range of the fit around the peak |
| Width | `StartW` | samples | Width w at the start of the fit |
| from | `MinW` | samples | Smallest width that is accepted |
| to | `MaxW` | samples | Largest width that is accepted |
| n | `MaxSteps` |  | Largest number of steps of one fit |
| Baseline from | `BaseA` | sample | First sample of the preamp baseline |
| to | `BaseB` | sample | End of the preamp baseline |
| Energy: rise | `ERise` | samples | Rise time of the energy filter |
| top | `ETop` | samples | Flat top of the energy filter |
| Time: rise | `TRise` | samples | Rise time of the time filter |
| top | `TTop` | samples | Flat top of the time filter |
| Step or Peak | `TimeRef` |  | Arrival time from the start of the preamp step, or from the maximum of the time filter |
| Decay | `Decay` | samples | Decay time of the preamp step. 700 samples are 70 µs |
| Level % | `Cross` | % | Height of the two crossings as a part of the maximum. The energy is read halfway between them |
| Sample µs | `SampleUS` | µs | Time between two samples |
| Trigger sample | `Trigger` | sample | Sample of the trigger, the zero of the time in µs |
| Range V | `RangeV` | V | Full range of the digitizer |
| Openings | `Openings` |  | Trap openings of one run, 10,000 at the start |
| Extract again | `again` |  | Extracts all events again with the settings of this page |
| Standard settings | `standard` |  | Brings the first settings of this page back |
| Rise | `ScanRise` | samples | Rise times that the scan tries |
| Top | `ScanTop` | samples | Flat tops that the scan tries |
| Events | `ScanEvents` |  | Number of events in the scan |
| Scan the energy filter | `scan` |  | Tries every pair of rise time and flat top and shows the width of the single-proton peak |
| Pile | `PileEvents` |  | Number of waveforms in the plot of many pulses on top of each other |

### Page 3, Protons

| On the panel | Name | Unit | Meaning |
| --- | --- | --- | --- |
| Menu of time windows | `Preset` |  | Windows of the standard analysis v0.4, my selection from 2023, or your own |
| Signal from | `SigA` |  | Start of the signal window |
| to | `SigB` |  | End of the signal window |
| Background from | `BkgA` |  | Start of the background window |
| to | `BkgB` |  | End of the background window |
| Proton window | `windowA` |  | Events in the proton window, and those of them inside the energy cut |
| Background window | `windowB` |  | Events in the background window, and those of them inside the energy cut |
| How it counts... | `countPage` |  | Opens a notebook page that explains both ways of counting with synthetic data |
| Count both end samples | `IncludeStop` |  | The last sample of a window counts as well, as in the standard analysis |
| Energy cut | `Cut` |  | 0 no energy cut, 2 a cut for direct counting, 1 a cut that Poisson counting uses too. It is the same for the proton window and the background window |
| also Poisson counting | `CutPoisson` |  | Poisson counting uses the energy cut too. Off in the standard analysis, on for _5 files |
| from | `CutLow` |  | Lowest energy that counts |
| to | `CutHigh` |  | Highest energy that counts |
| Menu of energy bands | `Bands` |  | Where the bands of one, two, three ... protons come from |
| Lowest edge / peak | `BandLowest` |  | Lower edge of the first band as a part of the single-proton peak |
| Bands | `BandNumber` |  | Number of bands, one for each number of protons |
| Bands | `Edges` | keV | Your own bands: edges such as 10,30,50, or a range for each band such as 10-28,32-48. A minus sign alone leaves a band out. The panel shows them in the unit at the top |
| Band table... | `bandTable` |  | Opens a window where every band can be changed, with the protons in it |
| Gain keV/V | `Gain` | keV/V | Energy of a spec amp pulse with a height of 1 V |
| Am-241... | `americium` |  | Fits the 59.54 keV line in a histogram and offers the new gain |
| Energy scale of this method | `Scale` |  | Same as the spec amp, matched to the single-proton peak, or typed |
| eV | `Value` | eV | Energy of one digitizer count for this method |
| Energy bin | `EnergyBin` | keV | Bin width of the energy spectra |
| Time bin samples | `TimeBin` | samples | Bin width of the timing spectrum |
| Counting axis to | `EnergyNear` | keV | End of the energy axis in the plots of the count |
| full to | `EnergyWide` | keV | End of the energy axis in the plots with all energies |
| Map bin samples | `MapBin` | samples | Time bin of the energy and time map |
| Logarithmic counts | `LogCounts` |  | Logarithmic axis for the counts |
| Map with all energies | `MapWide` |  | The map goes up to the end of the full axis |
| Names on the peaks | `Labels` |  | Writes the number of protons on the peaks |

### Page 4, Neutrons

| On the panel | Name | Unit | Meaning |
| --- | --- | --- | --- |
| Length of the peaks / above | `PostScale` |  | h in the equations. It scales c4 to the background under the two peaks |
| List of runs | `switchList` |  | Click the first column to leave a run out. The last column is the largest difference between alphas and tritons, in standard deviations |
| Use all runs | `runsOn` |  | Switches all runs of the series on |
| Leave out 3σ runs | `runsFlagged` |  | Switches off the runs where alphas and tritons differ by 3σ or more |
| Row of the list | `HistoryRun` |  | Run in the plot of the rate inside one run |
| Detector | `Detector` |  | Detector in the plots of one detector, 1 to 4 |

### Page 5, Trap and series

| On the panel | Name | Unit | Meaning |
| --- | --- | --- | --- |
| Trap | `Trap` |  | Mark II, Mark III or another trap |
| Measured or nominal lengths | `LengthFrom` |  | Which lengths of the electrodes and spacers make the trap length |
| Nominal electrode | `ElectrodeMM` | mm | Design length of one electrode |
| Nominal spacer | `SpacerMM` | mm | Design length of one spacer |
| Electrodes in the door | `Door` |  | The first grounded electrode is the one after them |
| in the mirror | `MirrorEl` |  | Electrodes in the mirror, for the drawing and the summary table |
| Lengths of the trap... | `lengthTable` |  | Window with the length of each electrode and spacer and the nonlinearity factors |
| Correct the nonlinearity | `Nonlinear` |  | Multiplies the ratio of each series by the factor of its trap length. A row for the nonlinearity on page 6 is switched off then, so that it counts once |
| Error of each length | `LengthSD` | mm | Uncertainty of every electrode and spacer. It is in the window with the lengths |
| Table of the series | `tableList` |  | Use = part of the fit, Central = grounded electrodes, ms = trapping time, Length = typed trap length in cm, Setting = value for the systematic test, First = first grounded electrode |
| Enter for all series... | `askTrap` |  | Asks for trap, electrodes and trapping time of all series |
| First time for all | `copyTime` |  | Copies the trapping time of the first series to the others |

### Page 6, Lifetime

| On the panel | Name | Unit | Meaning |
| --- | --- | --- | --- |
| Protons | `ExtraP` | µs | Time in each opening beyond the trapping time in which the trap collects protons |
| Neutron monitor | `ExtraN` | µs | Time in each opening beyond the trapping time for the neutron monitor, which counts all the time |
| ε0 and v0 from | `ValueFrom` |  | Constants of the BL2 standard analysis v0.4, of Nico et al. 2005, or your own |
| Deposit | `Deposit` |  | Li-6 deposit of the neutron monitor. It sets density and solid angle |
| Constants and efficiencies... | `values` |  | Window with every constant and its uncertainty |
| Density | `Density` | µg/cm² | Areal density of Li-6 in the deposit, ρ |
| ± | `DensitySD` | µg/cm² | Uncertainty of the density |
| Ω / 4π | `Solid` | 10⁻³ | Solid angle of the four detectors |
| ± | `SolidSD` | 10⁻³ | Uncertainty of the solid angle |
| σ0 | `Sigma` | barn | Li-6 cross section at v0, σ0 |
| ± | `SigmaSD` | barn | Uncertainty of the cross section |
| m | `Mass` | g/mol | Atomic weight of Li-6 |
| ± | `MassSD` | g/mol | Uncertainty of the atomic weight |
| NA | `Avogadro` | 10²³/mol | Avogadro's number |
| v0 | `V0` | m/s | Thermal neutron velocity v0 |
| ε0 | `Eps0` | 10⁻⁵ | Monitor efficiency ε0 from another measurement. 0 means that it is calculated from the values above |
| ± | `Eps0SD` | 10⁻⁵ | Uncertainty of the monitor efficiency |
| εp | `EffP` |  | Proton detection efficiency εp |
| ± | `EffPSD` |  | Uncertainty of the proton detection efficiency |
| Systematic corrections | `corrList` | s | Corrections and their uncertainties in seconds. A correction counts when its box is marked. Click a cell to change it, type a new one in the last line, and delete a name to take its line away. The same effect counts once |
| Systematic test, across | `TestX` |  | Setting, trap length, series number or trapping time |
| Systematic test, up | `TestY` |  | Rate ratio, protons or neutrons for one opening, or peak position |
| Name of the setting | `TestName` |  | Text on the axis of this plot, for example Mirror voltage (V) |

### Page 7, Deep count

| On the panel | Name | Unit | Meaning |
| --- | --- | --- | --- |
| from | `PreA` |  | Start of the window before the signal, where no trapped proton should arrive |
| to | `PreB` |  | End of the window before the signal |
| List of the count | `deepList` |  | Whole count of the series, from the trap openings to the neutrons in the trap |
| Full report | `report` |  | Writes everything as text with the main plots into a notebook |

### Page 8, Tables and saving

| On the panel | Name | Unit | Meaning |
| --- | --- | --- | --- |
| Menu of tables | `tableChoice` |  | Table to show or to save |
| Save the table... | `saveTable` |  | Writes it as .csv or as an Igor text file |
| Igor text waves (.itx) | `SaveIgor` |  | Writes the tables also as Igor text files |
| Folder | `SaveFolder` |  | Folder of the saved analysis. Empty means that you are asked |
| Save the whole analysis... | `saveAll` |  | Writes one folder with all tables, a report and an Igor file that opens the analysis again |
| PNG, PDF or SVG | `PictureKind` |  | File type of the saved plots |
| Dots per inch | `PictureDPI` |  | Resolution of the PNG files |
| Shape | `PictureSize` |  | Shape of the saved plots |
| Save this plot... | `savePlot` |  | Saves the plot on the panel |
| Save all plots... | `savePlots` |  | Saves every plot of the analysis into one folder |
| Plot any waves... | `custom` |  | New graph from any wave of the analysis |
| Edit the front graph... | `tools` |  | Title, axes, colors, areas, lines and text of the graph in front |
| Energy and time in 3-D | `surface` |  | The map as a surface. Turn it with the mouse |
| Numerical checks | `checks` |  | Compares the procedures with known answers |

### Other settings in root:BL2:Set

| Name | Meaning |
| --- | --- |
| `Series` | Series at the top of the panel |
| `Method` | Method at the top: 0 maximum, 1 Gaussian fit, 2 trapezoid filter |
| `CountBy` | 0 Poisson counting, 1 direct counting |
| `EnergyUnit` | 0 keV, 1 a.u., 2 V |
| `TimeUnit` | 0 µs, 1 bins, 2 samples |
| `Page` | Page on the panel, from 0 |
| `PanelScale` | Size of the panel, 1 is the full size |
| `Colors` | Color table of the maps |
| `SourceFolder` | Folder of the data that were read last (a text in root:BL2:SetText) |
| `CutRule` | 1 from version 9.3 on. An older experiment gets the full range for a cut that is switched off |
| `WindowRule` | Kept for experiments that were made with older versions |
| `EndRule` | Kept for experiments that were made with older versions |

## Waves

### Every event, in root:BL2:S9107 (one point for each event)

| Name | Unit | Meaning |
| --- | --- | --- |
| `series` |  | Series number |
| `proton_file` |  | Name of the proton file |
| `proton_file_mb` | MB | Size of that file, 1 MB = 10⁶ bytes |
| `events_in_file` |  | Number of events in that file |
| `event_run` |  | Run number |
| `event_index` |  | Row of the run in the run waves, from 0 |
| `event_row` |  | Position of the event in its file, from 0 |
| `event_stamp` |  | Time stamp of the spec amp waveform, as written by the DAQ |
| `event_prestamp` |  | Time stamp of the preamp waveform |
| `event_spec_rail` |  | 1 when the spec amp waveform reaches the end of the digitizer range |
| `event_preamp_rail` |  | 1 when the preamp waveform reaches the end of the digitizer range |

### Every event with each method (spec_, gauss_ or trap_ in front)

| Name | Unit | Meaning |
| --- | --- | --- |
| `_energy_kev` | keV | Proton energy. Made when a table is shown or saved |
| `_time_us` | µs | Arrival time after the trigger. Made when a table is shown or saved |
| `_window` |  | 1 signal window, −1 background window, 3 the sample that both windows share, 2 before the signal, 0 elsewhere |
| `_protons` |  | Number of protons from the energy band, 0 outside of all bands |
| `_class` |  | Place of the record, 1 to 16. 1 to 8 are the protons in the signal window, 9 below and 10 above the bands, 11 taken out by the energy cut, 12 background window, 13 before the signal, 14 after the background, 15 between the windows, 16 no pulse found |
| `_timing` |  | What the event adds to the net number of openings with protons. The sum is net |
| `_direct` |  | What the event adds to direct counting. The sum is direct |

### Spec amp maximum

| Name | Unit | Meaning |
| --- | --- | --- |
| `spec_energy` | a.u. | Maximum minus the average without the peak |
| `spec_time` | sample | Sample of the maximum, from 0 |
| `spec_baseline` | a.u. | Average of the samples away from the peak |
| `spec_peak` | a.u. | Largest sample before background subtraction |
| `spec_noise` | a.u. | RMS of the samples away from the peak |
| `spec_snr` |  | Energy divided by the noise |
| `spec_fwhm` | sample | Full width of the pulse at half height |
| `spec_edge` |  | 1 when the maximum lies at the edge of the search range |

### Gaussian fit

| Name | Unit | Meaning |
| --- | --- | --- |
| `gauss_energy` | a.u. | Height A of the fitted Gaussian |
| `gauss_time` | sample | Center x0 of the fitted Gaussian |
| `gauss_width` | sample | Width w, equal to √2 times σ |
| `gauss_baseline` | a.u. | Baseline y0 of the fit |
| `gauss_energy_sd` | a.u. | Uncertainty of the height |
| `gauss_time_sd` | sample | Uncertainty of the center |
| `gauss_width_sd` | sample | Uncertainty of the width |
| `gauss_baseline_sd` | a.u. | Uncertainty of the baseline |
| `gauss_fwhm` | sample | Full width at half maximum |
| `gauss_area` | a.u. sample | Area under the Gaussian |
| `gauss_rmse` | a.u. | RMS distance between the samples and the fit |
| `gauss_r2` |  | Coefficient of determination of the fit, R² |
| `gauss_chi2_dof` |  | Chi squared per degree of freedom, with the spec amp noise |
| `gauss_cov_y0_a` | a.u.² | Covariance of y0 and A |
| `gauss_cov_y0_x0` | a.u. sample | Covariance of y0 and x0 |
| `gauss_cov_y0_w` | a.u. sample | Covariance of y0 and w |
| `gauss_cov_a_x0` | a.u. sample | Covariance of A and x0 |
| `gauss_cov_a_w` | a.u. sample | Covariance of A and w |
| `gauss_cov_x0_w` | sample² | Covariance of x0 and w |
| `gauss_steps` |  | Steps that the fit needed |
| `gauss_ok` |  | 1 when the fit converged to a peak inside the waveform |

### Trapezoid filter

| Name | Unit | Meaning |
| --- | --- | --- |
| `trap_energy` | a.u. | Energy filter halfway between its two crossings |
| `trap_time` | sample | Start of the preamp step, or the filter maximum if chosen |
| `trap_baseline` | a.u. | Average of the preamp waveform before the pulse |
| `trap_maximum` | a.u. | Largest value of the energy filter |
| `trap_maximum_sample` | sample | Where the energy filter is largest |
| `trap_level` | a.u. | Crossing level, 70 % of the maximum in the standard settings |
| `trap_first` | sample | Crossing before the maximum |
| `trap_last` | sample | Crossing after the maximum |
| `trap_first_exact` | sample | First crossing between two samples |
| `trap_last_exact` | sample | Second crossing between two samples |
| `trap_middle` | sample | Point where the energy is read |
| `trap_time_maximum` | sample | Maximum of the time filter |
| `trap_time_height` | a.u. | Height of the time filter |
| `trap_noise` | a.u. | RMS of the preamp waveform in the baseline range |
| `trap_filter_noise` | a.u. | RMS of the energy filter in the baseline range |
| `trap_snr` |  | Energy divided by the noise of the energy filter |
| `trap_drift` | a.u./sample | Slope of the preamp baseline |
| `trap_undershoot` | a.u. | Lowest value of the energy filter after the pulse |
| `trap_pulses` |  | Separate steps seen by the time filter |
| `trap_gap` | sample | Time between the first two separate steps |
| `trap_rising` |  | Slope of the rising leg, 1 for a clean pulse |
| `trap_falling` |  | Slope of the falling leg, −1 for a clean pulse |
| `trap_flat` |  | Slope of the flat top, 0 for a clean pulse |
| `trap_complete` |  | 1 when both crossings lie inside the waveform |

### Runs, in root:BL2:S9107 (one point for each run)

| Name | Unit | Meaning |
| --- | --- | --- |
| `run_number` |  | Run number |
| `run_use` |  | 1 when the run is switched on |
| `run_counted` |  | 1 when the run is part of the count. It is switched on and has both files |
| `run_records` |  | Events in the proton file |
| `run_openings` |  | Trap openings of the run |
| `run_first` |  | Row of the first event of the run in the event waves |
| `run_proton` |  | 1 when the run has a proton file |
| `run_neutron` |  | 1 when the run has a neutron monitor file |
| `run_proton_file` |  | Path of the proton file |
| `run_neutron_file` |  | Path of the neutron monitor file |
| `run_neutron_openings` |  | Records in the neutron monitor file, one for each opening |
| `run_counters` | counts | Last value of the 22 neutron monitor channels, c1 to c4 of the four detectors first |

### Counts of a series, in root:BL2:S9107 (a name for each method, here _spec)

| Name | Unit | Meaning |
| --- | --- | --- |
| `count_spec` |  | Proton count of each run. One row for each run |
| `total_spec` |  | Proton count of the whole series |
| `bands_spec` |  | One row for each energy band, for one, two, three ... protons |
| `ranges_spec` | a.u. | Start and end of each energy band |
| `edges_spec` | a.u. | Edges of the energy bands. Bands with a gap between them have their exact ends in ranges_spec |
| `ratio_spec` |  | Proton and neutron rates of each run and their ratio |
| `monitor` | counts | Neutron monitor, one row for each run and detector |
| `neutron_ways` | counts | Neutrons from the alphas, from the tritons and from both. The rows are the four detectors and their sum |
| `ratio_trends` |  | Straight line through the alpha to triton ratio of each detector against the run number |
| `trends` |  | Energy, time, baseline and noise of each run |
| `methods` |  | Which methods the series has: 1 maximum, 2 Gaussian fit, 4 trapezoid filter, added together |

### Columns of count_spec and rows of total_spec

| Name | Unit | Meaning |
| --- | --- | --- |
| `run` |  | Run number. In total_spec it is the series number |
| `openings` |  | Trap openings |
| `events` |  | Events in the proton files |
| `not_found` |  | Events without a result, for example when the fit did not converge |
| `signal` | counts | Events in the signal window, S |
| `signal_cut` | counts | Events in the signal window that are inside the energy cut |
| `background_cut` | counts | Events in the background window that are inside the energy cut |
| `background` | counts | Events in the background window, B |
| `net` | openings | Openings with protons after background subtraction, X |
| `poisson` | protons | Protons with the Poisson correction |
| `direct` | protons | Protons from the energy bands |
| `early` |  | Events in the window before the signal |
| `later` |  | Events after the background window |
| `rails` |  | Pulses that reach the end of the digitizer range |
| `between` |  | Events between the signal and the background window |
| `below` |  | Events in the signal window below the lowest band |
| `above` |  | Events in the signal window above the last band or in a gap between two bands |
| `cut_out` |  | Events in the signal window that the energy cut takes out |

### Columns of bands_spec

| Name | Unit | Meaning |
| --- | --- | --- |
| `protons` |  | Number of protons of the band |
| `low` | a.u. | Lower edge |
| `high` | a.u. | Upper edge |
| `signal` | counts | Events of the band in the signal window |
| `background` | counts | Events of the band in the background window |
| `net` | events | Signal minus scaled background |
| `counted` | protons | Net events times the number of protons |
| `expected` | events | What Poisson statistics expects for this number of protons |

### Columns of ratio_spec

| Name | Unit | Meaning |
| --- | --- | --- |
| `run` |  | Run number |
| `ratio_poisson` |  | Proton rate divided by the alpha and triton rate, protons from Poisson counting |
| `ratio_direct` |  | Proton rate divided by the alpha and triton rate, protons from direct counting |
| `proton_rate` | 1/s | Protons for one second of counting time |
| `neutron_rate` | 1/s | Alphas and tritons for one second of counting time |
| `neutrons` | counts | Alphas and tritons of the four detectors, background subtracted |

### Columns of monitor, neutron_ways and ratio_trends

| Name | Unit | Meaning |
| --- | --- | --- |
| `series` |  | Series number |
| `run` |  | Run number |
| `index` |  | Row of the run in the run waves, from 0 |
| `detector` |  | Detector 1 to 4. In neutron_ways 0 is the sum of the four |
| `openings` |  | Records in the neutron monitor file |
| `c1` | counts | Counts above the first threshold |
| `c2` | counts | Counts above the second threshold, below the alphas |
| `c3` | counts | Counts above the third threshold, between alphas and tritons |
| `c4` | counts | Counts above the fourth threshold, above the tritons |
| `pre_alpha` | counts | c1 − c2, small pulses below the alphas |
| `alpha` | counts | c2 − c3. In neutron_ways it is twice the alphas, background subtracted |
| `triton` | counts | c3 − c4. In neutron_ways it is twice the tritons, background subtracted |
| `post_triton` | counts | c4, pulses above the tritons |
| `monitor` | counts | Alphas and tritons with the background subtracted |
| `both` | counts | Alphas plus tritons, background subtracted |
| `ratio` |  | Alphas divided by tritons |
| `difference` | counts | Neutrons from the alphas minus neutrons from the tritons |
| `sigmas` |  | Difference of alphas and tritons divided by its uncertainty |
| `review` |  | 1 when this difference is 3σ or more, or when the counters do not fit together |
| `average` |  | Weighted average of the ratio |
| `slope` | 1/run | Change of the ratio from one run to the next |
| `chi2` |  | χ² of the average |
| `dof` |  | Degrees of freedom |
| `probability` |  | Probability of a χ² at least this large |
| `neutron_file` |  | Name of the neutron monitor file |
| `neutron_file_mb` | MB | Size of that file, 1 MB = 10⁶ bytes |

### Columns of trends

| Name | Unit | Meaning |
| --- | --- | --- |
| `run` |  | Run number |
| `energy` | a.u. | Median energy of the single protons |
| `time` | sample | Median arrival time of the single protons |
| `baseline` | a.u. | Average baseline |
| `noise` | a.u. | Average noise |

### Results, in root:BL2:Results

| Name | Unit | Meaning |
| --- | --- | --- |
| `rates_spec` |  | Everything that enters the lifetime fit, one row for each series. rates_gauss and rates_trap are the same for the other methods |
| `remarks_spec` |  | Reason why a series cannot be used, or what was left out |
| `peak_spec` | a.u. | Single-proton peak of each series: center, its uncertainty, σ, and 1 when the fit is good |
| `life` |  | Lifetime with the choices on the panel |
| `lifetimes` |  | The six lifetimes, three methods and two ways to count |
| `lifetime_names` |  | Method and count of each row of lifetimes |
| `leave_one` |  | Lifetime with one series left out |
| `peak_fits` |  | Gaussian fits to the peaks of one, two, three ... protons |
| `audit_name` |  | Places where a record can end up |
| `audit_records` |  | Records in each place |
| `audit_percent` | % | Part of all records in each place |
| `audit_energy` | keV | Average energy of the records in each place |
| `flag_name` |  | Kinds of events that need a second look |
| `flag_records` |  | Number of events of each kind |
| `variant_name` |  | The one choice that was changed |
| `variants` |  | Count with this change, and the difference to the count on the panel |
| `choice_name` |  | The one choice that was changed for the lifetime |
| `choices` | s | Lifetime with this change, and the difference to the lifetime on the panel |
| `scan_rise, scan_top` | samples | Rise times and flat tops of the filter scan |
| `scan_width` | % | Full width at half maximum of the single-proton peak, divided by its energy, for each filter |
| `scan_doubles` | % | Events with the energy of two protons, divided by those with one, for each filter |

### Columns of rates_spec and of the table of all series

| Name | Unit | Meaning |
| --- | --- | --- |
| `series` |  | Series number |
| `use` |  | 1 when the series is part of the lifetime fit |
| `runs` |  | Runs that are switched on |
| `pairs` |  | Runs with both files. Only these are counted |
| `openings` |  | Trap openings in these runs |
| `electrodes` |  | Grounded electrodes |
| `length_cm` | cm | Trap length |
| `trap_ms` | ms | Trapping time of one opening |
| `setting` |  | Your own value for the systematic test |
| `protons_poisson` | protons | Protons from Poisson counting |
| `protons_direct` | protons | Protons counted in the energy bands |
| `neutrons` | counts | Alphas and tritons of the four detectors, background subtracted |
| `proton_s` | s | Counting time of the protons, tp |
| `monitor_s` | s | Counting time of the neutron monitor, tn |
| `ratio_poisson` |  | Proton rate divided by the alpha and triton rate, times the nonlinearity factor. Protons from Poisson counting |
| `ratio_direct` |  | Proton rate divided by the alpha and triton rate, times the nonlinearity factor. Protons from direct counting |
| `factor` |  | Nonlinearity factor, 1 when the correction is off |
| `peak` | a.u. | Center of the single-proton peak |
| `peak_sigma` | a.u. | σ of the single-proton peak |
| `events_in_files` |  | Events in all proton files |

### Rows of life, columns of lifetimes and leave_one

| Name | Unit | Meaning |
| --- | --- | --- |
| `count_from` |  | Method and count of this row |
| `method` |  | Method, 0 maximum, 1 Gaussian fit, 2 trapezoid filter |
| `direct` |  | 0 Poisson counting, 1 direct counting |
| `intercept` |  | Value of the line at zero length, c |
| `slope` | 1/cm | Slope of the line |
| `covariance` | 1/cm | Covariance of intercept and slope |
| `chi2` |  | χ² of the line |
| `dof` |  | Degrees of freedom |
| `lifetime` | s | Neutron lifetime before the systematic corrections |
| `counting_sd` | s | Part of the uncertainty from the counting statistics |
| `monitor_sd` | s | Part of the uncertainty from the neutron monitor: Ω, ρ, σ0 and m, or ε0 |
| `proton_eff_sd` | s | Part of the uncertainty from the proton detection efficiency |
| `length_sd` | s | Part of the uncertainty from the lengths of electrodes and spacers |
| `lifetime_sd` | s | Uncertainty of the lifetime. Counting, monitor, proton efficiency and lengths are added in quadrature |
| `corrected` | s | Lifetime with the systematic corrections that are switched on |
| `systematic_sd` | s | Uncertainty of the corrections, the monitor, the proton efficiency and the lengths together |
| `corrected_sd` | s | Total uncertainty of the corrected lifetime |
| `series` |  | Number of series in the fit. In leave_one it is the series that was left out |
| `probability` |  | Probability of a χ² at least this large |

### Settings and lists, in root:BL2

| Name | Unit | Meaning |
| --- | --- | --- |
| `Set` |  | All settings as numbers. Set[%Gain] is the gain. The names are in the panel parts of this notebook |
| `SetText` |  | Settings that are texts |
| `SetRead` |  | Settings with which the loaded events were extracted |
| `SerNo` |  | Series numbers |
| `SerUse` |  | 1 when the series is part of the lifetime fit |
| `SerElec` |  | Grounded electrodes of each series |
| `SerMS` | ms | Trapping time of each series |
| `SerLen` | cm | Typed trap length, empty when it comes from the electrodes |
| `SerFirst` |  | First grounded electrode, empty when it is the one after the door |
| `SerFac` |  | Typed nonlinearity factor, empty when it comes from the trap. It needs the switch on page 5 |
| `SerSet` |  | Value for the systematic test |
| `SerNote` |  | Remark from series.csv |
| `Electrode_mm` | mm | Length of each electrode of the trap in use |
| `Spacer_mm` | mm | Length of the spacer behind each electrode |
| `Nonlinearity` |  | Factor for each number of grounded electrodes |
| `NonlinearitySD` |  | Uncertainty of these factors |
| `CorrName` |  | Names of the systematic corrections |
| `CorrSeconds` | s | Systematic corrections |
| `CorrSD` | s | Uncertainties of the corrections |
| `CorrUse` |  | 1 when a correction is switched on |
| `applied` |  | What the program does with the correction: it counts, it is off, or the same effect is corrected in another place |
| `PeakState, CountState, RateState, NeutronState` |  | Tell the program what it has to calculate again |

### Data folders inside root:BL2

| Name | Meaning |
| --- | --- |
| S9107 | All waves of series 9107 |
| Results | Rates, lifetimes and the tables of the deep count |
| Tables | Waves of the tables, one folder for each table and series |
| Traps | Lengths and factors of Mark II (T0), Mark III (T1) and another trap (T2) |
| Figures | Waves of the graphs that are open |
| Files, Lists, View | What the panel shows. The program makes them again when it needs them |

## Tables and files

### Summary table, one row for each series

| Name | Unit | Meaning |
| --- | --- | --- |
| `series` |  | Series number |
| `proton_files` |  | Number of proton files |
| `neutron_files` |  | Number of neutron monitor files |
| `proton_files_mb` | MB | Size of the proton files together, 1 MB = 10⁶ bytes |
| `neutron_files_mb` | MB | Size of the neutron monitor files together |
| `events` |  | Events in all proton files |
| `use` |  | 1 when the series is part of the lifetime fit |
| `runs_counted` |  | Runs in the count |
| `openings` |  | Trap openings in these runs |
| `grounded_electrodes` |  | Central electrodes of the trap, which are at ground |
| `door_electrodes` |  | Electrodes in the door |
| `mirror_electrodes` |  | Electrodes in the mirror |
| `trap_length_cm` | cm | Length of the central part with its spacers |
| `trap_time_ms` | ms | Trapping time of one opening |
| `total_trap_time_s` | s | Trapping time of all openings, with the extra time of the Lifetime page |
| `neutron_time_s` | s | Counting time of the neutron monitor for all openings |
| `method` |  | Where energy and time come from |
| `signal_from_us` | µs | Start of the signal window |
| `signal_to_us` | µs | End of the signal window |
| `background_from_us` | µs | Start of the background window |
| `background_to_us` | µs | End of the background window |
| `both_ends_count` |  | 1 when the last sample of a window counts as well |
| `energy_cut_low_kev` | keV | Lower end of the energy cut, empty without one |
| `energy_cut_high_kev` | keV | Upper end of the energy cut |
| `signal_counts` | counts | Events in the signal window |
| `background_counts` | counts | Events in the background window |
| `signal_counts_in_cut` | counts | Events in the signal window that are inside the energy cut |
| `background_counts_in_cut` | counts | Events in the background window that are inside the energy cut |
| `protons_net` | openings | Openings with protons after background subtraction |
| `protons_poisson` | protons | Protons from Poisson counting |
| `protons_direct` | protons | Protons counted in the energy peaks |
| `protons_per_opening` |  | Average number of protons in one opening |
| `alphas_tritons` | counts | Alphas and tritons of the four detectors, background subtracted |
| `ratio_net` |  | Proton rate divided by the alpha and triton rate, without the Poisson correction |
| `ratio_poisson` |  | Proton rate divided by the alpha and triton rate, with the Poisson correction |
| `ratio_direct` |  | Proton rate divided by the alpha and triton rate, protons from direct counting |
| `peak_kev` | keV | Position of the single-proton peak |
| `peak_sigma_kev` | keV | σ of the single-proton peak |
| `remark` |  | Reason why a series cannot be used |

### Table of the runs

| Name | Unit | Meaning |
| --- | --- | --- |
| `series` |  | Series number |
| `proton_file` |  | Name of the proton file |
| `proton_file_mb` | MB | Size of that file, 1 MB = 10⁶ bytes |
| `events` |  | Events in the proton file |
| `run` |  | Run number |
| `used` |  | 1 when the run is switched on |
| `openings` |  | Trap openings of the run |
| `neutron_file` |  | Name of the neutron monitor file |
| `neutron_file_mb` | MB | Size of that file |
| `neutron_openings` |  | Records in the neutron monitor file |
| `neutrons` | counts | Alphas and tritons of the four detectors, background subtracted |
| `spec_signal and the others` |  | The columns of count_spec and ratio_spec with the method in front, for example spec_poisson or trap_ratio_direct |

### Tables of the deep count and of the settings

| Name | Unit | Meaning |
| --- | --- | --- |
| `series` |  | Series number |
| `place` |  | Where the record ends up |
| `records` |  | Number of records |
| `percent` | % | Part of all records |
| `average_kev` | keV | Average energy |
| `choice` |  | The one choice that was changed |
| `lifetime` | s | Lifetime with this change, with the corrections that are switched on |
| `change` | s | Difference to the lifetime on the panel |
| `poisson` | protons | Protons from Poisson counting |
| `direct` | protons | Protons from direct counting |
| `poisson_change` | protons | Difference to the count on the panel |
| `direct_change` | protons | Difference to the count on the panel |
| `events` |  | Kind of event that needs a second look |
| `protons` |  | Number of protons of the peak |
| `center` | a.u. | Center of the peak |
| `sigma` | a.u. | σ of the peak |
| `counts` | counts | Events under the fitted peak |
| `height` | counts | Height of the fitted peak |
| `low` | a.u. | Start of the fitted range |
| `high` | a.u. | End of the fitted range |
| `chi2` |  | χ² of the fit |
| `dof` |  | Degrees of freedom |
| `bin` | a.u. | Bin width of the fitted spectrum |
| `setting` |  | Name of the setting, as in root:BL2:Set |
| `value` |  | Value of the setting |

### Files

| Name | Meaning |
| --- | --- |
| _1.dat | Proton file with the openings that had a pulse |
| _5.dat | Proton file with every opening |
| _6.dat | Neutron monitor file |
| BL2 analysis.pxp | Saved analysis. Open saved... brings it back |
| .csv | Table for any program, with commas between the columns |
| .itx | Table as Igor text |
| .ibw | One Igor wave |
| series.csv | Electrodes, trapping time and other values of each series. You can put it next to the data yourself |
