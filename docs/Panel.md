# Using the panel

The panel opens by itself when the procedures are compiled for the first time in an experiment. **BL2 > Open the analysis panel** brings it back when it was closed. The top row holds the choices that every page uses:

| Menu | Choice |
| --- | --- |
| Series | The series that the plots and the count show |
| Energy and time from | Spec amp maximum, Gaussian fit or trapezoid filter |
| Protons counted by | Poisson counting from the timing spectrum, or direct counting from the energy spectrum |
| Units | keV, digitizer counts or volts, and µs, time bins or samples |

A change of any setting goes through the whole analysis at once: the counts, the plot, the four numbers at the bottom and the lifetime. Work is done again only where it is needed. A new time window needs a new count, but not a new extraction.

**BL2 > First tour** shows five plots with a few words about each of them, from one pulse to the lifetime. It opens the example when no data are loaded.

**Names...** opens the notebook [Names and symbols](Names.md) at the page that is on the screen, and **BL2 > Names and symbols** opens it at the start. Rest the mouse on a control to see a tip with its meaning and the name of its setting. **Size...** makes the panel larger or smaller. The arrows next to the plot menu go through the plots of the page. **Map colors** goes through five color tables. **Open as a graph** makes an independent copy of the plot.

## 1 Files

[![Files page](images/panel_files.png)](images/panel_files.png)

- The menu at the top says where the data are: **This computer**, **External drive** or **Google Drive**. The next window opens there. See [Google Drive and external drives](Google_Drive.md).
- **Choose a folder...** looks for `.dat` files in the folder and in the folders inside it. **Choose files...** takes single files.
- **Protons _** and **Neutrons _** are the endings of the two file types, `_1` and `_6` at the start. Type 5 for the `_5` files with every opening.
- The menu next to them reads both files of each run, only the proton files or only the neutron files.
- The upper list has the series, the lower one the runs of the selected series. The check marks decide what is read. A run with a damaged or missing file says so in its last column.
- **Only runs** takes a text such as `1-50, 60, 75-80`. **At most** limits the number of runs of each series, and 0 means no limit.
- **Read the files** extracts all events with the chosen methods. The progress window has a Stop button.
- A run is left out if a running count of its neutron file goes down or if it has more events than trap openings. A message names these runs, and the report lists them.
- **Keep the series read before, and add the new ones** is on at the start. Read the folder of one series, then the folder of the next. A series that is read again replaces its old version. Switch it off to start again with the new files only. The new files need the same methods and the same waveform settings as the ones before, and the panel says so when they differ.
- After a finished analysis was opened, the two lists show the series and runs that are loaded. Click a series to choose it. The last column says if the waveform files of a run are on this computer.
- **Example data** opens the synthetic data that come with the program, or downloads them. **Make data...** makes new ones. See [below](#synthetic-data).
- **BL2 > Remove the chosen series...** takes one series out of the experiment.
- **Add a method** extracts one more method for the events that are loaded. The other results stay.

If **Save the analysis after reading** is on, everything goes to the folder `BL2 analysis` next to the data. When the data are on Google Drive, the folder is made in the Documents folder of this computer, because a Drive can be shared with other people.

## 2 Waveforms

[![Waveforms page](images/panel_waveforms.png)](images/panel_waveforms.png)

**Previous** and **Next** go through the events, all of them or only one kind, for example the openings with two protons or the pulses at the end of the digitizer range. The plot shows the event with the settings of this page, before anything else changes. **Extract again** uses the new settings for all events. The button says when the settings are newer than the events.

**Scan the energy filter** tries every pair of rise time and flat top and shows the width of the single-proton peak for each.

## 3 Protons

The program counts the protons in two ways. Both use the same time windows, and both subtract the background window.

| Count | How it works |
|:--|:--|
| Poisson counting | Events in the proton window minus the background, from the timing spectrum. It uses all energies. An event with two protons is still one event, so the Poisson correction adds the missing ones |
| Direct counting | The energy spectrum of the proton window minus the one of the background window. Two protons have twice the energy, so each energy band counts 1, 2, 3 ... protons. No Poisson correction is needed |

The two cards at the bottom show both sums. **How it counts...** opens a notebook page that goes through both ways step by step: the 2D plot, its projection on the time axis for Poisson counting, and the projection of each time window on the energy axis for direct counting. The page uses synthetic series 9107 of the example data, or synthetic events of its own when the example is not loaded. It never shows a measured series.

The two colored lines at the bottom of the settings give the events in the proton window and in the background window, and with an energy cut also those inside the cut.

[![Protons page](images/panel_protons.png)](images/panel_protons.png)

- The first menu has the time windows of the standard analysis v0.4 and of my selection from 2023. The trapezoid filter has the same windows 140 samples earlier, and a third choice that starts when the door opens.
- **Count both end samples (standard analysis)** includes the first and the last sample of each window. Switch it off only to compare with a count that leaves the last sample out.
- **No energy cut** uses all energies. **Energy cut** keeps only the energies that you type, and it works on direct counting. The same energies are used in the proton window and in the background window, so the background is subtracted correctly. Poisson counting uses the full timing spectrum, as in the standard analysis v0.4. Check **also Poisson counting** if it should use the cut too.
- The bands for one, two, three and more protons come from the peak position of this series, of all series, or from your own ranges.

**Your own bands.** Choose **My own bands**, or press **Band table...** at any time. A small window shows the start and the end of every band with the openings and the protons in it. Click a number, type a new one, and the counts, the plots and the lifetime follow at once. A band can be added, removed or left empty. **Between the peaks** goes back to the bands of the program.

The bands can also be typed on the page, here in keV:

| Text | Meaning |
|:--|:--|
| `10,30,50,70` | Three bands that touch: 10 to 30, 30 to 50 and 50 to 70 keV |
| `10-28,32-48,52-70` | A range for each band. The events in the gaps are not counted as protons |
| `10-28,-,52-70` | No band for two protons |

The table and the text box use the energy unit at the top of the panel, keV, a.u. or V. The settings keep the bands in keV, so a change of the unit does not change the count.

The bands and the energy cut belong to direct counting. The two filled windows on the map go from the start to the end of the cut, and a broken outline shows the windows of Poisson counting over all energies. Without a cut both go over all energies. The broken lines in the proton window are the ends of the bands.

A band counts an event at its start and not at its end, so an event on the line between two bands is counted once. The two time windows are different: with **Count both end samples** the sample where they meet is in both, as in the standard analysis. Such an event is added once and subtracted once, so it does not change the background-subtracted count.
- **Am-241...** fits the 59.54 keV line in a histogram and offers the new gain.

The windows, the cut and the bands can also be drawn with the mouse. Select a box in the map or a spectrum, click inside it and choose one of the BL2 lines in the menu. **BL2: list the events inside** makes a table of the events in the box.

## 4 Neutrons

[![Neutrons page](images/panel_neutrons.png)](images/panel_neutrons.png)

The list shows each run with its protons, its alphas and tritons, and the largest difference between the two in units of its uncertainty. Take the check mark away to leave a run out. **Leave out 3σ runs** does it for all runs with a difference of three standard deviations or more. With 100 runs and four detectors, one of them is expected by chance.

## 5 Trap and series

[![Trap and series page](images/panel_trap.png)](images/panel_trap.png)

The data files do not say which trap was used, how many electrodes were grounded, or how long the protons were trapped. The lifetime needs these values, so the program asks for them when **Read the files** meets a new series:

| Question | Example |
| --- | --- |
| Trap | Mark II, Mark III or another one |
| Electrodes in the door and in the mirror | 3 and 3 |
| Central (grounded) electrodes, one number for each series | 9, 8, 7 |
| Trapping time in ms, one number for all or one for each series | 20 |

A box can stay empty and be filled in later. The program remembers the answers, and a file `series.csv` next to the data can hold them too, see [Data format](Data_format.md).

On this page every value can be changed. Click a cell of the series table, or press **Enter for all series...** to see the questions again. The plot draws the door, the grounded electrodes and the mirror. Without the number of electrodes they are all gray, and without the trapping time there is no rate and no lifetime. The number of electrodes in the mirror is for the drawing and the summary table. It does not enter the trap length.

**Lengths of the trap...** opens a window with everything that belongs to the trap in use: the nominal electrode and spacer, the electrodes in the door and in the mirror, the measured length of each electrode and spacer, and the nonlinearity factors. Click a number to change it, or copy two columns from a spreadsheet and press **Paste two columns**. **Use these values** puts them into the analysis, and all lengths, ratios and lifetimes follow. **Standard values** fills the window with the original numbers again. Each trap keeps its own values.

| Trap | Measured lengths | Nominal electrode and spacer |
| --- | --- | --- |
| Mark II | Table I of Nico et al., Phys. Rev. C 71, 055502 (2005) | 18.6 mm and 3 mm |
| Mark III | Empty, because they are blinded until the end of BL2 | 26.6 mm and 4.8 mm |
| Other | Empty, for your own trap | Your own numbers |

The menu next to the trap chooses between measured and nominal lengths. A length typed into the series table replaces the one from the trap, and 0 brings it back. The column **First** is the first grounded electrode, when it is not the one after the door.

## 6 Lifetime

[![Lifetime page](images/panel_lifetime.png)](images/panel_lifetime.png)

The extra times, the deposit and the solid angle enter the fit. The menu **ε0 and v0 from** has three choices: the BL2 standard analysis v0.4, which is used at the start, Nico et al. 2005, and your own values. The third one opens the window for typing, and your numbers are kept when you switch to another set and back. **Constants and efficiencies...** opens all values that turn the slope into the lifetime, with their uncertainties: the deposit, the solid angle, the ⁶Li cross section and atomic weight, Avogadro's number, the thermal neutron velocity, the efficiency of the neutron monitor and the proton detection efficiency. A monitor efficiency from another measurement, such as the Alpha-Gamma device, can be typed directly. **Use these values** starts the new calculation.

No correction is on at the start, neither the nonlinearity on page 5 nor a row of the table here. The result then follows only from the counts, the times, the trap lengths and the constants.

The table takes the systematic corrections in seconds. A positive value makes the lifetime longer. A correction counts when its check mark is on. Click a name or a number to change it. Type your own correction into the last line, and delete the name of a row to take it away.

Each effect is corrected once, and the last choice counts:

- The nonlinearity can be corrected with the factors on page 5 or with a row of the table. Switching one on switches the other off.
- Two rows with the same name cannot both be on.
- Protons that scatter back are part of the proton detection efficiency εp. The row for them is off when εp is not 1.

The panel says when it switches something off. The line **Corrections** of the result names what is applied, and the report lists every row. The program knows an effect by its name, so give a new row a clear one.

The plot **Lifetime with one choice changed** shows how much the lifetime moves with the other set of constants, with nominal or measured lengths, with or without the nonlinearity factors, without the table, with the other proton count and with the other two methods. It changes nothing in the analysis.

The systematic test plots a result against the setting of each series, for example the mirror voltage. Enter the values in the column **Setting** of the series table.

## 7 Deep count

[![Deep count page](images/panel_deep_count.png)](images/panel_deep_count.png)

The list has the whole count of one series from the trap openings to the neutrons in the trap. [The deep count](Deep_count.md) explains it.

## 8 Tables and saving

[![Tables and saving page](images/panel_tables.png)](images/panel_tables.png)

Thirteen tables can be shown and saved, as a comma separated file or as an Igor text file. Series, file name, file size and number of events come first, then the counts.

Each series has its own window for the events, the runs and the neutron counts, for example `BL2Table_runs_9107`. After reading they are ready under **Windows > Tables**. **Summary, one row for each series** has the files, trap, times, windows, counts, uncertainties and ratios of all series for the chosen method. **Save the whole analysis...** writes everything into one folder:

| File | Contents |
| --- | --- |
| `BL2 analysis.pxp` | All waves, settings and results. **Open saved...** brings them back |
| `events_9107.csv` | One row for every event of a series |
| `runs_9107.csv`, `neutrons_9107.csv` | One row for every run, and for every run and detector |
| `records_9107.csv`, `flags_9107.csv`, `peaks_9107.csv` | The deep count of a series |
| `summary.csv` | One row for each series with the chosen method |
| `series.csv`, `lifetimes.csv` | Every series with every method, and the six lifetimes |
| `choices.csv` | The lifetime with one choice changed at a time |
| `corrections.csv`, `settings.csv` | What the analysis used |
| `report.txt` | The whole count in words |

Igor's own File > Save Experiment keeps everything as well, with the open graphs.

## Two styles of the energy and time map

The plot menu has the map twice. **Arrival time against energy with both spectra** shows the energy spectrum above the map and the time spectrum on its right, with the same axes. **Arrival time against energy, map alone** gives the whole space to the map. Both follow the windows, the cut, the bands and the map colors. The box in the corner gives the events in the proton window and in the background window, and with an energy cut also those inside the cut. The first card at the bottom of every page has the two numbers too. The same numbers are saved as `signal_counts` and `background_counts` in the series summary, those inside the cut as `signal_counts_in_cut` and `background_counts_in_cut`, and all of them for each run in the run table.

## Plots for a paper

**Energy and time in 3-D** draws the map of the series as a surface. Energy, time and counts have their own axes, and the counts are on a logarithmic scale. Drag it with the mouse to turn it.

Open the plot as a graph and double-click what should change. **BL2 > Edit the front graph** has shortcuts for the title, the axes, a curve, colored areas, lines, text and the key. The shape and the resolution of saved pictures are on the last page. PDF and SVG files stay sharp at any size.

**BL2 > Plot any waves** makes new plots from the tables. The menu **Events** limits a plot of the event table to one kind of event, for example the ones with two steps in the preamp signal.

## Synthetic data

**Example data** opens the finished analysis of 700 runs or reads the raw files of 14 of them. The program looks for the folder `example_data` next to itself, in the two folders above and next to the experiment. If it is somewhere else, choose **Find the folder on this computer** once, and the program keeps the place. The data can also be downloaded from here. Without internet in Igor, save `example_data.zip` from the release page next to the program, and **Example data** unpacks it.

**Make data...** writes new files for seven trap lengths with 3 to 9 electrodes, 10,000 trap openings in each run. You choose the number of runs, the lifetime to put in and the trapping time. The files go into the folder `synthetic_data` next to the program and have the format of the experiment. The panel reads them with all three methods and compares the result with the lifetime that was put in.

| Runs for each trap length | Space on the disk | Typical error of the lifetime |
| ---: | ---: | ---: |
| 2 | 55 MB | 48 s |
| 10 | 270 MB | 22 s |
| 100 | 2.7 GB | 7 s |

Each time the data are new, like a second measurement. The next set replaces the files of the last one.
