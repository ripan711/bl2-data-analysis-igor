# Waves and tables

Open the Data Browser to see the waves. Everything is inside `root:BL2`:

| Folder | Contents |
| --- | --- |
| `root:BL2` | Settings, series table, electrode lengths, systematic corrections |
| `root:BL2:S9107` | All waves of series 9107 |
| `root:BL2:Results` | Rates, lifetimes and the tables of the deep count |
| `root:BL2:Tables:runs_9107` and similar | Waves of the tables, one folder for each table and series |
| `root:BL2:Tables:summary` | One row for each series |
| `root:BL2:Figures` | Waves of the graphs that are open |

The waves of a series all have one point for each event, in the order of the files, so they can be plotted against each other. For example

```igor
SetDataFolder root:BL2:S9107
Display spec_fwhm vs spec_energy
ModifyGraph mode=2
```

Samples count from 0, the first sample of the waveform. The trigger is at sample 256. The unit a.u. is one count of the digitizer. Empty values are `NaN`.

Each wave has a note with its unit and meaning. Click the wave in the Data Browser to read it. A note of your own stays. [Names and symbols](Names.md) has the complete list, also for the panel and the equations.

## Every event

The first four waves appear when the table of the events is opened or saved.

| Wave | Unit | Meaning |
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

## Spec amp maximum

| Wave | Unit | Meaning |
| --- | --- | --- |
| `spec_energy` | a.u. | Maximum minus the average without the peak |
| `spec_time` | sample | Sample of the maximum, from 0 |
| `spec_baseline` | a.u. | Average of the samples away from the peak |
| `spec_peak` | a.u. | Largest sample before background subtraction |
| `spec_noise` | a.u. | RMS of these samples about their average |
| `spec_snr` |  | Energy divided by the noise |
| `spec_fwhm` | sample | Full width of the pulse at half height |
| `spec_edge` |  | Maximum lies at the edge of the search range |

Each method also has these waves, here with the names of the spec amp maximum:

| Wave | Unit | Meaning |
| --- | --- | --- |
| `spec_energy_kev` | keV | Proton energy. Made when a table is shown or saved |
| `spec_time_us` | µs | Arrival time after the trigger. Made when a table is shown or saved |
| `spec_window` |  | 1 signal window, −1 background window, 3 the sample that both windows share, 2 before the signal, 0 elsewhere |
| `spec_protons` |  | Number of protons from the energy band, 0 outside of all bands |
| `spec_class` |  | Place of the record, 1 to 16. See [The deep count](Deep_count.md) |
| `spec_timing` |  | What the event adds to the net number of openings with protons |
| `spec_direct` |  | What the event adds to direct counting |

## Gaussian fit

| Wave | Unit | Meaning |
| --- | --- | --- |
| `gauss_energy` | a.u. | Height A of the fitted Gaussian |
| `gauss_time` | sample | Center x0 of the fitted Gaussian |
| `gauss_width` | sample | Width w, equal to the square root of 2 times sigma |
| `gauss_baseline` | a.u. | Baseline y0 of the fit |
| `gauss_energy_sd` | a.u. | Its uncertainty |
| `gauss_time_sd` | sample | Its uncertainty |
| `gauss_width_sd` | sample | Its uncertainty |
| `gauss_baseline_sd` | a.u. | Its uncertainty |
| `gauss_fwhm` | sample | Full width at half maximum |
| `gauss_area` | a.u. sample | Area under the Gaussian |
| `gauss_rmse` | a.u. | RMS distance between the samples and the fit |
| `gauss_r2` |  | Coefficient of determination of the fit |
| `gauss_chi2_dof` |  | Chi squared per degree of freedom, with the spec amp noise |
| `gauss_cov_y0_a` | a.u.^2 | Covariance of y0 and A |
| `gauss_cov_y0_x0` | a.u. sample | Covariance of y0 and x0 |
| `gauss_cov_y0_w` | a.u. sample | Covariance of y0 and w |
| `gauss_cov_a_x0` | a.u. sample | Covariance of A and x0 |
| `gauss_cov_a_w` | a.u. sample | Covariance of A and w |
| `gauss_cov_x0_w` | sample^2 | Covariance of x0 and w |
| `gauss_steps` |  | Steps that the fit needed |
| `gauss_ok` |  | The fit converged to a peak inside the waveform |

## Trapezoid filter

| Wave | Unit | Meaning |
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
| `trap_falling` |  | Slope of the falling leg, -1 for a clean pulse |
| `trap_flat` |  | Slope of the flat top, 0 for a clean pulse |
| `trap_complete` |  | Both crossings lie inside the waveform |

## Runs

These waves have one point for each run: `run_number`, `run_use`, `run_records`, `run_openings`, `run_first`, `run_proton_file`, `run_neutron_file` and `run_neutron_openings`. The matrix `run_counters` has the last value of the 22 neutron monitor channels.

The matrices `count_spec`, `count_gauss` and `count_trap` have the count of each run, and `ratio_spec` and the others its rates. `monitor` has one row for each run and detector. The columns of the matrices have names, so `count_spec[3][%poisson]` is the Poisson corrected proton count of the fourth run.

## Series

`total_spec` holds the count of the whole series, for example `total_spec[%poisson]` and `total_spec[%direct_sd]`. `bands_spec` has a row for each proton band and `ranges_spec` the start and the end of each band in digitizer counts. In `root:BL2:Results`, `rates_spec` has one row for each series with everything that enters the lifetime fit, and `life` has the result.

A function of your own can use them directly:

```igor
Function TotalProtons()
    Wave rates=root:BL2:Results:rates_spec
    Make/FREE/D/N=(DimSize(rates,0)) protons=rates[p][%protons_poisson]
    return sum(protons)
End
```

## Summary of the series

One row for each series, with the method that is chosen at the time.

| Column | Unit | Meaning |
| --- | --- | --- |
| `series` |  | Series number |
| `proton_files`, `neutron_files` |  | Number of files |
| `proton_files_mb`, `neutron_files_mb` | MB | Size of these files together, 1 MB = 10⁶ bytes |
| `events` |  | Events in all proton files |
| `use` |  | The series is part of the lifetime fit |
| `runs_counted` |  | Runs in the count |
| `openings` |  | Trap openings in these runs |
| `grounded_electrodes` |  | Central electrodes of the trap, which are at ground |
| `trap_length_cm` | cm | Length of the central part with its spacers |
| `trap_time_ms` | ms | Trapping time of one opening |
| `total_trap_time_s` | s | Trapping time of all openings, with the extra time of the Lifetime page |
| `neutron_time_s` | s | The same for the neutron monitor |
| `method` |  | Where energy and time come from |
| `signal_from_us`, `signal_to_us` | µs | Signal window |
| `background_from_us`, `background_to_us` | µs | Background window |
| `both_ends_count` |  | The last sample of a window counts as well |
| `energy_cut_low_kev`, `energy_cut_high_kev` | keV | Energy cut, empty without one |
| `signal_counts`, `background_counts` |  | Events in the two windows |
| `signal_counts_in_cut`, `background_counts_in_cut` |  | Those of them inside the energy cut |
| `protons_net` |  | Openings with protons after background subtraction |
| `protons_poisson` |  | Protons from Poisson counting |
| `protons_direct` |  | Protons counted in the energy peaks |
| `protons_per_opening` |  | Average number of protons in one opening |
| `alphas_tritons` |  | Alphas and tritons of the four detectors, background subtracted |
| `ratio_net`, `ratio_poisson`, `ratio_direct` |  | Proton rate divided by the alpha and triton rate |
| `peak_kev`, `peak_sigma_kev` | keV | Position and σ of the single-proton peak |
| `remark` |  | Reason why a series cannot be used |

A column that ends with `_sd` is the uncertainty of the one before it.
