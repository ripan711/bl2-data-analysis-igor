#pragma TextEncoding = "UTF-8"
#pragma rtGlobals=3
#pragma IgorVersion=9.00

// BL2 data analysis in Igor Pro, version 9.8
// Ripan Biswas
//
// Reads the BL2 proton and neutron monitor files, extracts the energy and the time of
// every proton event in three ways, counts the protons and the neutrons, and fits the
// neutron lifetime. Chapter 6 of my dissertation explains the physics.
//
// Everything lives in the data folder root:BL2. Each series has a folder of its own,
// for example root:BL2:S9107, with one wave for every quantity of every event.
// Energies are in digitizer counts and times in samples until they are displayed.

Menu "BL2"
    "Open the analysis panel/1", BL2Do("open")
    "Open the example data...", BL2Do("example")
    "Make synthetic data...", BL2Do("make")
    "Download the synthetic data", BL2Do("download")
    "-"
    "Energy bands of the protons...", BL2Do("bandTable")
    "Plot any waves...", BL2Do("custom")
    "Edit the front graph...", BL2Do("tools")
    "New graph from the panel", BL2Do("newGraph")
    "Energy and time as a 3-D surface", BL2Do("surface")
    "-"
    "Full report of the count", BL2Do("report")
    "Save the whole analysis...", BL2Do("saveAll")
    "Open a saved analysis...", BL2Do("openAll")
    "Save all plots...", BL2Do("savePlots")
    "Remove the chosen series...", BL2Do("removeSeries")
    "-"
    "Fit an Am-241 histogram...", BL2Do("americium")
    "Panel size...", BL2Do("panelSize")
    "-"
    "First tour", BL2Do("tour")
    "How the protons are counted", BL2Do("countPage")
    "Names and symbols", BL2Do("names")
    "Run the numerical checks", BL2Do("checks")
    "Save the pictures of the guide", BL2Do("pictures")
End

// Select a box in any BL2 graph with the mouse and click inside it.
Menu "GraphMarquee"
    "-"
    "BL2: use as signal window", BL2FromBox("signal")
    "BL2: use as background window", BL2FromBox("background")
    "BL2: use as energy cut", BL2FromBox("cut")
    "BL2: use as proton band...", BL2FromBox("band")
    "BL2: list the events inside", BL2FromBox("list")
    "BL2: color this area", BL2FromBox("area")
    "BL2: color the full height", BL2FromBox("tall")
    "BL2: write here", BL2FromBox("text")
End

Constant BL2Samples=2048
Constant BL2Words=4104
Constant BL2RecordBytes=8208
Constant BL2Channels=22
Constant BL2AmKeV=59.54
Constant BL2Avogadro=6.02214076e23
Constant BL2MaxBands=8

StrConstant BL2Base="root:BL2:"
StrConstant BL2Tags="spec;gauss;trap;"
StrConstant BL2Names="Spec amp maximum;Gaussian fit;Trapezoid filter;"

// Columns that each method writes for every event. docs/Waves.md explains them.
StrConstant BL2SpecCols="spec_energy;spec_time;spec_baseline;spec_peak;spec_noise;spec_snr;spec_fwhm;spec_edge;"
StrConstant BL2GaussCols="gauss_energy;gauss_time;gauss_width;gauss_baseline;gauss_energy_sd;gauss_time_sd;gauss_width_sd;gauss_baseline_sd;gauss_fwhm;gauss_area;gauss_rmse;gauss_r2;gauss_chi2_dof;gauss_cov_y0_a;gauss_cov_y0_x0;gauss_cov_y0_w;gauss_cov_a_x0;gauss_cov_a_w;gauss_cov_x0_w;gauss_steps;gauss_ok;"
StrConstant BL2TrapCols="trap_energy;trap_time;trap_baseline;trap_maximum;trap_maximum_sample;trap_level;trap_first;trap_last;trap_first_exact;trap_last_exact;trap_middle;trap_time_maximum;trap_time_height;trap_noise;trap_filter_noise;trap_snr;trap_drift;trap_undershoot;trap_pulses;trap_gap;trap_rising;trap_falling;trap_flat;trap_complete;"
StrConstant BL2EventCols="event_run;event_index;event_row;event_stamp;event_prestamp;event_spec_rail;event_preamp_rail;"

// One number for each run or for the whole series.
StrConstant BL2CountCols="run;openings;events;not_found;signal;background;net;net_sd;poisson;poisson_sd;direct;direct_sd;early;later;rails;between;below;above;cut_out;signal_cut;background_cut;"
StrConstant BL2BandCols="protons;low;high;signal;background;net;net_sd;counted;counted_sd;expected;"
StrConstant BL2RateCols="series;use;runs;pairs;openings;electrodes;length_cm;trap_ms;setting;protons_poisson;protons_poisson_sd;protons_direct;protons_direct_sd;neutrons;neutrons_sd;proton_s;monitor_s;ratio_poisson;ratio_poisson_sd;ratio_direct;ratio_direct_sd;factor;factor_sd;peak;peak_sd;peak_sigma;"
StrConstant BL2MonitorCols="run;detector;openings;c1;c2;c3;c4;pre_alpha;alpha;triton;post_triton;monitor;monitor_sd;ratio;ratio_sd;sigmas;review;index;"

// Where a record ends up. Every record of a counted run gets exactly one of these.
StrConstant BL2ClassNames="1 proton in the signal window;2 protons in the signal window;3 protons in the signal window;4 protons in the signal window;5 protons in the signal window;6 protons in the signal window;7 protons in the signal window;8 protons in the signal window;Signal window, below the lowest band;Signal window, above the bands or in a gap;Signal window, taken out by the energy cut;Background window only;Before the signal window;After the background window;Between the two windows;No pulse found;"

// Settings. Each one has a name, so a formula reads Set[%Gain].

Function/S BL2SettingList()
    String sd=""
    // Files
    sd+="EndRule=1;CutRule=1;WindowRule=1;ProtonType=1;NeutronType=6;What=0;MaxRuns=0;DoSpec=1;DoGauss=1;DoTrap=1;AutoSave=1;KeepOld=1;SaveText=1;SaveIgor=0;"
    // Digitizer
    sd+="SampleUS=0.1;Trigger=256;Openings=10000;RangeV=4;"
    // Spec amp maximum
    sd+="SearchA=0;SearchB=2048;Guard=360;"
    // Gaussian fit
    sd+="FitWhole=1;HalfRange=250;StartW=90;MinW=20;MaxW=400;MaxSteps=60;"
    // Trapezoid filter
    sd+="BaseA=50;BaseB=400;Decay=700;ERise=140;ETop=80;TRise=60;TTop=0;Cross=70;TimeRef=0;"
    // What is on the screen
    sd+="Series=0;Method=0;CountBy=0;DataPlace=0;EnergyUnit=0;TimeUnit=0;Page=0;PanelScale=1;"
    sd+="LogCounts=1;EnergyBin=0.25;EnergyWide=200;EnergyNear=100;TimeBin=4;MapBin=8;MapWide=0;Colors=0;Labels=1;"
    // Counting, first for all methods and then for each of them
    sd+="IncludeStop=1;BandLowest=0.3;BandNumber=4;"
    sd+="SigA_spec=586;SigB_spec=906;BkgA_spec=906;BkgB_spec=1226;PreA_spec=226;PreB_spec=546;"
    sd+="SigA_gauss=586;SigB_gauss=906;BkgA_gauss=906;BkgB_gauss=1226;PreA_gauss=226;PreB_gauss=546;"
    sd+="SigA_trap=446;SigB_trap=766;BkgA_trap=766;BkgB_trap=1086;PreA_trap=86;PreB_trap=406;"
    sd+="Cut_spec=0;CutLow_spec=0;CutHigh_spec=65536;Bands_spec=0;"
    sd+="Cut_gauss=0;CutLow_gauss=0;CutHigh_gauss=65536;Bands_gauss=0;"
    sd+="Cut_trap=0;CutLow_trap=0;CutHigh_trap=65536;Bands_trap=0;"
    // Energy scale
    sd+="Gain=50.376512395;Scale_spec=0;Scale_gauss=0;Scale_trap=1;Value_spec=0;Value_gauss=0;Value_trap=0;"
    // Neutron monitor and rates
    sd+="PostScale=1;ExtraP=94;ExtraN=200;Density=39.3;DensitySD=0.1;Solid=4.196;SolidSD=0.004;"
    sd+="Sigma=938.5;SigmaSD=1.3;Mass=6.01512289;MassSD=1e-8;Avogadro=6.02214076;V0=2200;Eps0=0;Eps0SD=0;EffP=1;EffPSD=0;"
    // Trap
    sd+="Trap=0;ElectrodeMM=18.6;SpacerMM=3;Door=3;MirrorEl=3;LengthSD=0;LengthFrom=0;Nonlinear=0;"
    // Waveform page, systematic test and pictures
    sd+="Event=0;EventKind=0;PileEvents=1000;TestX=0;TestY=0;Detector=1;HistoryRun=0;ScanEvents=1000;"
    sd+="PictureKind=0;PictureDPI=300;PictureSize=0;"
    return sd
End

Function/S BL2TextList()
    return "RunText=~Edges_spec=~Edges_gauss=~Edges_trap=~TestName=Trap setting~SaveFolder=~SourceFolder=~ScanRise=80,100,120,140,160,180~ScanTop=40,60,80,100,120~"
End

Function BL2Setup()
    NewDataFolder/O root:BL2
    DFREF base=root:BL2
    Wave/Z have=base:Set
    if(WaveExists(have))
        // An experiment that was made with an older version gets the settings that it lacks.
        if(FindDimLabel(have,0,"EndRule")<0 || FindDimLabel(have,0,"MirrorEl")<0 || FindDimLabel(have,0,"CutRule")<0 || FindDimLabel(have,0,"WindowRule")<0)
            BL2Complete()
            BL2Touch()
        endif
        return 0
    endif
    DFREF old=GetDataFolderDFR()
    SetDataFolder base
    BL2Defaults()
    BL2TextDefaults()
    Variable/G changes=1,ready=0,plotCount=0
    String/G statusLine="Choose the folder with your .dat files, or open the example data.",plotKey="welcome"
    Make/O/D/N=3 peakState=0,countState=0,rateState=0,neutronState=0
    NewDataFolder/O View
    NewDataFolder/O Results
    NewDataFolder/O Files
    NewDataFolder/O Lists
    Variable/G root:BL2:Files:shownSeries=0
    Make/O/D/N=0 SerNo,SerUse,SerElec,SerMS,SerSet,SerFirst,SerLen,SerFac
    Make/O/T/N=0 SerNote
    BL2UseTrap(0)
    BL2CorrectionDefaults()
    SetDataFolder old
    return 1
End

Function BL2Defaults()
    String list=BL2SettingList(),item
    Variable i,n=ItemsInList(list)
    Make/O/D/N=(n) Set
    for(i=0;i<n;i+=1)
        item=StringFromList(i,list)
        SetDimLabel 0,i,$(StringFromList(0,item,"=")),Set
        Set[i]=str2num(StringFromList(1,item,"="))
    endfor
    return n
End

Function BL2TextDefaults()
    String list=BL2TextList(),item
    Variable i,n=ItemsInList(list,"~")
    Make/O/T/N=(n) SetText
    for(i=0;i<n;i+=1)
        item=StringFromList(i,list,"~")
        SetDimLabel 0,i,$(StringFromList(0,item,"=")),SetText
        SetText[i]=StringFromList(1,item,"=")
    endfor
    return n
End

Function BL2MaxElectrodes()
    return 41
End

Function BL2CorrectionDefaults()
    DFREF base=root:BL2
    Make/O/T/N=5 base:CorrName/WAVE=n
    n={"Neutron absorption in the monitor foil","Neutron losses in the silicon wafer","Trap nonlinearity","Proton backscatter","Neutron beam halo"}
    Make/O/D/N=5 base:CorrSeconds/WAVE=a=0,base:CorrSD/WAVE=b=0,base:CorrUse/WAVE=c=0
    return 0
End

// Small helpers

// The folder that a symbolic path points to. NewPath itself does not tell it.
Function/S BL2PathFolder(String name)
    PathInfo $name
    return SelectString(V_flag,"",S_path)
End

Function/S BL2Tag(Variable m)
    return StringFromList(m,BL2Tags)
End

Function/S BL2MethodName(Variable m)
    return StringFromList(m,BL2Names)
End

// The same inside a sentence.
Function/S BL2MethodWord(Variable m)
    return StringFromList(m,"spec amp maximum;Gaussian fit;trapezoid filter;")
End

// A setting that belongs to one method, such as SigA for the trapezoid filter.
Function BL2Of(String key,Variable m)
    Wave Set=root:BL2:Set
    return Set[%$(key+"_"+BL2Tag(m))]
End

Function BL2PutOf(String key,Variable m,Variable value)
    Wave Set=root:BL2:Set
    Set[%$(key+"_"+BL2Tag(m))]=value
    return value
End

Function BL2Whole(Variable value,Variable low,Variable high)
    return numtype(value)==0 && value==round(value) && value>=low && value<=high
End

Function BL2Fail(String reason)
    DoAlert/T="BL2" 0,reason
    return -1
End

Function BL2Status(String message)
    SVAR/Z line=root:BL2:statusLine
    if(SVAR_Exists(line))
        line=message
    endif
    if(WinType("BL2Panel"))
        TitleBox footer,win=BL2Panel,title=BL2Clip(message,170)
        DoUpdate/W=BL2Panel
    endif
    return 0
End

Function/S BL2Clip(String text,Variable length)
    if(strlen(text)<=length)
        return text
    endif
    return text[0,length-4]+"..."
End

Function BL2Labels(Wave w,Variable dim,String list)
    Variable i
    for(i=0;i<ItemsInList(list);i+=1)
        SetDimLabel dim,i,$(StringFromList(i,list)),w
    endfor
    return 0
End

Function BL2LabelsText(Wave/T w,Variable dim,String list)
    Variable i
    for(i=0;i<ItemsInList(list);i+=1)
        SetDimLabel dim,i,$(StringFromList(i,list)),w
    endfor
    return 0
End

Function/DF BL2Folder(Variable series)
    DFREF d=$(BL2Base+"S"+num2istr(series))
    return d
End

Function/DF BL2Results()
    DFREF d=root:BL2:Results
    return d
End

// Position of a series in the series table, or -1.
Function BL2SeriesRow(Variable series)
    Wave no=root:BL2:SerNo
    Variable i
    for(i=0;i<numpnts(no);i+=1)
        if(no[i]==series)
            return i
        endif
    endfor
    return -1
End

// Something changed that the counts depend on.
Function BL2Touch()
    NVAR changes=root:BL2:changes
    changes+=1
    return changes
End

Function BL2HasMethod(Variable m)
    Wave no=root:BL2:SerNo
    Variable i
    for(i=0;i<numpnts(no);i+=1)
        DFREF sd=BL2Folder(no[i])
        Wave/Z w=sd:$(BL2Tag(m)+"_energy")
        if(WaveExists(w))
            return 1
        endif
    endfor
    return 0
End

Function BL2HasProtons(Variable series)
    DFREF sd=BL2Folder(series)
    if(DataFolderRefStatus(sd)==0)
        return 0
    endif
    Wave/Z w=sd:event_run
    if(!WaveExists(w))
        return 0
    endif
    return numpnts(w)>0
End

Function BL2HasNeutrons(Variable series)
    DFREF sd=BL2Folder(series)
    if(DataFolderRefStatus(sd)==0)
        return 0
    endif
    Wave has=sd:run_neutron
    return numpnts(has)>0 && WaveMax(has)>0
End

// Put the values of one wave behind those of another.
ThreadSafe Function BL2Append(Wave w,Wave more)
    Variable n=numpnts(w),k=numpnts(more)
    if(k>0)
        Redimension/N=(n+k) w
        w[n,n+k-1]=more[p-n]
    endif
    return n+k
End

// Value below which the fraction q of a wave lies, with a straight line between points.
ThreadSafe Function BL2Quantile(Wave w,Variable q)
    Variable n=numpnts(w)
    if(n==0)
        return NaN
    endif
    Make/FREE/D/N=(n) v=w[p]
    Sort v,v
    Variable at=q*(n-1),low=floor(at),high=min(n-1,low+1)
    return v[low]+(at-low)*(v[high]-v[low])
End

// Probability to find a larger chi squared.
Function BL2PValue(Variable chi2,Variable dof)
    if(numtype(chi2+dof)!=0 || dof<=0)
        return NaN
    endif
    return gammq(dof/2,chi2/2)
End

// Text of a value and its error with the digits that the error allows.
Function/S BL2PM(Variable value,Variable error)
    String sd,f
    if(numtype(value)!=0)
        return "not available"
    endif
    if(numtype(error)!=0 || error<=0)
        sprintf sd,"%.5g",value
        return sd
    endif
    Variable digits=1-floor(log(error))
    if(digits<=0)
        return BL2Big(value)+" ± "+BL2Big(error)
    endif
    digits=min(digits,8)
    f="%."+num2istr(digits)+"f ± %."+num2istr(digits)+"f"
    sprintf sd,f,value,error
    return sd
End

// Numbers with commas read better on a plot.
Function/S BL2Big(Variable value)
    if(numtype(value)!=0)
        return "not available"
    endif
    String digits,out=""
    sprintf digits,"%.0f",abs(value)
    Variable i,n=strlen(digits)
    for(i=0;i<n;i+=1)
        if(i>0 && mod(n-i,3)==0)
            out+=","
        endif
        out+=digits[i]
    endfor
    return SelectString(value<0,"","-")+out
End

// Find the files

// Every .dat file below a folder, with its series, run, type and number of records.
Function BL2Scan(String folder)
    DFREF f=root:BL2:Files
    Make/O/D/N=0 f:fSeries/WAVE=a,f:fRun/WAVE=b,f:fType/WAVE=c,f:fRecords/WAVE=d
    Make/O/T/N=0 f:fPath/WAVE=ft,f:fProblem/WAVE=u
    BL2ScanInto(folder,0)
    return BL2ScanDone()
End

Function BL2ScanInto(String folder,Variable level)
    if(level>6)
        return 0
    endif
    String name="BL2scan"+num2istr(level),list,item
    NewPath/O/Q/Z $name,folder
    if(V_flag)
        return -1
    endif
    Variable i
    list=IndexedFile($name,-1,".dat")
    for(i=0;i<ItemsInList(list);i+=1)
        item=StringFromList(i,list)
        BL2AddFile(folder+item)
    endfor
    list=IndexedDir($name,-1,0)
    for(i=0;i<ItemsInList(list);i+=1)
        item=StringFromList(i,list)
        BL2ScanInto(folder+item+":",level+1)
    endfor
    KillPath/Z $name
    return 0
End

// A name such as s_0900_r_000017_1.dat holds the series, the run and the file type.
Function BL2AddFile(String path)
    String s1,s2,s3,leaf=ParseFilePath(0,path,":",1,0)
    SplitString/E="(?i)^s_([0-9]+)_r_([0-9]+)_([0-9]+)[.]dat$" leaf,s1,s2,s3
    if(V_flag!=3)
        return 0
    endif
    DFREF f=root:BL2:Files
    Wave a=f:fSeries,b=f:fRun,c=f:fType,d=f:fRecords
    Wave/T ft=f:fPath,u=f:fProblem
    Variable n=numpnts(a)
    Redimension/N=(n+1) a,b,c,d,ft,u
    a[n]=str2num(s1)
    b[n]=str2num(s2)
    c[n]=str2num(s3)
    ft[n]=path
    return 1
End

// Sizes tell how many records a file holds and whether it is complete.
Function BL2ScanDone()
    DFREF f=root:BL2:Files
    Wave Set=root:BL2:Set
    Wave a=f:fSeries,b=f:fRun,c=f:fType,d=f:fRecords
    Wave/T ft=f:fPath,u=f:fProblem
    Variable i,n=numpnts(a),bytes,unit
    for(i=0;i<n;i+=1)
        GetFileFolderInfo/Q/Z ft[i]
        bytes=V_flag==0 ? V_logEOF : -1
        u[i]=""
        unit=0
        if(c[i]==Set[%NeutronType])
            unit=4*BL2Channels
        elseif(c[i]==Set[%ProtonType] || c[i]==1 || c[i]==5)
            unit=BL2RecordBytes
        endif
        d[i]=0
        if(bytes<0)
            u[i]="cannot be opened"
        elseif(unit>0)
            d[i]=floor(bytes/unit)
            if(d[i]*unit!=bytes)
                u[i]="has "+num2istr(bytes-d[i]*unit)+" bytes left over after "+num2istr(d[i])+" records"
            elseif(c[i]==Set[%NeutronType] && d[i]==0)
                u[i]="is empty"
            endif
        endif
    endfor
    if(n>1)
        Sort {a,b,c,ft},a,b,c,ft,d,u
        for(i=1;i<n;i+=1)
            if(a[i]==a[i-1] && b[i]==b[i-1] && c[i]==c[i-1])
                u[i]="is a second copy of the same run"
            endif
        endfor
    endif
    BL2Pairs()
    return n
End

// One row for each run with its proton file and its neutron file.
Function BL2Pairs()
    DFREF f=root:BL2:Files
    Wave Set=root:BL2:Set
    Wave a=f:fSeries,b=f:fRun,c=f:fType,d=f:fRecords
    Wave/T ft=f:fPath,u=f:fProblem
    Variable i,k=-1,n=numpnts(a)
    Make/O/D/N=(n) f:pSeries/WAVE=ps=0,f:pRun/WAVE=pr=0,f:pProton/WAVE=pp=-1,f:pNeutron/WAVE=pn=-1,f:pRead/WAVE=pu=1
    Make/O/T/N=(n) f:pStatus/WAVE=st
    String remark=""
    for(i=0;i<n;i+=1)
        if(c[i]!=Set[%ProtonType] && c[i]!=Set[%NeutronType])
            continue
        endif
        Variable fresh=1
        if(k>=0)
            fresh=ps[k]!=a[i] || pr[k]!=b[i]
        endif
        if(fresh)
            k+=1
            ps[k]=a[i]
            pr[k]=b[i]
            st[k]=""
        endif
        if(strlen(u[i]))
            st[k]="_"+num2istr(c[i])+" file "+u[i]
            continue
        endif
        if(c[i]==Set[%ProtonType])
            pp[k]=i
        else
            pn[k]=i
        endif
    endfor
    Redimension/N=(k+1) ps,pr,pp,pn,pu,st
    for(i=0;i<=k;i+=1)
        if(strlen(st[i]))
            continue
        endif
        if(pp[i]>=0 && pn[i]>=0)
            st[i]="both files"
        elseif(pp[i]>=0)
            st[i]="no neutron file"
        else
            st[i]="no proton file"
        endif
    endfor
    // The series found, with a check mark for each of them.
    Make/O/D/N=0 f:sSeries/WAVE=ss,f:sRead/WAVE=su
    for(i=0;i<=k;i+=1)
        Variable isNew=1
        if(numpnts(ss)>0)
            isNew=ss[numpnts(ss)-1]!=ps[i]
        endif
        if(isNew)
            Redimension/N=(numpnts(ss)+1) ss,su
            ss[numpnts(ss)-1]=ps[i]
            su[numpnts(ss)-1]=1
        endif
    endfor
    BL2FileLists()
    return k+1
End

// True when the choice "read protons and neutrons" can use this run.
Function BL2Usable(Variable k)
    DFREF f=root:BL2:Files
    Wave Set=root:BL2:Set
    Wave pp=f:pProton,pn=f:pNeutron
    if(Set[%What]==0)
        return pp[k]>=0 && pn[k]>=0
    elseif(Set[%What]==1)
        return pp[k]>=0
    endif
    return pn[k]>=0
End

// Turn a text such as "1-50, 60, 75-80" into a yes or no for one run.
Function BL2InText(Variable run,String text)
    text=ReplaceString(" ",text,"")
    text=ReplaceString(";",text,",")
    if(strlen(text)==0)
        return 1
    endif
    Variable i,low,high
    String part
    for(i=0;i<ItemsInList(text,",");i+=1)
        part=StringFromList(i,text,",")
        if(strlen(part)==0)
            continue
        endif
        low=str2num(StringFromList(0,part,"-"))
        high=low
        if(ItemsInList(part,"-")>1)
            high=str2num(StringFromList(1,part,"-"))
        endif
        if(run>=low && run<=high)
            return 1
        endif
    endfor
    return 0
End

Function/S BL2TextProblem(String text)
    text=ReplaceString(" ",text,"")
    text=ReplaceString(";",text,",")
    if(strlen(text) && !GrepString(text,"^[0-9]+(-[0-9]+)?(,[0-9]+(-[0-9]+)?)*,?$"))
        return "Write the runs as numbers and ranges, for example 1-50, 60, 75-80."
    endif
    return ""
End

// The runs that the Read button takes: checked, usable, inside the run text and
// not more than the chosen number of each series.
Function/WAVE BL2ChosenRuns()
    DFREF f=root:BL2:Files
    Wave Set=root:BL2:Set
    Wave/T words=root:BL2:SetText
    Wave/Z ps=f:pSeries
    Make/FREE/D/N=0 chosen
    if(!WaveExists(ps))
        return chosen
    endif
    Wave pr=f:pRun,pu=f:pRead,ss=f:sSeries,su=f:sRead
    Variable i,n=0,last=-1,taken=0,row=0
    String runText=words[%RunText]
    Redimension/N=(numpnts(ps)) chosen
    for(i=0;i<numpnts(ps);i+=1)
        if(ps[i]!=last)
            last=ps[i]
            taken=0
            do
                if(ss[row]==last)
                    break
                endif
                row+=1
            while(row<numpnts(ss))
        endif
        if(!su[row] || !pu[i] || !BL2Usable(i) || !BL2InText(pr[i],runText))
            continue
        endif
        if(Set[%MaxRuns]>0 && taken>=Set[%MaxRuns])
            continue
        endif
        taken+=1
        chosen[n]=i
        n+=1
    endfor
    Redimension/N=(n) chosen
    return chosen
End

// Text and check marks for the two lists on the Files page.
Function BL2FileLists()
    DFREF f=root:BL2:Files
    DFREF g=root:BL2:Lists
    Wave Set=root:BL2:Set
    Wave ss=f:sSeries,su=f:sRead,ps=f:pSeries,pr=f:pRun,pu=f:pRead,pp=f:pProton,pn=f:pNeutron,d=f:fRecords
    Wave/T st=f:pStatus
    NVAR shown=f:shownSeries
    Variable i,k,n=numpnts(ss),both,noP,noN
    if(BL2OnlyLoaded())
        return BL2LoadedLists()
    endif
    if(n>0)
        shown=limit(shown,0,n-1)
    endif
    Make/O/T/N=(max(n,1),4) g:seriesText/WAVE=a=""
    Make/O/B/N=(max(n,1),4) g:seriesMark/WAVE=b=0
    BL2LabelsText(a,1,"Read;Series;Pairs;Alone;")
    for(i=0;i<n;i+=1)
        both=0
        noN=0
        for(k=0;k<numpnts(ps);k+=1)
            if(ps[k]==ss[i])
                if(pp[k]>=0 && pn[k]>=0)
                    both+=1
                else
                    noN+=1
                endif
            endif
        endfor
        b[i][0]=su[i] ? 48 : 32
        a[i][1]=num2istr(ss[i])
        a[i][2]=num2istr(both)
        a[i][3]=num2istr(noN)
    endfor
    Make/FREE/D/N=0 rows
    if(n>0)
        Make/FREE/D/N=(numpnts(ps)) at=p
        Extract/FREE at,mine,ps[p]==ss[shown]
        Redimension/N=(numpnts(mine)) rows
        rows=mine[p]
    endif
    Duplicate/O rows,g:runRows
    n=numpnts(rows)
    Make/O/T/N=(max(n,1),5) g:runText/WAVE=c=""
    Make/O/B/N=(max(n,1),5) g:runMark/WAVE=e=0
    BL2LabelsText(c,1,"Read;Run;Events;Openings;Files;")
    for(i=0;i<n;i+=1)
        k=rows[i]
        e[i][0]=BL2Usable(k) ? (pu[k] ? 48 : 32) : 0
        c[i][1]=num2istr(pr[k])
        c[i][2]=SelectString(pp[k]>=0,"",BL2RecordText(pp[k]))
        c[i][3]=SelectString(pn[k]>=0,"",BL2RecordText(pn[k]))
        c[i][4]=st[k]
    endfor
    return 0
End

// Forget the files that were found before. The lists then show the series that are loaded.
Function BL2NoScan()
    DFREF f=root:BL2:Files
    Make/O/D/N=0 f:fSeries,f:fRun,f:fType,f:fRecords,f:pSeries,f:pRun,f:pProton,f:pNeutron,f:pRead,f:sSeries,f:sRead
    Make/O/T/N=0 f:fPath,f:fProblem,f:pStatus
    return 0
End

// True when series are in this experiment, but no folder with files was chosen. This is so
// after the finished example or a saved analysis was opened.
Function BL2OnlyLoaded()
    Wave no=root:BL2:SerNo
    Wave/Z found=root:BL2:Files:fSeries
    if(numpnts(no)==0)
        return 0
    elseif(!WaveExists(found))
        return 1
    endif
    return numpnts(found)==0
End

Function/S BL2LoadedText()
    Wave no=root:BL2:SerNo
    Variable i,runs=0
    for(i=0;i<numpnts(no);i+=1)
        DFREF sd=BL2Folder(no[i])
        Wave rn=sd:run_number
        runs+=numpnts(rn)
    endfor
    return BL2Big(runs)+" runs of "+num2istr(numpnts(no))+" series are loaded"
End

// The two lists on the Files page for series that are loaded already. The second list has the
// runs of the series at the top of the panel.
Function BL2LoadedLists()
    DFREF g=root:BL2:Lists
    Wave no=root:BL2:SerNo,Set=root:BL2:Set
    Variable i,n=numpnts(no),row=max(0,BL2SeriesRow(Set[%Series]))
    Make/O/T/N=(n,4) g:seriesText/WAVE=a=""
    Make/O/B/N=(n,4) g:seriesMark/WAVE=b=0
    BL2LabelsText(a,1,"Read;Series;Pairs;Alone;")
    for(i=0;i<n;i+=1)
        DFREF sd=BL2Folder(no[i])
        Wave rp=sd:run_proton,rq=sd:run_neutron
        Make/FREE/D/N=(numpnts(rp)) both=rp[p] && rq[p]
        a[i][0]="done"
        a[i][1]=num2istr(no[i])
        a[i][2]=num2istr(sum(both))
        a[i][3]=num2istr(numpnts(rp)-sum(both))
    endfor
    DFREF one=BL2Folder(no[row])
    Wave rn=one:run_number,rr=one:run_records,ro=one:run_openings,p1=one:run_proton,n1=one:run_neutron,here=BL2FileHere(one)
    n=numpnts(rn)
    Make/O/D/N=0 g:runRows
    Make/O/T/N=(max(n,1),5) g:runText/WAVE=c=""
    Make/O/B/N=(max(n,1),5) g:runMark/WAVE=e=0
    BL2LabelsText(c,1,"Read;Run;Events;Openings;Files;")
    for(i=0;i<n;i+=1)
        c[i][0]="done"
        c[i][1]=num2istr(rn[i])
        c[i][2]=SelectString(p1[i],"",num2istr(rr[i]))
        c[i][3]=num2istr(ro[i])
        c[i][4]=SelectString(here[i],"numbers only","with files")
    endfor
    if(WinType("BL2Panel") && Set[%Page]==0)
        ControlInfo/W=BL2Panel seriesList
        if(V_flag!=0)
            ListBox seriesList,win=BL2Panel,selRow=row
        endif
    endif
    return 0
End

Function/S BL2RecordText(Variable k)
    Wave d=root:BL2:Files:fRecords
    if(k<0)
        return ""
    endif
    return num2istr(d[k])
End

// Read the files

Function/S BL2CheckSettings()
    Wave Set=root:BL2:Set
    if(Set[%SampleUS]<=0 || Set[%RangeV]<=0)
        return "The sample interval and the digitizer range must be positive."
    endif
    if(!BL2Whole(Set[%Trigger],0,BL2Samples-1) || !BL2Whole(Set[%Openings],1,1e8))
        return "Check the trigger sample and the number of openings in a run."
    endif
    if(Set[%ProtonType]==Set[%NeutronType])
        return "The proton and neutron files need different types."
    endif
    if(!BL2Whole(Set[%SearchA],0,BL2Samples-1) || !BL2Whole(Set[%SearchB],1,BL2Samples) || Set[%SearchA]>=Set[%SearchB])
        return "The search range of the spec amp must lie between 0 and 2048."
    endif
    if(!BL2Whole(Set[%Guard],1,1000))
        return "The samples left out around the peak must be a whole number from 1 to 1000."
    endif
    if(Set[%MinW]<=0 || Set[%StartW]<Set[%MinW] || Set[%MaxW]<Set[%StartW])
        return "The starting width of the Gaussian must lie between its two limits."
    endif
    if(!BL2Whole(Set[%HalfRange],20,1000) || !BL2Whole(Set[%MaxSteps],5,1000))
        return "Use 20 to 1000 samples on each side of the peak and at least 5 steps for the Gaussian fit."
    endif
    if(!BL2Whole(Set[%BaseA],0,BL2Samples-3) || !BL2Whole(Set[%BaseB],2,BL2Samples) || Set[%BaseB]-Set[%BaseA]<3)
        return "The baseline of the preamp needs at least 3 samples between 0 and 2048."
    endif
    if(Set[%Decay]<=0 || Set[%Cross]<=0 || Set[%Cross]>=100)
        return "The decay time must be positive and the crossing level between 0 and 100 %."
    endif
    if(!BL2Whole(Set[%ERise],2,1000) || !BL2Whole(Set[%ETop],0,1000) || !BL2Whole(Set[%TRise],2,1000) || !BL2Whole(Set[%TTop],0,1000))
        return "The rise and the flat top of the filters must be whole numbers of samples."
    endif
    if(2*Set[%ERise]+Set[%ETop]>=BL2Samples || 2*Set[%TRise]+Set[%TTop]>=BL2Samples)
        return "The trapezoid filter is longer than the waveform."
    endif
    if(Set[%What]!=2 && !Set[%DoSpec] && !Set[%DoGauss] && !Set[%DoTrap])
        return "Choose at least one of the three methods."
    endif
    return ""
End

Function BL2ReadChosen()
    Wave Set=root:BL2:Set
    Wave/T words=root:BL2:SetText
    String problem=BL2CheckSettings()
    if(strlen(problem)==0)
        problem=BL2TextProblem(words[%RunText])
    endif
    if(strlen(problem))
        return BL2Fail(problem)
    endif
    Wave chosen=BL2ChosenRuns()
    if(numpnts(chosen)==0)
        return BL2Fail("There is no run to read. Choose a folder and check a series and its runs in the lists.\rWith \"Both\" a run needs its proton file and its neutron file.")
    endif
    Variable methods=Set[%DoSpec]+2*Set[%DoGauss]+4*Set[%DoTrap]
    if(Set[%What]==2)
        methods=0
    endif
    Wave no=root:BL2:SerNo
    if(Set[%KeepOld] && numpnts(no)>0)
        problem=BL2KeepProblem(methods)
        if(strlen(problem))
            return BL2Fail(problem)
        endif
    endif
    // The files do not hold the trap, so ask for what is not known yet, before a long reading.
    Wave fresh=BL2SeriesOf(chosen)
    Make/FREE/D/N=(numpnts(fresh)) elec=BL2KnownEntry(fresh[p],"electrodes"),ms=BL2KnownEntry(fresh[p],"trap_ms")
    if(Set[%What]==0 && (BL2Gaps(elec) || BL2Gaps(ms)))
        if(BL2AskTrap(fresh,elec,ms)<0)
            BL2Status("Nothing was read.")
            return -1
        endif
    endif
    Variable result=BL2ReadRuns(chosen,methods)
    if(result<0)
        return result
    endif
    BL2ReadSeriesFile()
    BL2PutEntries(fresh,elec,ms)
    BL2Touch()
    if(Set[%ProtonType]==5 && Set[%What]!=2)
        BL2CutNoise()
    endif
    BL2Busy("Almost ready","Counting the protons and neutrons, and making the tables ...")
    BL2Update()
    // Tables of their own for the series that were read now
    BL2SeriesTables(BL2SeriesOf(chosen))
    BL2ProgressClose()
    if(Set[%AutoSave])
        BL2SaveAnalysis(BL2SavePlace())
    endif
    if(Set[%What]==0 && (BL2Gaps(elec) || BL2Gaps(ms)))
        SVAR line=root:BL2:statusLine
        BL2Status(line+".  For the lifetime, type the missing trap values on page 5.")
    endif
    SVAR list=root:BL2:leftOut
    if(strlen(list))
        Variable lost=ItemsInList(list,"\r")
        Print "BL2, runs that were left out:\r"+list
        BL2Fail(SelectString(lost==1,num2istr(lost)+" damaged runs were","1 damaged run was")+" left out. The report has the full list.\r\r"+list[0,600])
    endif
    return 0
End

// A _5 file holds every opening, so most of its records are only noise. Start with an energy
// cut just below the single protons.
Function BL2CutNoise()
    DFREF res=BL2Results()
    Variable m
    for(m=0;m<3;m+=1)
        if(!BL2HasMethod(m) || strlen(BL2WindowProblem(m)))
            continue
        endif
        BL2NeedPeaks(m)
        Wave/Z peak=res:$("peak_"+BL2Tag(m))
        if(WaveExists(peak))
            if(peak[0][0]>0)
                BL2PutOf("Cut",m,1)
                BL2PutOf("CutLow",m,0.3*peak[0][0])
                BL2PutOf("CutHigh",m,65536)
            endif
        endif
    endfor
    return BL2Touch()
End

// Read the neutron files first and leave out the runs that cannot be right. The reasons go
// into a text for the message and the report, and the counts wait for the reading.
Function/WAVE BL2GoodRuns(Wave asked)
    DFREF f=root:BL2:Files
    Wave Set=root:BL2:Set,ps=f:pSeries,pr=f:pRun,pp=f:pProton,pn=f:pNeutron,d=f:fRecords
    Wave/T ft=f:fPath
    Variable i,k=0,row,openings,n=numpnts(asked)
    String reason
    String/G root:BL2:leftOut=""
    SVAR list=root:BL2:leftOut
    Make/FREE/D/N=(n) good
    Make/O/D/N=(n,BL2Channels) f:readCounters/WAVE=counters=NaN
    for(i=0;i<n;i+=1)
        row=asked[i]
        reason=""
        openings=Set[%Openings]
        if(Set[%What]!=1 && pn[row]>=0)
            openings=d[pn[row]]
            if(mod(i,10)==0)
                BL2ProgressStep(0,"Neutron files, "+num2istr(i)+" of "+num2istr(n))
            endif
            if(BL2ReadCounters(ft[pn[row]],counters,k,openings)!=0)
                reason="a running count in the neutron file goes down"
            endif
        endif
        if(strlen(reason)==0 && Set[%What]!=2 && pp[row]>=0 && Set[%ProtonType]!=5)
            if(d[pp[row]]>openings)
                reason=num2istr(d[pp[row]])+" events, but only "+num2istr(openings)+" trap openings"
            endif
        endif
        if(strlen(reason))
            list+="Series "+num2istr(ps[row])+", run "+num2istr(pr[row])+":  "+reason+"\r"
        else
            good[k]=row
            k+=1
        endif
    endfor
    Redimension/N=(k) good
    return good
End

// Why the new series cannot join the ones that are loaded. All series of one lifetime need
// the same extraction, so nothing is mixed without a word.
Function/S BL2KeepProblem(Variable methods)
    Wave Set=root:BL2:Set,no=root:BL2:SerNo
    Wave/Z made=root:BL2:SetRead
    String end0="\r\rOr switch off \"Keep the series read before\" to start again with the new files only."
    if(!WaveExists(made) || Set[%What]==2)
        return ""
    endif
    Variable i,old=-1
    for(i=0;i<numpnts(no);i+=1)
        if(BL2HasProtons(no[i]))
            DFREF sd=BL2Folder(no[i])
            NVAR/Z have=sd:methods
            if(NVAR_Exists(have))
                old=have
            endif
        endif
    endfor
    if(old<0)
        return ""
    endif
    if(BL2Stale())
        return "The digitizer, filter or fit settings are not the ones of the loaded series. Read those series again too, or put the old values back."+end0
    endif
    if((Set[%ProtonType]==5)!=(made[%ProtonType]==5))
        return "The loaded series and the new files are of different types. _5 files hold every opening and cannot be counted together with the others."+end0
    endif
    if(old!=methods)
        return "The loaded series have energy and time from:  "+BL2MethodWords(old)+".  Choose the same methods for the new files."+end0
    endif
    return ""
End

Function/S BL2MethodWords(Variable mask)
    Variable m
    String text=""
    for(m=0;m<3;m+=1)
        if(mask & 2^m)
            text+=SelectString(strlen(text)>0,"",", ")+BL2MethodName(m)
        endif
    endfor
    return text
End

// The series that stay when these new ones are read. Data of the example never stay.
Function BL2MakeRoom(Wave fresh)
    Wave Set=root:BL2:Set
    NVAR/Z example=root:BL2:exampleData
    Variable i
    if(!Set[%KeepOld])
        BL2Forget()
    elseif(NVAR_Exists(example))
        if(example)
            BL2Forget()
        endif
    endif
    Variable/G root:BL2:exampleData=0
    for(i=0;i<numpnts(fresh);i+=1)
        BL2ForgetOne(fresh[i])
    endfor
    return 0
End

// Read whole series. The old series table keeps its entries for series read again.
Function BL2ReadRuns(Wave asked,Variable methods)
    DFREF f=root:BL2:Files
    DFREF base=root:BL2
    Wave Set=base:Set
    Wave ps=f:pSeries,pr=f:pRun,pp=f:pProton,pn=f:pNeutron,d=f:fRecords
    Wave/T ft=f:fPath
    Variable i,j,k,n=numpnts(asked),total=0,done=0,first
    Wave fresh=BL2SeriesOf(asked)
    BL2MakeRoom(fresh)
    BL2ProgressOpen("Reading "+num2istr(n)+" runs")
    Variable clock=StopMSTimer(-2)
    try
        Wave chosen=BL2GoodRuns(asked)
        n=numpnts(chosen)
        AbortOnValue n==0,5
        Wave counters=f:readCounters
        if(Set[%What]!=2)
            for(i=0;i<n;i+=1)
                total+=d[pp[chosen[i]]]
            endfor
        endif
        for(i=0;i<n;i=j)
            // All chosen runs of one series.
            for(j=i;j<n;j+=1)
                if(ps[chosen[j]]!=ps[chosen[i]])
                    break
                endif
            endfor
            Variable series=ps[chosen[i]],count=j-i
            NewDataFolder/O $(BL2Base+"S"+num2istr(series))
            DFREF sd=BL2Folder(series)
            BL2AddSeries(series)
            Make/O/D/N=(count) sd:run_number/WAVE=rn,sd:run_use/WAVE=ru=1,sd:run_records/WAVE=rr=0,sd:run_openings/WAVE=ro=0,sd:run_first/WAVE=rf=0
            Make/O/D/N=(count) sd:run_proton/WAVE=rp=0,sd:run_neutron/WAVE=rq=0,sd:run_neutron_openings/WAVE=rz=0
            Make/O/T/N=(count) sd:run_proton_file/WAVE=fp="",sd:run_neutron_file/WAVE=fn=""
            Make/O/D/N=(count,BL2Channels) sd:run_counters/WAVE=rc=NaN
            first=0
            for(k=0;k<count;k+=1)
                Variable row=chosen[i+k]
                rn[k]=pr[row]
                rf[k]=first
                ro[k]=Set[%Openings]
                if(Set[%What]!=2 && pp[row]>=0)
                    rp[k]=1
                    rr[k]=d[pp[row]]
                    fp[k]=ft[pp[row]]
                    if(Set[%ProtonType]==5)
                        ro[k]=rr[k]
                    endif
                endif
                if(Set[%What]!=1 && pn[row]>=0)
                    rq[k]=1
                    fn[k]=ft[pn[row]]
                    rz[k]=d[pn[row]]
                    rc[k][]=counters[i+k][q]
                    // The neutron file knows how many times the trap was opened.
                    if(Set[%ProtonType]!=5)
                        ro[k]=rz[k]
                    endif
                endif
                first+=rr[k]
            endfor
            BL2MakeEvents(sd,first,methods)
            for(k=0;k<count;k+=1)
                if(rr[k]>0)
                    BL2ReadEvents(sd,k,methods,0,done,total)
                endif
                done+=rr[k]
            endfor
            Variable/G sd:methods=methods
            AbortOnRTE
        endfor
    catch
        Variable code=GetRTError(1),why=V_AbortCode
        BL2ProgressClose()
        for(i=0;i<numpnts(fresh);i+=1)
            BL2ForgetOne(fresh[i])
        endfor
        Wave left=base:SerNo
        String rest=SelectString(numpnts(left)>0,"No series is loaded.","The other series are still here.")
        if(numpnts(left)>0)
            Set[%Series]=left[0]
        endif
        if(why==5)
            SVAR list=root:BL2:leftOut
            BL2Status("Every chosen run is damaged. "+rest)
            BL2Fail("Every chosen run is damaged.\r\r"+list)
        elseif(why==4)
            BL2Status("Reading was stopped at a file that cannot be read. "+rest)
            BL2LostMessage()
        else
            BL2Status("Reading was stopped. "+rest)
            if(code)
                Print "BL2: ",GetErrMessage(code)
                BL2Fail("A file could not be read. The history window has the message.")
            endif
        endif
        return -1
    endtry
    BL2ProgressClose()
    Wave no=base:SerNo
    Set[%Series]=ps[chosen[0]]
    // Keep the extraction settings that made these numbers.
    Duplicate/O Set,base:SetRead
    String message
    sprintf message,"%d runs with %s events are ready. The extraction took %.0f s. Series in this experiment: %d",n,BL2Big(total),(StopMSTimer(-2)-clock)/1e6,numpnts(no)
    BL2Status(message)
    return 0
End

// Entries typed for a series come back when the same series is read again.
Function BL2KeepEntries()
    DFREF base=root:BL2
    Wave no=base:SerNo,use=base:SerUse,e=base:SerElec,ms=base:SerMS,st=base:SerSet,ff=base:SerFirst,le=base:SerLen,fa=base:SerFac
    Wave/T note1=base:SerNote
    DFREF res=BL2Results()
    Duplicate/O no,res:keepNo
    Duplicate/O e,res:keepElec
    Duplicate/O ms,res:keepMS
    Duplicate/O st,res:keepSet
    Duplicate/O ff,res:keepFirst
    Duplicate/O le,res:keepLen
    Duplicate/O fa,res:keepFac
    Duplicate/O note1,res:keepNote
    return 0
End

// Remove one series and its tables. The files on disk stay as they are.
Function BL2ForgetOne(Variable series)
    DFREF base=root:BL2
    Wave no=base:SerNo,use=base:SerUse,e=base:SerElec,ms=base:SerMS,st=base:SerSet,ff=base:SerFirst,le=base:SerLen,fa=base:SerFac
    Wave/T note1=base:SerNote
    Variable row=BL2SeriesRow(series),i
    if(row<0)
        return 0
    endif
    BL2KeepEntries()
    BL2ClearView()
    String list=WinList("BL2Table_*_"+num2istr(series),";","WIN:2")
    for(i=0;i<ItemsInList(list);i+=1)
        KillWindow/Z $(StringFromList(i,list))
    endfor
    // The summary counts the series that are left, so it is made again later.
    KillWindow/Z BL2Table_summary
    KillWindow/Z BL2Table_series
    for(i=0;i<9;i+=1)
        if(BL2OneSeries(i))
            KillDataFolder/Z $("root:BL2:Tables:"+BL2TableName(i,series))
        endif
    endfor
    KillDataFolder/Z $(BL2Base+"S"+num2istr(series))
    DeletePoints row,1,no,use,e,ms,st,ff,le,fa,note1
    BL2Touch()
    return 1
End

Function BL2RemoveDialog()
    Wave Set=root:BL2:Set,no=root:BL2:SerNo
    Variable series=Set[%Series]
    if(BL2SeriesRow(series)<0)
        return BL2Fail("Choose a series at the top of the panel first.")
    endif
    DoAlert/T="BL2" 1,"Take series "+num2istr(series)+" out of this experiment? The files on the disk stay as they are."
    if(V_flag!=1)
        return 0
    endif
    BL2ForgetOne(series)
    if(numpnts(no)>0)
        Set[%Series]=no[0]
        BL2TableOpen(3,no[0],1)
    endif
    BL2Update()
    BL2Status("Series "+num2istr(series)+" is no longer in this experiment.")
    return 0
End

// Remove all series.
Function BL2Forget()
    DFREF base=root:BL2
    Wave no=base:SerNo,use=base:SerUse,e=base:SerElec,ms=base:SerMS,st=base:SerSet,ff=base:SerFirst,le=base:SerLen,fa=base:SerFac
    Wave/T note1=base:SerNote
    BL2KeepEntries()
    BL2ClearView()
    BL2CloseTables()
    Variable i
    for(i=0;i<numpnts(no);i+=1)
        KillDataFolder/Z $(BL2Base+"S"+num2istr(no[i]))
    endfor
    Redimension/N=0 no,use,e,ms,st,ff,le,fa,note1
    BL2Touch()
    return 0
End

Function BL2AddSeries(Variable series)
    DFREF base=root:BL2
    Wave no=base:SerNo,use=base:SerUse,e=base:SerElec,ms=base:SerMS,st=base:SerSet,ff=base:SerFirst,le=base:SerLen,fa=base:SerFac
    Wave/T note1=base:SerNote
    Variable n=numpnts(no),i
    Redimension/N=(n+1) no,use,e,ms,st,ff,le,fa,note1
    no[n]=series
    use[n]=1
    e[n]=NaN
    ms[n]=NaN
    st[n]=n+1
    ff[n]=NaN
    le[n]=NaN
    fa[n]=NaN
    note1[n]=""
    DFREF res=BL2Results()
    Wave/Z old0=res:keepNo
    if(WaveExists(old0))
        Wave old1=res:keepElec,old2=res:keepMS,old3=res:keepSet,old4=res:keepFirst,old5=res:keepLen,old6=res:keepFac
        Wave/T old7=res:keepNote
        for(i=0;i<numpnts(old0);i+=1)
            if(old0[i]==series)
                e[n]=old1[i]
                ms[n]=old2[i]
                st[n]=old3[i]
                ff[n]=old4[i]
                le[n]=old5[i]
                fa[n]=old6[i]
                note1[n]=old7[i]
            endif
        endfor
    endif
    return n
End

// A file series.csv next to the data can hold the electrodes and trapping times.
// Its first line has the names series, electrodes, trap_ms, first_electrode, length_cm,
// factor and setting, in any order.
Function BL2ReadSeriesFile()
    Wave/T words=root:BL2:SetText
    DFREF base=root:BL2
    String place=words[%SourceFolder],line,names,name
    if(strlen(place)==0)
        return 0
    endif
    GetFileFolderInfo/Q/Z place+"series.csv"
    if(V_flag!=0)
        return 0
    endif
    Variable ref,i,row,found=0,value
    Open/R/Z ref as place+"series.csv"
    if(V_flag)
        return 0
    endif
    FReadLine ref,names
    names=LowerStr(TrimString(names))
    Variable at=WhichListItem("series",names,",")
    if(at>=0)
        do
            FReadLine ref,line
            if(strlen(line)==0)
                break
            endif
            line=TrimString(line)
            row=BL2SeriesRow(str2num(StringFromList(at,line,",")))
            if(row<0)
                continue
            endif
            found+=1
            for(i=0;i<ItemsInList(names,",");i+=1)
                name=BL2SeriesColumn(StringFromList(i,names,","))
                value=str2num(StringFromList(i,line,","))
                if(strlen(name) && numtype(value)==0)
                    Wave w=base:$name
                    w[row]=value
                endif
            endfor
        while(1)
    endif
    Close ref
    return found
End

Function/S BL2SeriesColumn(String name)
    return StringByKey(name,"electrodes:SerElec;trap_ms:SerMS;first_electrode:SerFirst;length_cm:SerLen;factor:SerFac;setting:SerSet;")
End

// What is known about a series: from series.csv, from the series table or from the entries
// that were typed for it before.
Function BL2KnownEntry(Variable series,String name)
    Wave/T words=root:BL2:SetText
    DFREF base=root:BL2
    DFREF res=BL2Results()
    Variable value=NaN,ref,at,col,i
    String line,names,path=words[%SourceFolder]+"series.csv"
    if(strlen(words[%SourceFolder]))
        GetFileFolderInfo/Q/Z path
        if(V_flag==0 && V_isFile)
            Open/R/Z ref as path
            if(V_flag==0)
                FReadLine ref,names
                names=LowerStr(TrimString(names))
                at=WhichListItem("series",names,",")
                col=WhichListItem(name,names,",")
                do
                    FReadLine ref,line
                    if(strlen(line)==0 || at<0 || col<0)
                        break
                    endif
                    line=TrimString(line)
                    if(str2num(StringFromList(at,line,","))==series)
                        value=str2num(StringFromList(col,line,","))
                    endif
                while(1)
                Close ref
            endif
        endif
    endif
    if(value>0)
        return value
    endif
    String key=BL2SeriesColumn(name)
    Wave now=base:$key
    Variable row=BL2SeriesRow(series)
    if(row>=0)
        return now[row]>0 ? now[row] : NaN
    endif
    Wave/Z old0=res:keepNo,old1=res:$(ReplaceString("Ser",key,"keep"))
    if(WaveExists(old0) && WaveExists(old1))
        for(i=0;i<numpnts(old0);i+=1)
            if(old0[i]==series && old1[i]>0)
                value=old1[i]
            endif
        endfor
    endif
    return value>0 ? value : NaN
End

// How many values are missing
Function BL2Gaps(Wave w)
    Variable i,k=0
    for(i=0;i<numpnts(w);i+=1)
        k+=numtype(w[i])!=0
    endfor
    return k
End

// Put the answers into the series table. An empty answer changes nothing.
Function BL2PutEntries(Wave list,Wave elec,Wave ms)
    Wave e=root:BL2:SerElec,hold=root:BL2:SerMS
    Variable i,row
    for(i=0;i<numpnts(list);i+=1)
        row=BL2SeriesRow(list[i])
        if(row<0)
            continue
        endif
        if(elec[i]>0)
            e[row]=elec[i]
        endif
        if(ms[i]>0)
            hold[row]=ms[i]
        endif
    endfor
    return 0
End

// Ask for the trap of these series. The waves come in with the known values and go out with
// the answers, NaN for a value that comes later. Returns -1 when the dialog was cancelled.
Function BL2AskTrap(Wave list,Wave elec,Wave ms)
    Wave Set=root:BL2:Set
    Variable n=numpnts(list),i,trap=Set[%Trap]+1,door=Set[%Door],mirror=Set[%MirrorEl],door0=door,mirror0=mirror
    String names="",electrodes=BL2NumberText(elec,0),times=BL2NumberText(ms,1),problem,label1,label2="Trapping time in ms"
    for(i=0;i<n;i+=1)
        names+=SelectString(i>0,"",", ")+num2istr(list[i])
    endfor
    if(strlen(names)>120)
        names=num2istr(list[0])+" to "+num2istr(list[n-1])
    endif
    if(n==1)
        label1="Central (grounded) electrodes of series "+names
    else
        label1="Central (grounded) electrodes of the "+num2istr(n)+" series "+names+", with commas"
        label2+=", one number for all or one for each series"
    endif
    Prompt trap,"Trap",popup,"Mark II;Mark III;Other;"
    Prompt door,"Electrodes in the door"
    Prompt mirror,"Electrodes in the mirror"
    Prompt electrodes,label1
    Prompt times,label2
    do
        DoPrompt "Trap values are not in the files.  Empty = type it later",trap,door,mirror,electrodes,times
        if(V_flag)
            return -1
        endif
        problem=BL2NumberProblem(electrodes,n,0,elec)
        if(strlen(problem)==0)
            problem=BL2NumberProblem(times,n,1,ms)
        endif
        if(strlen(problem)==0 && (!BL2Whole(door,0,20) || !BL2Whole(mirror,0,20)))
            problem="The door and the mirror have whole numbers of electrodes."
        endif
        if(strlen(problem)==0)
            break
        endif
        BL2Fail(problem)
    while(1)
    if(trap-1!=Set[%Trap])
        BL2UseTrap(trap-1)
    endif
    // Another trap brings its own door and mirror, unless other numbers were typed.
    if(door!=door0)
        Set[%Door]=door
    endif
    if(mirror!=mirror0)
        Set[%MirrorEl]=mirror
    endif
    Wave mm=root:BL2:Electrode_mm
    Variable most=BL2Gaps(elec)<n ? WaveMax(elec) : 0
    if(most+Set[%Door]+Set[%MirrorEl]>numpnts(mm))
        BL2Fail("Door, mirror and "+num2istr(most)+" central electrodes are more than the "+num2istr(numpnts(mm))+" electrodes of this trap. Check the numbers on page 5.")
    endif
    return 0
End

// Numbers with commas between them. When they are all the same, one can stand for all.
Function/S BL2NumberText(Wave w,Variable short)
    Variable i,n=numpnts(w)
    String text=""
    if(BL2Gaps(w)==n)
        return ""
    endif
    if(short && !BL2Gaps(w) && WaveMin(w)==WaveMax(w))
        return BL2Cell(w[0],"%g")
    endif
    for(i=0;i<n;i+=1)
        text+=SelectString(i>0,"",", ")+BL2Cell(w[i],"%g")
    endfor
    return text
End

// Read such a text into a wave. The result says what is wrong, or is empty.
Function/S BL2NumberProblem(String text,Variable n,Variable isTime,Wave out)
    Variable i,k
    String item,what=SelectString(isTime,"electrodes","trapping times")
    text=ReplaceString(";",ReplaceString(" ",text,""),",")
    out=NaN
    if(strlen(ReplaceString(",",text,""))==0)
        return ""
    endif
    k=ItemsInList(text,",")
    if(k!=n && !(k==1 && isTime))
        return "There are "+num2istr(n)+" series, but "+num2istr(k)+" numbers for the "+what+". Write one for each series with commas between them, for example 9,8,7."
    endif
    for(i=0;i<n;i+=1)
        item=StringFromList(k==1 ? 0 : i,text,",")
        if(strlen(item)==0)
            continue
        endif
        out[i]=str2num(item)
        if(!GrepString(item,"^[0-9]*[.]?[0-9]+$") || !(out[i]>0) || (!isTime && !BL2Whole(out[i],1,BL2MaxElectrodes())))
            return "\""+item+"\" is not a possible number for the "+what+"."
        endif
    endfor
    return ""
End

// The button on page 5 asks for all series that are loaded.
Function BL2AskTrapAgain()
    Wave no=root:BL2:SerNo,e=root:BL2:SerElec,hold=root:BL2:SerMS
    if(numpnts(no)==0)
        return BL2Fail("Read some files first.")
    endif
    Duplicate/FREE no,list
    Duplicate/FREE e,elec
    Duplicate/FREE hold,ms
    if(BL2AskTrap(list,elec,ms)<0)
        return -1
    endif
    BL2PutEntries(list,elec,ms)
    BL2Touch()
    BL2Update()
    BL2Status(SelectString(BL2Gaps(elec)+BL2Gaps(ms)>0,"The trap values of all series are in the table.","Some values are still missing in the series table."))
    return 0
End

// The _6 file has 22 channels. Each one is a running count with one value for every
// trap opening, so the last value is the total of the run.
Function BL2ReadCounters(String path,Wave counters,Variable row,Variable openings)
    Variable i,problem,damaged=0,ref=BL2OpenData(path,4*BL2Channels*openings)
    if(ref<0)
        BL2StopAt(path)
    endif
    Make/FREE/I/N=(openings,BL2Channels) counts
    FBinRead/B=3/F=3 ref,counts;problem=GetRTError(1)
    Close ref
    if(problem)
        BL2StopAt(path)
    endif
    for(i=0;i<BL2Channels;i+=1)
        counters[row][i]=counts[openings-1][i]
    endfor
    // The 16 counts of the detectors are running sums, so they can never go down.
    if(openings>1)
        Make/FREE/D/N=(openings-1,16) step=counts[p+1][q]-counts[p][q]
        damaged=WaveMin(step)<0
    endif
    return damaged
End

// Progress window with a Stop button

Function BL2ProgressOpen(String text)
    KillWindow/Z BL2Progress
    NewPanel/K=1/N=BL2Progress/W=(320,260,760,360) as "BL2"
    DefaultGUIFont/W=BL2Progress all={"Arial",12,0},panel={"Arial",12,0}
    ModifyPanel/W=BL2Progress fixedSize=1,cbRGB=(62000,63200,64000)
    TitleBox what,win=BL2Progress,pos={20,14},frame=0,fSize=13,title=text
    ValDisplay bar,win=BL2Progress,pos={20,42},size={310,18},limits={0,1,0},barmisc={0,0},mode=3,highColor=(4600,39000,36000),value=_NUM:0
    Button stop,win=BL2Progress,pos={345,38},size={75,26},title="Stop"
    TitleBox left,win=BL2Progress,pos={20,72},frame=0,fSize=11,title=" "
    DoUpdate/W=BL2Progress/E=1
    return 0
End

// The same window for a step that cannot be stopped.
Function BL2Busy(String text,String detail)
    BL2ProgressOpen(text)
    KillControl/W=BL2Progress stop
    KillControl/W=BL2Progress bar
    TitleBox left,win=BL2Progress,pos={20,46},title=detail
    DoUpdate/W=BL2Progress
    return 0
End

Function BL2ProgressStep(Variable part,String text)
    if(!WinType("BL2Progress"))
        return 0
    endif
    ValDisplay bar,win=BL2Progress,value=_NUM:part
    TitleBox left,win=BL2Progress,title=text
    DoUpdate/W=BL2Progress
    AbortOnValue V_flag==2,1
    return 0
End

Function BL2ProgressClose()
    KillWindow/Z BL2Progress
    return 0
End

// Data on this computer, on an external drive or on Google Drive

// Igor reads Google Drive through Google's own program Drive for desktop. The Drive then
// looks like a disk. With the setting "Stream files" the data stay on the internet, and a
// file comes to this computer only when it is read.

Function/S BL2UserFolder()
    return ParseFilePath(1,SpecialDirPath("Desktop",0,0,0),":",1,0)
End

Function BL2IsFolder(String folder)
    // This operation wants a folder without the last colon.
    GetFileFolderInfo/Q/Z RemoveEnding(folder,":")
    return V_flag==0 && V_isFolder
End

// Full paths of the folders inside a folder whose names fit a pattern.
Function/S BL2FoldersIn(String folder,String pattern)
    String out="",list,item,name="BL2places"
    NewPath/O/Q/Z $name,folder
    if(V_flag)
        return ""
    endif
    Variable i
    list=IndexedDir($name,-1,0)
    for(i=0;i<ItemsInList(list);i+=1)
        item=StringFromList(i,list)
        if(StringMatch(item,pattern))
            out+=folder+item+":;"
        endif
    endfor
    KillPath/Z $name
    return out
End

Function BL2OnWindows()
    return cmpstr(IgorInfo(2),"Windows")==0
End

// Every Google Drive that is connected to this computer. There is one for each account.
Function/S BL2GoogleFolders()
    String out="",user=BL2UserFolder(),disk
    Variable i
    if(BL2OnWindows())
        for(i=char2num("D");i<=char2num("Z");i+=1)
            disk=num2char(i)+":"
            if(BL2IsFolder(disk+"My Drive:"))
                out+=disk+";"
            endif
        endfor
    else
        out=BL2FoldersIn(user+"Library:CloudStorage:","GoogleDrive*")
        // The place that older versions of the program use.
        if(strlen(out)==0 && BL2IsFolder("GoogleDrive:My Drive:"))
            out="GoogleDrive:;"
        endif
    endif
    // With the setting "Mirror files" it is an ordinary folder of the user.
    if(BL2IsFolder(user+"My Drive:"))
        out+=user+"My Drive:;"
    endif
    if(BL2IsFolder(user+"Google Drive:"))
        out+=user+"Google Drive:;"
    endif
    return out
End

Function/S BL2ExternalFolders()
    String out="",list,item,startup=StringFromList(0,BL2UserFolder(),":")
    Variable i
    if(BL2OnWindows())
        for(i=char2num("D");i<=char2num("Z");i+=1)
            item=num2char(i)+":"
            NewPath/O/Q/Z BL2places,item
            if(V_flag==0 && !BL2IsFolder(item+"My Drive:"))
                out+=item+";"
            endif
        endfor
        KillPath/Z BL2places
        return out
    endif
    list=BL2FoldersIn(startup+":Volumes:","*")
    for(i=0;i<ItemsInList(list);i+=1)
        item=ParseFilePath(0,StringFromList(i,list),":",1,0)
        if(cmpstr(item,startup)!=0 && !StringMatch(item,"com.apple*") && !StringMatch(item,".*") && !StringMatch(item,"GoogleDrive*"))
            out+=item+":;"
        endif
    endfor
    return out
End

Function/S BL2PlaceName(String folder)
    return ReplaceString("GoogleDrive-",ParseFilePath(0,folder,":",1,0),"")
End

// Let the next dialog begin in the place that is chosen on the first page.
Function BL2GoToPlace()
    Wave Set=root:BL2:Set
    Wave/T words=root:BL2:SetText
    String list="",names="",start,last=words[%SourceFolder]
    Variable i,choice=1,place=Set[%DataPlace]
    if(place==0)
        start=SpecialDirPath("Documents",0,0,0)
        if(strlen(last) && !BL2IsCloud(last) && BL2IsFolder(last))
            start=last
        endif
    else
        if(place==1)
            list=BL2ExternalFolders()
        else
            list=BL2GoogleFolders()
        endif
        if(strlen(list)==0 && place==2)
            return BL2Fail("I cannot find Google Drive on this computer.\r\rInstall Google Drive for desktop from Google, sign in there, and keep its setting \"Stream files\". Then try again.\r\rIf the Drive is in an unusual place, choose \"This computer\" and go to its folder.")
        endif
        if(ItemsInList(list)>1)
            for(i=0;i<ItemsInList(list);i+=1)
                names+=BL2PlaceName(StringFromList(i,list))+";"
            endfor
            Prompt choice,"Use",popup,names
            DoPrompt SelectString(place==2,"External drives","Google Drive"),choice
            if(V_flag)
                return -1
            endif
        endif
        start=StringFromList(choice-1,list)
        if(strlen(last) && strlen(start) && strsearch(last,start,0)==0 && BL2IsFolder(last))
            start=last
        elseif(place==2 && BL2IsFolder(start+"My Drive:"))
            start+="My Drive:"
        endif
    endif
    if(strlen(start)==0)
        BL2Status("No external drive was found. If it is connected, go to it in the window.")
        return 0
    endif
    NewPath/O/Q/Z BL2start,start
    if(V_flag==0)
        PathInfo/S BL2start
    endif
    return 0
End

// Reading files that may have to come from the internet first

Function BL2IsCloud(String path)
    return GrepString(path,"(?i):CloudStorage:|^GoogleDrive|:My Drive:|:Shared drives:|:Google Drive:")
End

Function BL2WaitForDrive(Variable attempt)
    if(WinType("BL2Progress"))
        TitleBox left,win=BL2Progress,title="Waiting for the file from Google Drive, attempt "+num2istr(attempt+1)
        DoUpdate/W=BL2Progress
        AbortOnValue V_flag==2,1
    endif
    Sleep/S min(attempt,5)
    return 0
End

// How many times a file is tried: about 50 s during a long step and 3 s for a single plot.
Function BL2Attempts(String path)
    if(!BL2IsCloud(path))
        return 1
    endif
    return WinType("BL2Progress") ? 12 : 3
End

// Open a data file that must have this many bytes. Returns the number of the open file, or
// -1 when it cannot be read to its end.
Function BL2OpenData(String path,Variable bytes)
    Variable ref,i,problem,probe,attempts=BL2Attempts(path)
    for(i=1;i<=attempts;i+=1)
        Open/R/Z ref as path
        if(V_flag==0)
            FStatus ref
            if(V_logEOF>=bytes && bytes>0)
                // The last byte can be read only when the whole file is there.
                FSetPos ref,bytes-1
                FBinRead/F=1 ref,probe;problem=GetRTError(1)
                if(problem==0)
                    FSetPos ref,0
                    return ref
                endif
            endif
            Close ref
        endif
        if(i<attempts)
            BL2WaitForDrive(i)
        endif
    endfor
    return -1
End

// Read a part of a file into a wave of 16 bit numbers. Returns 0 when it worked.
Function BL2ReadPart(Variable ref,Variable start,Wave raw,Variable attempts)
    Variable i,problem=0
    for(i=1;i<=attempts;i+=1)
        FSetPos ref,start
        FBinRead/B=3/F=2 ref,raw;problem=GetRTError(1)
        if(problem==0)
            return 0
        endif
        if(i<attempts)
            BL2WaitForDrive(i)
        endif
    endfor
    return -1
End

// Stop a long reading step and keep the name of the file for the message.
Function BL2StopAt(String path)
    String/G root:BL2:Files:lostFile=path
    AbortOnValue 1,4
End

Function BL2LostMessage()
    SVAR path=root:BL2:Files:lostFile
    String message="The file "+ParseFilePath(0,path,":",1,0)+" could not be read to its end, so I stopped."
    if(BL2IsCloud(path))
        message+="\r\rIt is on Google Drive. Check that Google Drive for desktop is running and that the internet works, then read the files again."
    endif
    return BL2Fail(message)
End
// Energy and time of every event

Function BL2MakeEvents(DFREF sd,Variable n,Variable methods)
    Variable i
    String list=BL2EventCols,name
    for(i=0;i<ItemsInList(list);i+=1)
        Make/O/D/N=(n) sd:$(StringFromList(i,list))
    endfor
    list=BL2MethodColumns(methods)
    for(i=0;i<ItemsInList(list);i+=1)
        name=StringFromList(i,list)
        // Energies and times in double precision, the other columns need less.
        if(GrepString(name,"_(energy|time)$"))
            Make/O/D/N=(n) sd:$name
        else
            Make/O/N=(n) sd:$name
        endif
    endfor
    return 0
End

Function/S BL2MethodColumns(Variable methods)
    String list=""
    if(methods & 1)
        list+=BL2SpecCols
    endif
    if(methods & 2)
        list+=BL2GaussCols
    endif
    if(methods & 4)
        list+=BL2TrapCols
    endif
    return list
End

// Read one proton file in pieces and extract all of its events. A record holds a time
// stamp, 2048 spec amp samples, a second time stamp and 2048 preamp samples.
Function BL2ReadEvents(DFREF sd,Variable k,Variable methods,Variable more,Variable done,Variable total)
    Wave Set=root:BL2:Set
    Wave rn=sd:run_number,rr=sd:run_records,rf=sd:run_first
    Wave/T fp=sd:run_proton_file
    Wave er=sd:event_run,ei=sd:event_index,ew=sd:event_row,es=sd:event_stamp,ep=sd:event_prestamp,ea=sd:event_spec_rail,eb=sd:event_preamp_rail
    Variable at=0,n=rr[k],first=rf[k],m,i,j,columns,piece=512,attempts=BL2Attempts(fp[k])
    Variable ref=BL2OpenData(fp[k],rr[k]*BL2RecordBytes)
    String list=BL2MethodColumns(methods),message
    columns=ItemsInList(list)
    if(ref<0)
        BL2StopAt(fp[k])
    endif
    do
        m=min(piece,n-at)
        Make/FREE/W/N=(BL2Words,m) raw
        if(BL2ReadPart(ref,at*BL2RecordBytes,raw,attempts)!=0)
            Close ref
            BL2StopAt(fp[k])
        endif
        Make/FREE/WAVE/N=(m) parts
        MultiThread parts=BL2Extract(raw,p,Set,methods)
        Make/FREE/D/N=(columns+2,m) block
        for(i=0;i<m;i+=1)
            Wave part=parts[i]
            block[][i]=part[p]
        endfor
        for(j=0;j<columns;j+=1)
            Wave column=sd:$(StringFromList(j,list))
            column[first+at,first+at+m-1]=block[j+2][p-first-at]
        endfor
        if(!more)
            Duplicate/FREE raw,stamps
            Redimension/E=1/D/N=(BL2Words/4,m) stamps
            er[first+at,first+at+m-1]=rn[k]
            ei[first+at,first+at+m-1]=k
            ew[first+at,first+at+m-1]=p-first
            es[first+at,first+at+m-1]=stamps[0][p-first-at]
            ep[first+at,first+at+m-1]=stamps[BL2Words/8][p-first-at]
            ea[first+at,first+at+m-1]=block[0][p-first-at]
            eb[first+at,first+at+m-1]=block[1][p-first-at]
        endif
        at+=m
        sprintf message,"Run %d    %s of %s events",rn[k],BL2Big(done+at),BL2Big(total)
        BL2ProgressStep((done+at)/max(total,1),message)
    while(at<n)
    Close ref
    return 0
End

// All chosen methods for one record. The result has the two range flags first and then
// the columns of BL2MethodColumns in the same order.
ThreadSafe Function/WAVE BL2Extract(Wave raw,Variable k,Wave cfg,Variable methods)
    Make/FREE/D/N=(BL2Samples) spec=raw[p+4][k],pre=raw[p+BL2Samples+8][k]
    Make/FREE/D/N=2 out
    // Some digitizers store 12 bits at the left of a 16-bit word, so 32752 is the top.
    out[0]=WaveMax(spec)>=32752 || WaveMin(spec)<=-32768
    out[1]=WaveMax(pre)>=32752 || WaveMin(pre)<=-32768
    if(methods & 3)
        Wave a=BL2Maximum(spec,cfg)
    endif
    if(methods & 1)
        BL2Append(out,a)
    endif
    if(methods & 2)
        Wave b=BL2Gauss(spec,a,cfg)
        BL2Append(out,b)
    endif
    if(methods & 4)
        Wave c=BL2Trapezoid(pre,cfg)
        BL2Append(out,c)
    endif
    return out
End

// Method 1. The largest sample of the spec amp, minus the average of the samples that
// are at least Guard samples away from it.
ThreadSafe Function/WAVE BL2Maximum(Wave spec,Wave cfg)
    Variable n=BL2Samples,guard=cfg[%Guard],a=cfg[%SearchA],b=cfg[%SearchB]-1
    WaveStats/Q/R=[a,b] spec
    Variable peak=V_maxRowLoc,left=max(0,peak-guard+1),right=min(n,peak+guard),used=n-(right-left)
    Variable base=(sum(spec)-sum(spec,left,right-1))/used,height=spec[peak]-base
    Make/FREE/D/N=(n) square=(spec[p]-base)^2
    Variable noise=sqrt(max(0,sum(square)-sum(square,left,right-1))/used)
    // Full width at half height from the first samples below it on both sides.
    Variable i,before=NaN,after=NaN,half=base+0.5*height
    for(i=peak-1;i>=0;i-=1)
        if(spec[i]<half)
            before=i
            break
        endif
    endfor
    for(i=peak+1;i<n;i+=1)
        if(spec[i]<half)
            after=i
            break
        endif
    endfor
    Make/FREE/D/N=8 out
    out[0]=height
    out[1]=peak
    out[2]=base
    out[3]=spec[peak]
    out[4]=noise
    out[5]=noise>0 ? height/noise : NaN
    out[6]=after-before-1
    out[7]=peak==a || peak==b
    return out
End

// Method 2. Least squares fit of y0 + A exp(-((t-x0)/w)^2), the Igor function gauss, to
// the spec amp waveform. The maximum of method 1 gives the starting values.
ThreadSafe Function/WAVE BL2Gauss(Wave spec,Wave start,Wave cfg)
    DFREF old=GetDataFolderDFR()
    SetDataFolder NewFreeDataFolder()
    Variable peak=start[1],n=BL2Samples,a=0,b=n-1
    if(!cfg[%FitWhole])
        a=max(0,peak-cfg[%HalfRange])
        b=min(n-1,peak+cfg[%HalfRange])
    endif
    Variable V_FitError=0,V_FitQuitReason=0,V_FitOptions=4,V_FitMaxIters=cfg[%MaxSteps],V_FitNumIters=0
    Make/D/N=4 best
    best[0]=start[2]
    best[1]=max(start[0],1)
    best[2]=peak
    best[3]=cfg[%StartW]
    CurveFit/G/M=2/N/Q/W=2 gauss,kwCWave=best,spec[a,b]
    Variable code=GetRTError(1),steps=V_FitNumIters
    Make/FREE/D/N=21 out=NaN
    out[19]=steps
    out[20]=0
    Variable good=V_FitError==0 && code==0
    if(good)
        good=numtype(sum(best))==0
    endif
    if(good)
        best[3]=abs(best[3])
        good=best[1]>0 && best[2]>=0 && best[2]<=n-1 && best[3]>cfg[%MinW]*1.0001 && best[3]<cfg[%MaxW]*0.9999
    endif
    if(good)
        Wave W_sigma,M_Covar
        Variable points=b-a+1,average=mean(spec,a,b)
        Make/FREE/D/N=(points) miss=(spec[p+a]-best[0]-best[1]*exp(-((p+a-best[2])/best[3])^2))^2,spread=(spec[p+a]-average)^2
        Variable squares=sum(miss),noise=start[4]
        out[0]=best[1]
        out[1]=best[2]
        out[2]=best[3]
        out[3]=best[0]
        out[4]=W_sigma[1]
        out[5]=W_sigma[2]
        out[6]=W_sigma[3]
        out[7]=W_sigma[0]
        out[8]=2*sqrt(ln(2))*best[3]
        out[9]=best[1]*best[3]*sqrt(pi)
        out[10]=sqrt(squares/points)
        out[11]=1-squares/sum(spread)
        out[12]=noise>0 ? squares/(points-4)/noise^2 : NaN
        // Covariances in the order y0 A, y0 x0, y0 w, A x0, A w, x0 w.
        Make/FREE/D/N=6 one={0,0,0,1,1,2},two={1,2,3,2,3,3}
        out[13,18]=M_Covar[one[p-13]][two[p-13]]/sqrt(M_Covar[one[p-13]][one[p-13]]*M_Covar[two[p-13]][two[p-13]])*W_sigma[one[p-13]]*W_sigma[two[p-13]]
        out[20]=1
    endif
    SetDataFolder old
    return out
End

// The recursive trapezoid filter of Jordanov and Knoll (1994):
//   d[i] = v[i] - v[i-rise] - v[i-rise-top] + v[i-2*rise-top]
//   p[i] = p[i-1] + d[i]
//   s[i] = s[i-1] + p[i] + decay*d[i]
// The signal has its baseline removed and is zero before the first sample. Divided by
// decay*rise, a pulse of height A gives a flat top close to A.
ThreadSafe Function/WAVE BL2Filter(Wave v,Variable rise,Variable top,Variable decay)
    Variable n=numpnts(v),pad=2*rise+top
    Make/FREE/D/N=(n+pad) longer=0
    longer[pad,n+pad-1]=v[p-pad]
    Make/FREE/D/N=(n) d=longer[p+pad]-longer[p+pad-rise]-longer[p+pad-rise-top]+longer[p]
    Duplicate/FREE d,sd
    Integrate/METH=0/P sd
    sd=sd[p]+decay*d[p]
    Integrate/METH=0/P sd
    sd/=decay*rise
    return sd
End

// Slope of a straight line through 2*half+1 samples around a point.
ThreadSafe Function BL2Slope(Wave w,Variable at,Variable half)
    Variable i,total=0,square=0,n=numpnts(w),center=round(at)
    for(i=-half;i<=half;i+=1)
        total+=i*w[limit(center+i,0,n-1)]
        square+=i*i
    endfor
    return total/square
End

// Method 3. A long filter on the preamp gives the energy, a short one gives the time.
ThreadSafe Function/WAVE BL2Trapezoid(Wave pre,Wave cfg)
    Variable n=BL2Samples,b0=cfg[%BaseA],b1=cfg[%BaseB]-1,quiet=b1-b0+1,shrink=sqrt((quiet-1)/quiet)
    Variable rise=cfg[%ERise],top=cfg[%ETop],quick=cfg[%TRise],flat=cfg[%TTop],i
    WaveStats/Q/R=[b0,b1] pre
    Variable base=V_avg,noise=V_sdev*shrink
    Make/FREE/D/N=(n) v=pre[p]-base
    Wave slow=BL2Filter(v,rise,top,cfg[%Decay])
    Wave fast=BL2Filter(v,quick,flat,cfg[%Decay])
    // Energy. Go down from the maximum to the crossing level on both sides and read the
    // trapezoid halfway between the two crossings.
    WaveStats/Q slow
    Variable height=V_max,peak=V_maxRowLoc,level=cfg[%Cross]/100*height,first=-1,last=-1
    for(i=peak-1;i>=0;i-=1)
        if(slow[i]<level)
            first=i
            break
        endif
    endfor
    for(i=peak+1;i<n;i+=1)
        if(slow[i]<level)
            last=i-1
            break
        endif
    endfor
    Variable complete=first>=0 && last>=0 && height>0
    Variable middle=complete ? (first+last)/2 : peak
    Variable energy=0.5*(slow[floor(middle)]+slow[ceil(middle)])
    // Time. A step at sample n gives a maximum of the filter at n + rise - 1.
    WaveStats/Q fast
    Variable summit=V_maxRowLoc,tall=V_max,shift=quick-1+flat/2
    // Separate steps are separate maxima of the short filter.
    WaveStats/Q/R=[b0,b1] fast
    Variable floorLevel=max(0.4*tall,5*V_sdev*shrink),reach=floor((2*quick+flat)/2),pulses=0,one=NaN,gap=NaN
    for(i=0;i<n;i+=1)
        if(fast[i]<=floorLevel)
            continue
        endif
        if(fast[i]>=fast[max(i-1,0)] && fast[i]>=fast[min(i+1,n-1)])
            if(fast[i]>=WaveMax(fast,max(0,i-reach),min(n-1,i+reach)))
                pulses+=1
                if(pulses==1)
                    one=i
                elseif(pulses==2)
                    gap=i-one
                endif
            endif
        endif
    endfor
    WaveStats/Q/R=[b0,b1] slow
    Variable filterNoise=V_sdev*shrink
    // Drift of the baseline and lowest point behind the pulse.
    Make/FREE/D/N=(quiet) offset=p-(quiet-1)/2
    Make/FREE/D/N=(quiet) product=offset[p]*v[p+b0],square=offset[p]^2
    Variable leg=rise+top,after=floor(middle+leg+top/2)+1,low=NaN
    if(after<n)
        low=WaveMin(slow,after,n-1)
    endif
    // A clean pulse has legs with the slopes 1 and -1 and a flat top.
    Variable half=max(2,floor(rise/4)),steep=(energy!=0 ? abs(energy) : 1)/rise
    Make/FREE/D/N=24 out=NaN
    out[0]=energy
    out[1]=cfg[%TimeRef] ? summit : summit-shift
    out[2]=base
    out[3]=height
    out[4]=peak
    out[5]=level
    if(complete)
        out[6]=first
        out[7]=last
        out[8]=first+(level-slow[first])/(slow[first+1]-slow[first])
        out[9]=last+1-(level-slow[last+1])/(slow[last]-slow[last+1])
    endif
    out[10]=middle
    out[11]=summit
    out[12]=tall
    out[13]=noise
    out[14]=filterNoise
    out[15]=filterNoise>0 ? energy/filterNoise : NaN
    out[16]=sum(product)/sum(square)
    out[17]=low
    out[18]=pulses
    out[19]=gap
    out[20]=BL2Slope(slow,middle-leg/2,half)/steep
    out[21]=BL2Slope(slow,middle+leg/2,half)/steep
    out[22]=BL2Slope(slow,middle,max(2,floor(top/4)))/steep
    out[23]=complete
    return out
End

// Add one or more methods to the series that are loaded.
Function BL2AddMethods(Variable more)
    Wave Set=root:BL2:Set,no=root:BL2:SerNo
    Variable i,j,k,done=0,total=0
    String list
    for(i=0;i<numpnts(no);i+=1)
        DFREF sd=BL2Folder(no[i])
        Wave rr=sd:run_records
        total+=sum(rr)
    endfor
    if(total==0)
        return BL2Fail("Read proton files first.")
    endif
    BL2ProgressOpen("Extracting energy and time")
    try
        for(i=0;i<numpnts(no);i+=1)
            DFREF d=BL2Folder(no[i])
            Wave records=d:run_records,er=d:event_run
            Wave/T files=d:run_proton_file
            NVAR have=d:methods
            list=BL2MethodColumns(more)
            for(j=0;j<ItemsInList(list);j+=1)
                Make/O/D/N=(numpnts(er)) d:$(StringFromList(j,list))
            endfor
            for(k=0;k<numpnts(records);k+=1)
                if(records[k]==0)
                    continue
                endif
                GetFileFolderInfo/Q/Z files[k]
                AbortOnValue V_flag!=0,3
                AbortOnValue V_logEOF!=records[k]*BL2RecordBytes,3
                BL2ReadEvents(d,k,more,1,done,total)
                done+=records[k]
            endfor
            have=have | more
        endfor
        AbortOnRTE
    catch
        Variable code=GetRTError(1),why=V_AbortCode
        BL2ProgressClose()
        for(i=0;i<numpnts(no);i+=1)
            BL2DropMethod(no[i],more)
        endfor
        if(why==4)
            return BL2LostMessage()
        endif
        if(why==3 || code)
            return BL2Fail("A waveform file is missing or has changed. Read the files again.")
        endif
        BL2Status("The extraction was stopped. The other methods are as they were.")
        return -1
    endtry
    BL2ProgressClose()
    BL2Touch()
    BL2Update()
    BL2Status("The new method is ready for "+BL2Big(total)+" events.")
    return 0
End

Function BL2DropMethod(Variable series,Variable methods)
    DFREF sd=BL2Folder(series)
    NVAR have=sd:methods
    String list=BL2MethodColumns(methods)
    Variable i
    for(i=0;i<ItemsInList(list);i+=1)
        Wave/Z w=sd:$(StringFromList(i,list))
        if(WaveExists(w))
            KillWaves/Z w
        endif
    endfor
    have=have & ~methods
    return 0
End

// For each run of a series: 1 when its proton file can be found.
Function/WAVE BL2FileHere(DFREF sd)
    Wave/T fp=sd:run_proton_file
    Variable i,n=numpnts(fp)
    Make/FREE/D/N=(n) here=0
    for(i=0;i<n;i+=1)
        if(strlen(fp[i]))
            GetFileFolderInfo/Q/Z fp[i]
            here[i]=V_flag==0 && V_isFile
        endif
    endfor
    return here
End

// Read the two waveforms of one event again from its file.
Function BL2Waveform(DFREF sd,Variable event,Wave spec,Wave pre)
    Wave ei=sd:event_index,ew=sd:event_row
    Wave/T fp=sd:run_proton_file
    Variable k=ei[event],problem
    Variable ref=BL2OpenData(fp[k],(ew[event]+1)*BL2RecordBytes)
    if(ref<0)
        return -1
    endif
    Make/FREE/W/N=(BL2Words) raw
    problem=BL2ReadPart(ref,ew[event]*BL2RecordBytes,raw,BL2Attempts(fp[k]))
    Close ref
    if(problem)
        return -1
    endif
    spec=raw[p+4]
    pre=raw[p+BL2Samples+8]
    return 0
End

// Count the protons

// Signal window over background window. The standard BL2 analysis counts the first and the
// last sample of both windows. When the windows touch, the sample between them is in both.
Function BL2WindowScale(Variable m)
    Wave Set=root:BL2:Set
    Variable extra=Set[%IncludeStop],a=BL2Of("SigA",m),b=BL2Of("SigB",m),c=BL2Of("BkgA",m),d=BL2Of("BkgB",m)
    return (b-a+extra)/(d-c+extra)
End

Function/S BL2WindowProblem(Variable m)
    Variable a=BL2Of("SigA",m),b=BL2Of("SigB",m),c=BL2Of("BkgA",m),d=BL2Of("BkgB",m)
    if(!(a>=0 && a<b && b<=BL2Samples))
        return "The signal window must lie inside the waveform."
    endif
    if(!(c>=0 && c<d && d<=BL2Samples))
        return "The background window must lie inside the waveform."
    endif
    if(max(a,c)<min(b,d))
        return "The signal and background windows overlap."
    endif
    if(BL2Of("Cut",m)!=0 && BL2Of("CutLow",m)>=BL2Of("CutHigh",m))
        return "The lower energy cut must be below the upper one."
    endif
    return ""
End

// The runs that enter the count. When a series has neutron files, only the runs with
// both files count, so the protons and the neutrons come from the same openings.
Function BL2MarkRuns(DFREF sd)
    Wave ru=sd:run_use,rp=sd:run_proton,rq=sd:run_neutron
    Variable n=numpnts(ru),i,pairs=0
    for(i=0;i<n;i+=1)
        pairs+=ru[i] && rp[i] && rq[i]
    endfor
    Make/O/D/N=(n) sd:run_counted/WAVE=rc
    rc=ru[p] && rp[p] && (pairs==0 || rq[p])
    return pairs
End

// Energies of the signal and background windows of one series, for the peak search. This
// uses every run that is switched on.
Function BL2WindowEnergies(Variable series,Variable m,Wave inside,Wave outside)
    DFREF sd=BL2Folder(series)
    Wave/Z e=sd:$(BL2Tag(m)+"_energy"),when=sd:$(BL2Tag(m)+"_time")
    if(!WaveExists(e))
        return 0
    endif
    Wave ei=sd:event_index,ru=sd:run_use,Set=root:BL2:Set
    Variable a=BL2Of("SigA",m),b=BL2Of("SigB",m),c=BL2Of("BkgA",m),d=BL2Of("BkgB",m),stop=Set[%IncludeStop],n=numpnts(e)
    if(n==0)
        return 0
    endif
    Make/FREE/B/N=(n) inWindow=ru[ei[p]] && numtype(e[p])==0 && when[p]>=a && when[p]<b+stop
    Extract/FREE e,one,inWindow[p]==1 && e[p]>0
    inWindow=ru[ei[p]] && numtype(e[p])==0 && when[p]>=c && when[p]<d+stop
    Extract/FREE e,two,inWindow[p]==1
    BL2Append(inside,one)
    BL2Append(outside,two)
    return numpnts(one)
End

// Counts in the signal window minus the scaled background, with the variance.
Function BL2NetHistogram(Wave inside,Wave outside,Variable start,Variable width,Variable bins,Variable scale,Wave net,Wave spreadSq)
    Redimension/N=(bins) net,spreadSq
    Make/FREE/D/N=(bins) raw=0,under=0
    if(numpnts(inside)>0)
        Make/FREE/D/N=(bins) h1
        Histogram/B={start,width,bins}/DP inside,h1
        raw=h1[p]
    endif
    if(numpnts(outside)>0)
        Make/FREE/D/N=(bins) h2
        Histogram/B={start,width,bins}/DP outside,h2
        under=h2[p]
    endif
    net=raw[p]-scale*under[p]
    spreadSq=raw[p]+scale^2*under[p]
    SetScale/P x,start+width/2,width,net,spreadSq
    return 0
End

// Sum of five neighbors, with nothing outside the ends.
Function BL2BoxSum(Wave w,Wave out)
    Variable n=numpnts(w)
    Make/FREE/D/N=(n+4) pad=0
    pad[2,n+1]=w[p-2]
    Redimension/N=(n) out
    out=pad[p]+pad[p+1]+pad[p+2]+pad[p+3]+pad[p+4]
    return 0
End

// Find the single-proton peak in the background-subtracted spectrum. The fit covers 85 to
// 120 percent of the peak, because protons that lose energy in the dead layer make a tail
// on the low side. Returns the center, its error, sigma and 1 when the fit is good.
Function/WAVE BL2FindPeak(Wave inside,Wave outside,Variable scale)
    Make/FREE/D/N=4 found=NaN
    found[3]=0
    if(numpnts(inside)<20)
        return found
    endif
    Make/FREE/D/N=0 net,spreadSq,sumNet,sumVar
    // First look for the bins that stand out most from the background. A _5 file holds
    // thousands of empty openings, so the tallest bin alone would be noise.
    Variable width=BL2Quantile(inside,0.995)*1.02/160,n
    BL2NetHistogram(inside,outside,0,width,160,scale,net,spreadSq)
    BL2BoxSum(net,sumNet)
    BL2BoxSum(spreadSq,sumVar)
    Make/FREE/D/N=160 strength=sumNet[p]/sqrt(sumVar[p]+1)
    WaveStats/Q strength
    Variable top=pnt2x(net,V_maxRowLoc),i
    if(top<=0 || V_max<3)
        return found
    endif
    for(i=0;i<2;i+=1)
        BL2NetHistogram(inside,outside,0.5*top,top/40,43,scale,net,spreadSq)
        if(i==0)
            BL2BoxSum(net,sumNet)
            WaveStats/Q sumNet
            top=pnt2x(net,V_maxRowLoc)
        endif
    endfor
    // Without a good fit the median near the peak has to do.
    Extract/FREE inside,near,inside[p]>0.8*top && inside[p]<1.25*top
    WaveStats/Q near
    found[0]=BL2Quantile(near,0.5)
    found[2]=V_sdev*sqrt((V_npnts-1)/V_npnts)
    Make/FREE/D/N=43 weight=sqrt(max(spreadSq[p],1))
    Variable low=ceil((0.85*top-pnt2x(net,0))/deltax(net)+1e-9),high=floor((1.20*top-pnt2x(net,0))/deltax(net)-1e-9)
    Make/FREE/D/N=4 best={0,1,top,0.12*top}
    best[1]=max(1,WaveMax(net,pnt2x(net,low),pnt2x(net,high)))
    Make/FREE/D/N=4 error=NaN
    if(BL2FitGauss(net,weight,low,high,best,error,"1000")==0)
        Variable sigma=abs(best[3])/sqrt(2)
        if(abs(best[2]/top-1)<0.15 && sigma>0 && sigma<0.4*top && numtype(error[2])==0)
            found[0]=best[2]
            found[1]=error[2]
            found[2]=sigma
            found[3]=1
        endif
    endif
    return found
End

// Igor's gauss fit with weights inside a data folder that disappears afterwards.
// hold has a 1 for each coefficient that stays fixed. Returns 0 when the fit is good.
Function BL2FitGauss(Wave data,Wave weight,Variable low,Variable high,Wave best,Wave error,String hold)
    DFREF old=GetDataFolderDFR()
    SetDataFolder NewFreeDataFolder()
    Duplicate data,y1
    Duplicate weight,w1
    Duplicate best,c1
    Variable V_FitError=0,V_FitQuitReason=0,V_FitOptions=4,V_FitMaxIters=200,bad
    CurveFit/G/H=hold/N/Q/W=2 gauss,kwCWave=c1,y1[low,high]/W=w1/I=1
    bad=GetRTError(1)!=0 || V_FitError!=0
    if(!bad)
        Wave W_sigma
        best=c1[p]
        best[3]=abs(c1[3])
        error=W_sigma[p]
        bad=numtype(sum(best))!=0
    endif
    SetDataFolder old
    return bad
End

// Peak of one series and of all series together, for every method that is loaded.
Function BL2Peaks(Variable m)
    DFREF base=root:BL2
    Wave no=base:SerNo
    String mt=BL2Tag(m)
    Variable i,n=numpnts(no),scale=BL2WindowScale(m)
    DFREF res=BL2Results()
    Make/O/D/N=(n+1,4) res:$("peak_"+mt)/WAVE=out=NaN
    Make/FREE/D/N=0 allIn,allOut
    for(i=0;i<n;i+=1)
        Make/FREE/D/N=0 inside,outside
        BL2WindowEnergies(no[i],m,inside,outside)
        Wave one=BL2FindPeak(inside,outside,scale)
        out[i][]=one[q]
        BL2Append(allIn,inside)
        BL2Append(allOut,outside)
    endfor
    Wave together=BL2FindPeak(allIn,allOut,scale)
    out[n][]=together[q]
    return 0
End

// keV for one digitizer count of this method.
Function BL2Factor(Variable m)
    Wave Set=root:BL2:Set
    DFREF res=BL2Results()
    Variable base=Set[%RangeV]/65536*Set[%Gain],mode=BL2Of("Scale",m)
    if(m==0 || mode==0)
        return base
    elseif(mode==2)
        return BL2Of("Value",m)>0 ? BL2Of("Value",m) : base
    endif
    // Put the single-proton peak at the same energy as in the spec amp spectrum.
    Variable known=BL2HasMethod(0) ? 0 : (BL2HasMethod(1) ? 1 : -1)
    if(known<0 || known==m)
        return base
    endif
    BL2NeedPeaks(known)
    BL2NeedPeaks(m)
    Wave a=res:$("peak_"+BL2Tag(known)),b=res:$("peak_"+BL2Tag(m))
    Variable last=DimSize(a,0)-1
    if(numtype(a[last][0]+b[last][0])!=0)
        return base
    endif
    return base*a[last][0]/b[last][0]
End

// Each result remembers the state it was made in, so nothing is worked out twice.
Function BL2NeedPeaks(Variable m)
    Wave state=root:BL2:peakState
    NVAR changes=root:BL2:changes
    if(state[m]==changes)
        return 0
    endif
    BL2Peaks(m)
    state[m]=changes
    return 1
End

// The proton bands in digitizer counts, one row with start and end for each. The first band starts low enough to keep
// the tail of the single protons, the others change halfway between the peaks.
Function/WAVE BL2BandRanges(Variable row,Variable m)
    Wave Set=root:BL2:Set
    Wave/T words=root:BL2:SetText
    DFREF res=BL2Results()
    Variable mode=BL2Of("Bands",m),i,k=1
    if(mode==2)
        String text=words[%$("Edges_"+BL2Tag(m))]
        if(strlen(text)==0)
            text="10,30,50,70,90"
        endif
        Wave typed=BL2ReadBands(text)
        // Rounded far below one digitizer count, so a whole number that was typed stays whole.
        typed=round(1e4*typed[p][q]/BL2Factor(m))/1e4
        return typed
    endif
    BL2NeedPeaks(m)
    Wave peaks=res:$("peak_"+BL2Tag(m))
    Variable last=DimSize(peaks,0)-1,use=row
    if(mode==1 || peaks[row][3]!=1)
        use=last
    endif
    if(numtype(peaks[use][0])!=0)
        use=row
    endif
    Variable center=peaks[use][0],sigma=peaks[use][2]
    if(numtype(center)!=0)
        Make/FREE/D/N=(0,2) none
        return none
    endif
    if(mode==3)
        // The four bands of my 2023 procedures: four widths around the first peak, and
        // each of the next bands symmetric about 2, 3 and 4 times the peak.
        Make/FREE/D/N=5 wide
        wide[0]=max(center-4*sqrt(2)*sigma,0)
        wide[1]=center+4*sqrt(2)*sigma
        for(i=2;i<5;i+=1)
            wide[i]=2*i*center-wide[i-1]
        endfor
        if(wide[2]>wide[1] && wide[3]>wide[2] && wide[4]>wide[3])
            Wave four=BL2EdgeRanges(wide)
            return four
        endif
    endif
    Variable number=limit(round(Set[%BandNumber]),1,BL2MaxBands)
    Make/FREE/D/N=(number+1) edges=p==0 ? Set[%BandLowest]*center : (p+0.5)*center
    Wave halfway=BL2EdgeRanges(edges)
    return halfway
End

// Count one series with one method. This fills, in the folder of the series,
//   spec_window    1 signal, -1 background, 3 the sample in both, 2 before the signal, 0 elsewhere
//   spec_protons   number of the band, 0 outside of all bands
//   spec_class     where the event ends up, see BL2ClassNames
//   spec_timing    weight in the timing spectrum: 1, -scale or 0
//   spec_direct    weight in the direct count: band times 1 or -scale
//   count_spec     one row for each run, bands_spec one row for each band,
//   total_spec     the whole series
// and the same with gauss_ or trap_ in front for the other methods.
Function BL2CountSeries(Variable row,Variable m)
    DFREF base=root:BL2
    Wave no=base:SerNo,Set=base:Set
    DFREF sd=BL2Folder(no[row])
    String mt=BL2Tag(m)
    Wave/Z e=sd:$(mt+"_energy"),when=sd:$(mt+"_time")
    if(!WaveExists(e))
        return -1
    endif
    Wave ei=sd:event_index,ro=sd:run_openings,rn=sd:run_number,railA=sd:event_spec_rail,railB=sd:event_preamp_rail
    BL2MarkRuns(sd)
    Wave rc=sd:run_counted
    Variable n=numpnts(e),runs=numpnts(rn),scale=BL2WindowScale(m),stop=Set[%IncludeStop],i,j
    Variable a=BL2Of("SigA",m),b=BL2Of("SigB",m)+stop,c=BL2Of("BkgA",m),d=BL2Of("BkgB",m)+stop,early=BL2Of("PreA",m),late=BL2Of("PreB",m)
    Variable cut=BL2Of("Cut",m),low=BL2CutFrom(m),high=BL2CutTo(m)
    Wave ranges=BL2BandRanges(row,m)
    Wave edges=BL2RangeEdges(ranges)
    Duplicate/O ranges,sd:$("ranges_"+mt)
    Duplicate/O edges,sd:$("edges_"+mt)
    Variable bands=DimSize(ranges,0)
    Make/O/B/N=(n) sd:$(mt+"_window")/WAVE=win,sd:$(mt+"_protons")/WAVE=band=0,sd:$(mt+"_class")/WAVE=class=0
    Make/O/N=(n) sd:$(mt+"_timing")/WAVE=tw=0,sd:$(mt+"_direct")/WAVE=dw=0
    Make/FREE/B/N=(n) pass=0,used=0
    if(n>0)
        win=numtype(e[p]+when[p])!=0 ? 0 : ((when[p]>=a && when[p]<b) ? 1 : ((when[p]>=c && when[p]<d) ? -1 : ((when[p]>=early && when[p]<late) ? 2 : 0)))
        win=(win[p]==1 && when[p]>=c && when[p]<d) ? 3 : win[p]
        pass=numtype(e[p]+when[p])==0 && (cut==0 || (e[p]>=low && e[p]<high))
        used=rc[ei[p]]
        for(i=0;i<bands;i+=1)
            band=(pass[p] && e[p]>=ranges[i][0] && e[p]<ranges[i][1]) ? i+1 : band[p]
        endfor
        Make/FREE/B/N=(n) sig=win[p]==1 || win[p]==3,bkg=win[p]==-1 || win[p]==3,timed=used[p] && (cut!=1 || pass[p])
        tw=timed[p]*(sig[p]-scale*bkg[p])
        dw=used[p]*band[p]*(sig[p]-scale*bkg[p])
        // The numbers belong to the list BL2ClassNames, 1 to 8 for the bands.
        Variable lowest=bands>0 ? edges[0] : 0,start=min(a,c),finish=max(b,d)
        class=numtype(e[p]+when[p])!=0 ? 16 : (win[p]==-1 ? 12 : (when[p]<start ? 13 : (when[p]>=finish ? 14 : 15)))
        class=sig[p] ? (band[p]>0 ? band[p] : (!pass[p] ? 11 : (e[p]<lowest ? 9 : 10))) : class[p]
    endif
    // Sums for each run
    Variable columns=ItemsInList(BL2CountCols)
    Make/O/D/N=(runs,columns) sd:$("count_"+mt)/WAVE=out=0
    BL2Labels(out,1,BL2CountCols)
    out[][%run]=rn[p]
    out[][%openings]=rc[p]*ro[p]
    if(n>0)
        Make/FREE/D/N=(n) value=used[p]
        BL2SumRuns(ei,value,out,"events")
        value=used[p] && numtype(e[p]+when[p])!=0
        BL2SumRuns(ei,value,out,"not_found")
        value=timed[p]*sig[p]
        BL2SumRuns(ei,value,out,"signal")
        value=timed[p]*bkg[p]
        BL2SumRuns(ei,value,out,"background")
        // The events that direct counting can use: those of the energy cut
        value=used[p] && pass[p] && sig[p]
        BL2SumRuns(ei,value,out,"signal_cut")
        value=used[p] && pass[p] && bkg[p]
        BL2SumRuns(ei,value,out,"background_cut")
        value=timed[p]*(sig[p]+scale^2*bkg[p])
        BL2SumRuns(ei,value,out,"net_sd")
        value=dw[p]
        BL2SumRuns(ei,value,out,"direct")
        value=used[p]*band[p]^2*(sig[p]+scale^2*bkg[p])
        BL2SumRuns(ei,value,out,"direct_sd")
        value=used[p] && win[p]==2
        BL2SumRuns(ei,value,out,"early")
        value=used[p] && class[p]==14
        BL2SumRuns(ei,value,out,"later")
        value=used[p] && class[p]==15
        BL2SumRuns(ei,value,out,"between")
        value=used[p] && class[p]==9
        BL2SumRuns(ei,value,out,"below")
        value=used[p] && class[p]==10
        BL2SumRuns(ei,value,out,"above")
        value=used[p] && class[p]==11
        BL2SumRuns(ei,value,out,"cut_out")
        if(m==2)
            value=used[p] && railB[p]
        else
            value=used[p] && railA[p]
        endif
        BL2SumRuns(ei,value,out,"rails")
    endif
    BL2FinishCount(out,scale,bands)
    // The whole series. The Poisson correction uses the summed counts and not the sum of
    // the corrected runs.
    Make/FREE/D/N=(1,columns) whole=0
    BL2Labels(whole,1,BL2CountCols)
    for(j=1;j<columns;j+=1)
        Make/FREE/D/N=(runs) one=out[p][j]
        whole[0][j]=sum(one)
    endfor
    // Undo the square roots before adding the squares.
    Make/FREE/D/N=(runs) squareA=out[p][%net_sd]^2,squareB=out[p][%direct_sd]^2
    whole[0][%net_sd]=sum(squareA)
    whole[0][%direct_sd]=bands>0 ? sum(squareB) : 0
    BL2FinishCount(whole,scale,bands)
    whole[0][%run]=no[row]
    Make/O/D/N=(columns) sd:$("total_"+mt)/WAVE=total
    BL2Labels(total,0,BL2CountCols)
    total=whole[0][p]
    BL2CountBands(sd,m,ranges,win,band,used,scale)
    return 0
End

// Add up a value for the events of each run.
Function BL2SumRuns(Wave index,Wave value,Wave out,String name)
    Variable runs=DimSize(out,0)
    Make/FREE/D/N=(runs) h
    Histogram/B={-0.5,1,runs}/W=value index,h
    out[][%$name]=h[p]
    return 0
End

// Net count, Poisson correction and errors from the sums. The columns net_sd and direct_sd
// come in as sums of squares.
Function BL2FinishCount(Wave out,Variable scale,Variable bands)
    out[][%net]=out[p][%signal]-scale*out[p][%background]
    out[][%net_sd]=sqrt(out[p][%net_sd])
    out[][%direct_sd]=bands>0 ? sqrt(out[p][%direct_sd]) : NaN
    out[][%direct]=bands>0 ? out[p][%direct] : NaN
    out[][%poisson]=BL2Poisson(out[p][%net],out[p][%openings])
    out[][%poisson_sd]=numtype(out[p][%poisson])==0 ? out[p][%net_sd]/(1-out[p][%net]/out[p][%openings]) : NaN
    return 0
End

// Eq. 6.7 of my dissertation. The timing spectrum counts openings with at least one
// proton. Some of them hold more than one.
Function BL2Poisson(Variable net,Variable openings)
    if(openings<=0 || net<0 || net>=openings)
        return NaN
    endif
    return -openings*ln(1-net/openings)
End

// The bands of one series next to the number that Poisson statistics expects.
Function BL2CountBands(DFREF sd,Variable m,Wave ranges,Wave win,Wave band,Wave used,Variable scale)
    String mt=BL2Tag(m)
    Wave total=sd:$("total_"+mt)
    Variable bands=DimSize(ranges,0),i,n=numpnts(win)
    Make/O/D/N=(max(bands,1),ItemsInList(BL2BandCols)) sd:$("bands_"+mt)/WAVE=out=NaN
    BL2Labels(out,1,BL2BandCols)
    if(bands==0 || n==0)
        return 0
    endif
    Variable openings=total[%openings],average=total[%direct]/openings
    for(i=0;i<bands;i+=1)
        Make/FREE/D/N=(n) one=used[p] && band[p]==i+1 && (win[p]==1 || win[p]==3),two=used[p] && band[p]==i+1 && (win[p]==-1 || win[p]==3)
        out[i][%protons]=i+1
        out[i][%low]=ranges[i][0]
        out[i][%high]=ranges[i][1]
        out[i][%signal]=sum(one)
        out[i][%background]=sum(two)
        out[i][%net]=out[i][%signal]-scale*out[i][%background]
        out[i][%net_sd]=sqrt(out[i][%signal]+scale^2*out[i][%background])
        out[i][%counted]=(i+1)*out[i][%net]
        out[i][%counted_sd]=(i+1)*out[i][%net_sd]
        out[i][%expected]=average>0 ? openings*exp(-average)*average^(i+1)/factorial(i+1) : NaN
    endfor
    return bands
End

// Count every series with one method, but only when something has changed.
Function BL2NeedCount(Variable m)
    Wave no=root:BL2:SerNo,state=root:BL2:countState
    NVAR changes=root:BL2:changes
    if(state[m]==changes)
        return 0
    endif
    // The tables and plots show the peak also when the band edges are typed.
    BL2NeedPeaks(m)
    Variable i
    for(i=0;i<numpnts(no);i+=1)
        BL2CountSeries(i,m)
    endfor
    state[m]=changes
    return 1
End

// Total of one series by its name, for example BL2Total(9107,0,"poisson").
Function BL2Total(Variable series,Variable m,String name)
    DFREF sd=BL2Folder(series)
    BL2NeedCount(m)
    Wave/Z total=sd:$("total_"+BL2Tag(m))
    if(!WaveExists(total))
        return NaN
    endif
    return total[%$name]
End

// Count the neutrons

// Each of the four detectors has four thresholds. The DAQ counts every pulse above each
// one: c1 and c2 lie below the alphas, c3 between the alphas and the tritons, c4 above the
// tritons. PostScale is the length of the region with the two peaks over the length of the
// region above them. The standard analysis takes both as equal.
Function BL2Neutrons(Variable series)
    DFREF sd=BL2Folder(series)
    Wave Set=root:BL2:Set
    Wave rn=sd:run_number,ru=sd:run_use,rq=sd:run_neutron,rz=sd:run_neutron_openings,cs=sd:run_counters
    Variable runs=numpnts(rn),i,d,k=0
    BL2MarkRuns(sd)
    Make/O/D/N=(4*runs,ItemsInList(BL2MonitorCols)) sd:monitor/WAVE=out=NaN
    BL2Labels(out,1,BL2MonitorCols)
    for(i=0;i<runs;i+=1)
        if(!rq[i] || !ru[i])
            continue
        endif
        for(d=0;d<4;d+=1)
            out[k][%run]=rn[i]
            out[k][%index]=i
            out[k][%detector]=d+1
            out[k][%openings]=rz[i]
            out[k][%c1]=cs[i][4*d]
            out[k][%c2]=cs[i][4*d+1]
            out[k][%c3]=cs[i][4*d+2]
            out[k][%c4]=cs[i][4*d+3]
            k+=1
        endfor
    endfor
    if(k==0)
        KillWaves/Z out
        return 0
    endif
    Redimension/N=(k,-1) out
    BL2MonitorSums(out,Set[%PostScale])
    return k/4
End

Function BL2MonitorSums(Wave out,Variable post)
    out[][%pre_alpha]=out[p][%c1]-out[p][%c2]
    out[][%alpha]=out[p][%c2]-out[p][%c3]
    out[][%triton]=out[p][%c3]-out[p][%c4]
    out[][%post_triton]=out[p][%c4]
    out[][%monitor]=out[p][%c2]-(1+post)*out[p][%c4]
    out[][%monitor_sd]=sqrt(out[p][%c2]+(1+post)^2*out[p][%c4])
    Make/FREE/D/N=(DimSize(out,0)) good=out[p][%c1]>=out[p][%c2] && out[p][%c2]>=out[p][%c3] && out[p][%c3]>=out[p][%c4] && out[p][%alpha]>0 && out[p][%triton]>0
    out[][%ratio]=good[p] ? out[p][%alpha]/out[p][%triton] : NaN
    out[][%ratio_sd]=good[p] ? out[p][%ratio]*sqrt(1/out[p][%alpha]+1/out[p][%triton]) : NaN
    out[][%sigmas]=good[p] ? (out[p][%alpha]-out[p][%triton])/sqrt(out[p][%alpha]+out[p][%triton]) : NaN
    out[][%review]=good[p] ? abs(out[p][%sigmas])>=3 : 1
    return 0
End

// Neutrons from the alphas, from the tritons and from both, for each detector and for all
// four. Every neutron that reacts makes one alpha and one triton, and each detector sees
// one of them, so twice the alphas, twice the tritons and the sum should agree.
Function BL2NeutronWays(Variable series)
    DFREF sd=BL2Folder(series)
    Wave Set=root:BL2:Set
    Wave/Z m=sd:monitor
    if(!WaveExists(m))
        return -1
    endif
    Variable h=Set[%PostScale]/2,d,n=DimSize(m,0),c2,c3,c4
    Make/O/D/N=(5,13) sd:neutron_ways/WAVE=out=0
    BL2Labels(out,1,"detector;c1;c2;c3;c4;alpha;alpha_sd;triton;triton_sd;both;both_sd;difference;sigmas;")
    for(d=0;d<5;d+=1)
        out[d][%detector]=d<4 ? d+1 : 0
        Make/FREE/D/N=(n) keep=d==4 || m[p][%detector]==d+1
        Make/FREE/D/N=(n) v1=keep[p]*m[p][%c1],v2=keep[p]*m[p][%c2],v3=keep[p]*m[p][%c3],v4=keep[p]*m[p][%c4]
        c2=sum(v2)
        c3=sum(v3)
        c4=sum(v4)
        out[d][%c1]=sum(v1)
        out[d][%c2]=c2
        out[d][%c3]=c3
        out[d][%c4]=c4
        out[d][%alpha]=2*(c2-c3-h*c4)
        out[d][%alpha_sd]=2*sqrt(c2-c3+h^2*c4)
        out[d][%triton]=2*(c3-c4-h*c4)
        out[d][%triton_sd]=2*sqrt(c3-c4+h^2*c4)
        out[d][%both]=c2-(1+2*h)*c4
        out[d][%both_sd]=sqrt(c2+(1+2*h)^2*c4)
        out[d][%difference]=out[d][%alpha]-out[d][%triton]
        out[d][%sigmas]=out[d][%difference]/(2*sqrt(c2-c4))
    endfor
    return 0
End

// Alphas plus tritons of all four detectors in the counted runs, Eq. 6.15 and 6.16.
Function BL2NeutronTotal(Variable series,Variable &value,Variable &error,Variable &openings)
    DFREF sd=BL2Folder(series)
    Wave Set=root:BL2:Set
    Wave/Z m=sd:monitor
    value=NaN
    error=NaN
    openings=0
    if(!WaveExists(m))
        return 0
    endif
    Wave rc=sd:run_counted
    Variable i,n=DimSize(m,0),c2=0,c4=0,pairs=0,post=Set[%PostScale],alone=WaveMax(rc)==0
    for(i=0;i<n;i+=1)
        if(alone || rc[m[i][%index]])
            c2+=m[i][%c2]
            c4+=m[i][%c4]
            if(m[i][%detector]==1)
                openings+=m[i][%openings]
                pairs+=1
            endif
        endif
    endfor
    if(pairs>0)
        value=c2-(1+post)*c4
        error=sqrt(c2+(1+post)^2*c4)
    endif
    return pairs
End

// Monitor efficiency times the thermal velocity in cm/s, Eq. 6.20, and its error.
Function BL2EpsilonV(Variable &error)
    Wave Set=root:BL2:Set
    Variable v0=100*Set[%V0],solid=Set[%Solid]*1e-3
    // An efficiency that was measured, for example with the Alpha-Gamma device, comes first.
    if(Set[%Eps0]>0)
        error=Set[%Eps0SD]*1e-5*v0
        return Set[%Eps0]*1e-5*v0
    endif
    if(!(Set[%Density]>0 && solid>0 && solid<=1 && Set[%Sigma]>0 && Set[%Mass]>0))
        error=NaN
        return NaN
    endif
    Variable value=2*solid*Set[%Sigma]*1e-24*Set[%Density]*1e-6*Set[%Avogadro]*1e23*v0/Set[%Mass]
    error=value*sqrt((Set[%MassSD]/Set[%Mass])^2+(Set[%SigmaSD]/Set[%Sigma])^2+(Set[%DensitySD]/Set[%Density])^2+(Set[%SolidSD]/Set[%Solid])^2)
    return value
End

// Average number of neutrons inside the trap. The monitor counts neutrons with the weight
// 1/v, which is the time that a neutron spends in each cm, so the speed drops out:
// N = L rate / (epsilon0 v0).
Function BL2InTrap(Variable series,Variable &error)
    Wave ms=root:BL2:SerMS,Set=root:BL2:Set
    Variable row=BL2SeriesRow(series),value,sdValue,openings,effective,effectiveSD
    String remark
    error=NaN
    if(row<0)
        return NaN
    endif
    BL2NeutronTotal(series,value,sdValue,openings)
    Variable length=BL2TrapLength(row,remark),seconds=openings*(1e-3*ms[row]+1e-6*Set[%ExtraN])
    effective=BL2EpsilonV(effectiveSD)
    Variable inside=length*value/seconds/effective
    if(numtype(inside)!=0)
        return NaN
    endif
    error=inside*sqrt((sdValue/value)^2+(effectiveSD/effective)^2)
    return inside
End

// Straight lines through the alpha to triton ratio against the run number.
Function BL2RatioTrends(Variable series)
    DFREF sd=BL2Folder(series)
    Wave/Z m=sd:monitor
    if(!WaveExists(m))
        return -1
    endif
    Variable d
    Make/O/D/N=(4,8) sd:ratio_trends/WAVE=out=NaN
    BL2Labels(out,1,"detector;average;average_sd;slope;slope_sd;chi2;dof;probability;")
    Make/FREE/D/N=(DimSize(m,0)) row=p
    for(d=0;d<4;d+=1)
        Extract/FREE row,mine,m[p][%detector]==d+1 && numtype(m[p][%ratio])==0
        out[d][%detector]=d+1
        if(numpnts(mine)<1)
            continue
        endif
        Make/FREE/D/N=(numpnts(mine)) run=m[mine[p]][%run],ratio=m[mine[p]][%ratio],error=m[mine[p]][%ratio_sd]
        Variable average,averageSD,chi2
        average=BL2WeightedMean(ratio,error,averageSD,chi2)
        out[d][%average]=average
        out[d][%average_sd]=averageSD
        out[d][%chi2]=chi2
        out[d][%dof]=numpnts(mine)-1
        out[d][%probability]=BL2PValue(chi2,numpnts(mine)-1)
        Make/FREE/D/N=8 line=NaN
        if(BL2Line(run,ratio,error,line)==0)
            out[d][%slope]=line[1]
            out[d][%slope_sd]=line[3]
        endif
    endfor
    return 0
End

Function BL2WeightedMean(Wave value,Wave error,Variable &meanSD,Variable &chi2)
    Variable i,sw=0,sv=0,average,used=0
    for(i=0;i<numpnts(value);i+=1)
        if(numtype(value[i]+error[i])==0 && error[i]>0)
            sw+=1/error[i]^2
            sv+=value[i]/error[i]^2
            used+=1
        endif
    endfor
    chi2=0
    if(used==0)
        meanSD=NaN
        chi2=NaN
        return NaN
    endif
    average=sv/sw
    for(i=0;i<numpnts(value);i+=1)
        if(numtype(value[i]+error[i])==0 && error[i]>0)
            chi2+=((value[i]-average)/error[i])^2
        endif
    endfor
    meanSD=1/sqrt(sw)
    return average
End

// Alpha plus triton counts inside one run, from the running counts of every opening.
Function BL2CounterHistory(DFREF v,Variable series,Variable runRow,Variable points)
    DFREF sd=BL2Folder(series)
    Wave/T fn=sd:run_neutron_file
    Wave rz=sd:run_neutron_openings
    Variable n=rz[runRow],i,ref
    if(strlen(fn[runRow])==0 || n<2)
        return -1
    endif
    ref=BL2OpenData(fn[runRow],4*BL2Channels*n)
    if(ref<0)
        return -1
    endif
    Make/FREE/I/N=(n,BL2Channels) block
    FBinRead/B=3/F=3 ref,block
    Close ref
    if(GetRTError(1))
        return -1
    endif
    points=min(points,floor(n/2))
    Make/O/D/N=(points,4) v:history/WAVE=out
    Make/O/D/N=(points) v:historyOpening/WAVE=at
    Make/FREE/D/N=(points+1) edge=round(p*n/points)-1
    at=0.5*(edge[p]+edge[p+1])+1.5
    // Counts of c2 minus c4 between two openings, for one opening.
    for(i=0;i<4;i+=1)
        out[][i]=(block[edge[p+1]][4*i+1]-block[edge[p+1]][4*i+3]-(edge[p]<0 ? 0 : block[max(edge[p],0)][4*i+1]-block[max(edge[p],0)][4*i+3]))/(edge[p+1]-edge[p])
    endfor
    return points
End

// Trap length, rates and the neutron lifetime

// Length of the central trap in cm. A typed length comes first, then the sum of the
// measured electrodes and spacers, or the average electrode and spacer.
Function BL2TrapLength(Variable row,String &remark)
    DFREF base=root:BL2
    Wave Set=base:Set,e=base:SerElec,len=base:SerLen,ff=base:SerFirst,mm=base:Electrode_mm,gap=base:Spacer_mm
    remark=""
    if(numtype(len[row])==0 && len[row]>0)
        return len[row]
    endif
    Variable count=e[row],first=numtype(ff[row])==0 ? ff[row] : Set[%Door]+1
    if(!BL2Whole(count,1,BL2MaxElectrodes()))
        remark="Enter the number of electrodes"
        return NaN
    endif
    if(Set[%LengthFrom]==1)
        return count*(Set[%ElectrodeMM]+Set[%SpacerMM])/10
    endif
    if(first<1 || first+count-1>numpnts(mm))
        remark="The length table has no electrodes "+num2istr(first)+" to "+num2istr(first+count-1)
        return NaN
    endif
    Variable total=(sum(mm,first-1,first+count-2)+sum(gap,first-1,first+count-2))/10
    if(numtype(total)!=0)
        remark="Measured lengths are missing. Type them, or use the nominal ones"
    endif
    return total
End

// Factor for the trap nonlinearity, when the switch on page 5 is on. A factor that was typed
// for the series replaces the one of the trap, so there is never more than one.
Function BL2RatioFactor(Variable row,Variable &error,String &remark)
    DFREF base=root:BL2
    Wave Set=base:Set,e=base:SerElec,fa=base:SerFac,known=base:Nonlinearity,knownSD=base:NonlinearitySD
    error=0
    remark=""
    Variable typed=numtype(fa[row])==0 && fa[row]>0
    if(!Set[%Nonlinear])
        if(typed && fa[row]!=1)
            remark="Its nonlinearity factor is not used, because the switch on page 5 is off"
        endif
        return 1
    endif
    if(typed)
        return fa[row]
    endif
    if(BL2Whole(e[row],1,numpnts(known)-1))
        if(numtype(known[e[row]])==0)
            error=knownSD[e[row]]
            return known[e[row]]
        endif
    endif
    remark="No nonlinearity factor for this trap length"
    return 1
End

// Protons per second over alphas plus tritons per second.
Function BL2Ratio(Variable protons,Variable protonSD,Variable neutrons,Variable neutronSD,Variable protonTime,Variable neutronTime,Variable &error)
    error=NaN
    if(numtype(protons+protonSD)!=0 || !(neutrons>0) || !(protonTime>0) || !(neutronTime>0))
        return NaN
    endif
    Variable ratio=(protons/protonTime)/(neutrons/neutronTime)
    error=sqrt((protonSD/protonTime)^2+(ratio*neutronSD/neutronTime)^2)/(neutrons/neutronTime)
    return ratio
End

// One row for each series with everything that enters the lifetime fit.
Function BL2Rates(Variable m)
    DFREF base=root:BL2
    DFREF res=BL2Results()
    Wave no=base:SerNo,use=base:SerUse,e=base:SerElec,ms=base:SerMS,st=base:SerSet,Set=base:Set,state=base:rateState
    NVAR changes=base:changes
    if(state[m]==changes)
        return 0
    endif
    BL2NeedCount(m)
    String mt=BL2Tag(m),remark,more,note1
    Variable i,k,n=numpnts(no),value,error,opened,pairs,sdValue,factor,factorSD
    Make/O/D/N=(n,ItemsInList(BL2RateCols)) res:$("rates_"+mt)/WAVE=out=NaN
    Make/O/T/N=(n) res:$("remarks_"+mt)/WAVE=words=""
    BL2Labels(out,1,BL2RateCols)
    for(i=0;i<n;i+=1)
        DFREF sd=BL2Folder(no[i])
        Wave ru=sd:run_use
        Wave/Z total=sd:$("total_"+mt)
        out[i][%series]=no[i]
        out[i][%use]=use[i]
        out[i][%runs]=sum(ru)
        out[i][%electrodes]=e[i]
        out[i][%trap_ms]=ms[i]
        out[i][%setting]=st[i]
        out[i][%length_cm]=BL2TrapLength(i,remark)
        factor=BL2RatioFactor(i,factorSD,more)
        out[i][%factor]=factor
        out[i][%factor_sd]=factorSD
        note1=remark
        if(strlen(more))
            note1+=SelectString(strlen(note1)>0,"","; ")+more
        endif
        pairs=BL2NeutronTotal(no[i],value,error,opened)
        out[i][%pairs]=pairs
        out[i][%neutrons]=value
        out[i][%neutrons_sd]=error
        if(!(ms[i]>0))
            note1="Enter the trapping time"
        elseif(sum(ru)==0)
            note1="All runs are switched off"
        elseif(pairs==0)
            note1="No neutron file"
        elseif(pairs<sum(ru))
            note1+=SelectString(strlen(note1)>0,"","; ")+num2istr(sum(ru)-pairs)+" runs without a pair are left out"
        endif
        if(!WaveExists(total))
            note1="No proton file"
            words[i]=note1
            continue
        endif
        Wave peak=res:$("peak_"+mt)
        out[i][%peak]=peak[i][0]
        out[i][%peak_sd]=peak[i][1]
        out[i][%peak_sigma]=peak[i][2]
        out[i][%openings]=total[%openings]
        out[i][%proton_s]=total[%openings]*(1e-3*ms[i]+1e-6*Set[%ExtraP])
        out[i][%monitor_s]=opened*(1e-3*ms[i]+1e-6*Set[%ExtraN])
        out[i][%protons_poisson]=total[%poisson]
        out[i][%protons_poisson_sd]=total[%poisson_sd]
        out[i][%protons_direct]=total[%direct]
        out[i][%protons_direct_sd]=total[%direct_sd]
        if(ms[i]>0 && pairs>0)
            value=BL2Ratio(out[i][%protons_poisson],out[i][%protons_poisson_sd],out[i][%neutrons],out[i][%neutrons_sd],out[i][%proton_s],out[i][%monitor_s],sdValue)
            out[i][%ratio_poisson]=value*factor
            out[i][%ratio_poisson_sd]=sqrt((sdValue*factor)^2+(value*factorSD)^2)
            value=BL2Ratio(out[i][%protons_direct],out[i][%protons_direct_sd],out[i][%neutrons],out[i][%neutrons_sd],out[i][%proton_s],out[i][%monitor_s],sdValue)
            out[i][%ratio_direct]=value*factor
            out[i][%ratio_direct_sd]=sqrt((sdValue*factor)^2+(value*factorSD)^2)
        endif
        words[i]=note1
        BL2RunRates(i,m)
    endfor
    state[m]=changes
    return n
End

// The same for each run of one series.
Function BL2RunRates(Variable row,Variable m)
    DFREF base=root:BL2
    Wave no=base:SerNo,ms=base:SerMS,Set=base:Set
    DFREF sd=BL2Folder(no[row])
    String mt=BL2Tag(m)
    Wave c=sd:$("count_"+mt),rc=sd:run_counted,rz=sd:run_neutron_openings
    Wave/Z mon=sd:monitor
    Variable n=DimSize(c,0),i,post=Set[%PostScale],ps,ns,error,value
    Make/O/D/N=(n,11) sd:$("ratio_"+mt)/WAVE=out=NaN
    BL2Labels(out,1,"run;ratio_poisson;ratio_poisson_sd;ratio_direct;ratio_direct_sd;proton_rate;proton_rate_sd;neutron_rate;neutron_rate_sd;neutrons;neutrons_sd;")
    out[][%run]=c[p][%run]
    if(!WaveExists(mon) || !(ms[row]>0))
        return 0
    endif
    Make/FREE/D/N=(DimSize(mon,0)) index=mon[p][%index],c2=mon[p][%c2],c4=mon[p][%c4]
    Make/FREE/D/N=(n) all2,all4
    Histogram/B={-0.5,1,n}/W=c2 index,all2
    Histogram/B={-0.5,1,n}/W=c4 index,all4
    for(i=0;i<n;i+=1)
        if(!rc[i] || rz[i]==0)
            continue
        endif
        ps=c[i][%openings]*(1e-3*ms[row]+1e-6*Set[%ExtraP])
        ns=rz[i]*(1e-3*ms[row]+1e-6*Set[%ExtraN])
        out[i][%neutrons]=all2[i]-(1+post)*all4[i]
        out[i][%neutrons_sd]=sqrt(all2[i]+(1+post)^2*all4[i])
        value=BL2Ratio(c[i][%poisson],c[i][%poisson_sd],out[i][%neutrons],out[i][%neutrons_sd],ps,ns,error)
        out[i][%ratio_poisson]=value
        out[i][%ratio_poisson_sd]=error
        value=BL2Ratio(c[i][%direct],c[i][%direct_sd],out[i][%neutrons],out[i][%neutrons_sd],ps,ns,error)
        out[i][%ratio_direct]=value
        out[i][%ratio_direct_sd]=error
        out[i][%proton_rate]=c[i][%poisson]/ps
        out[i][%proton_rate_sd]=c[i][%poisson_sd]/ps
        out[i][%neutron_rate]=out[i][%neutrons]/ns
        out[i][%neutron_rate_sd]=out[i][%neutrons_sd]/ns
    endfor
    return 0
End

// Least squares line with weights 1/sd^2. The result holds the intercept, the slope, their
// errors, their covariance, chi squared and the degrees of freedom.
Function BL2Line(Wave length,Wave ratio,Wave error,Wave line)
    Variable i,n=numpnts(length),w,sw=0,mx=0,my=0,sxx=0,sxy=0,used=0
    for(i=0;i<n;i+=1)
        if(numtype(length[i]+ratio[i]+error[i])==0 && error[i]>0)
            w=1/error[i]^2
            sw+=w
            mx+=w*length[i]
            my+=w*ratio[i]
            used+=1
        endif
    endfor
    if(used<2)
        return -1
    endif
    mx/=sw
    my/=sw
    for(i=0;i<n;i+=1)
        if(numtype(length[i]+ratio[i]+error[i])==0 && error[i]>0)
            w=1/error[i]^2
            sxx+=w*(length[i]-mx)^2
            sxy+=w*(length[i]-mx)*(ratio[i]-my)
        endif
    endfor
    if(!(sxx>1e-12*sw*max(mx^2,1e-12)))
        return -1
    endif
    line[1]=sxy/sxx
    line[0]=my-line[1]*mx
    line[2]=sqrt(1/sw+mx^2/sxx)
    line[3]=sqrt(1/sxx)
    line[4]=-mx/sxx
    line[5]=0
    for(i=0;i<n;i+=1)
        if(numtype(length[i]+ratio[i]+error[i])==0 && error[i]>0)
            line[5]+=((ratio[i]-line[0]-line[1]*length[i])/error[i])^2
        endif
    endfor
    line[6]=used-2
    return 0
End

// Error of the fitted line at one position.
Function BL2LineError(Wave line,Variable at)
    return sqrt(max(0,line[2]^2+2*at*line[4]+(at*line[3])^2))
End

StrConstant BL2LifeCols="intercept;slope;intercept_sd;slope_sd;covariance;chi2;dof;lifetime;counting_sd;monitor_sd;lifetime_sd;corrected;systematic_sd;corrected_sd;series;probability;proton_eff_sd;length_sd;"

// Fit the rate ratio against the trap length. The slope is epsilonP/(epsilon0 v0 tau), Eq. 3.11
// and 6.21 of my dissertation. The errors of the slope, the monitor, the proton efficiency and
// the lengths are independent, so their squares add up.
// leave is the row of a series to leave out, or -1. Returns 0 when there is a lifetime.
Function BL2FitLife(Variable m,Variable direct,Variable leave,Wave out)
    DFREF res=BL2Results()
    BL2Rates(m)
    Wave rate=res:$("rates_"+BL2Tag(m))
    Variable n=DimSize(rate,0),i,k=0
    String name=SelectString(direct,"ratio_poisson","ratio_direct")
    Redimension/N=(ItemsInList(BL2LifeCols)) out
    BL2Labels(out,0,BL2LifeCols)
    out=NaN
    if(n==0)
        return -1
    endif
    Make/FREE/D/N=(n) length=NaN,ratio=NaN,error=NaN,row=NaN
    for(i=0;i<n;i+=1)
        if(i!=leave && rate[i][%use] && rate[i][%length_cm]>0 && rate[i][%$(name+"_sd")]>0 && numtype(rate[i][%$name])==0)
            length[k]=rate[i][%length_cm]
            ratio[k]=rate[i][%$name]
            error[k]=rate[i][%$(name+"_sd")]
            row[k]=i
            k+=1
        endif
    endfor
    out[%series]=k
    if(k<2)
        return -1
    endif
    Redimension/N=(k) length,ratio,error,row
    if(BL2Line(length,ratio,error,out)!=0)
        return -1
    endif
    out[%probability]=BL2PValue(out[%chi2],out[%dof])
    Variable effective,effectiveSD
    effective=BL2EpsilonV(effectiveSD)
    if(!(out[%slope]>0) || numtype(effective)!=0)
        return -2
    endif
    Wave Set=root:BL2:Set
    out[%lifetime]=Set[%EffP]/(out[%slope]*effective)
    out[%counting_sd]=out[%lifetime]*out[%slope_sd]/out[%slope]
    out[%monitor_sd]=out[%lifetime]*effectiveSD/effective
    out[%proton_eff_sd]=out[%lifetime]*Set[%EffPSD]/Set[%EffP]
    out[%length_sd]=out[%lifetime]*BL2LengthError(length,error,row)
    Variable known=out[%monitor_sd]^2+out[%proton_eff_sd]^2+out[%length_sd]^2
    out[%lifetime_sd]=sqrt(out[%counting_sd]^2+known)
    Variable shift,shiftSD
    shift=BL2Corrections(shiftSD)
    out[%corrected]=out[%lifetime]+shift
    out[%systematic_sd]=sqrt(known+shiftSD^2)
    out[%corrected_sd]=sqrt(out[%counting_sd]^2+out[%systematic_sd]^2)
    return 0
End

// Each correction counts once. The nonlinearity can be a factor on page 5 or a row of the table
// on page 6, the protons that scatter back can be in the efficiency εp or in the table, and a
// name can be in the table twice.

// The effect behind a name: small letters without spaces and signs, and one word for the two
// effects that also have another place in the program.
Function/S BL2Effect(String name)
    String out="",one
    Variable i
    name=LowerStr(name)
    if(strsearch(name,"backscat",0)>=0 || strsearch(name,"back scat",0)>=0 || strsearch(name,"back-scat",0)>=0)
        return "backscatter"
    endif
    for(i=0;i<strlen(name);i+=1)
        one=name[i]
        if(!GrepString(one,"[ _.,:()-]"))
            out+=one
        endif
    endfor
    if(strsearch(out,"nonlinear",0)>=0)
        return "nonlinearity"
    endif
    return out
End

// What happens to one row: 0 switched off, 1 it counts, 2 the factors of page 5 correct the
// same effect, 3 it is part of the proton efficiency, 4 a row above has the same effect.
Function BL2CorrectionState(Variable row)
    DFREF base=root:BL2
    Wave Set=base:Set,use=base:CorrUse
    Wave/T name=base:CorrName
    if(!use[row])
        return 0
    endif
    String effect=BL2Effect(name[row])
    if(cmpstr(effect,"nonlinearity")==0 && Set[%Nonlinear])
        return 2
    elseif(cmpstr(effect,"backscatter")==0 && (Set[%EffP]!=1 || Set[%EffPSD]>0))
        return 3
    endif
    Variable i
    for(i=0;i<row;i+=1)
        if(use[i] && strlen(effect)>0 && cmpstr(BL2Effect(name[i]),effect)==0)
            return 4
        endif
    endfor
    return 1
End

StrConstant BL2CorrectionWords="off;counts;off, the factors on page 5 correct it;off, it is part of εp;off, a row above has the same effect;"

// Sum of the systematic corrections that are switched on.
Function BL2Corrections(Variable &error)
    DFREF base=root:BL2
    Wave a=base:CorrSeconds,b=base:CorrSD
    Variable i,total=0,square=0
    for(i=0;i<numpnts(a);i+=1)
        if(BL2CorrectionState(i)==1)
            total+=a[i]
            square+=b[i]^2
        endif
    endfor
    error=sqrt(square)
    return total
End

// What is applied to the lifetime on the screen, in a few words.
Function/S BL2CorrectionText()
    DFREF base=root:BL2
    DFREF res=BL2Results()
    Wave Set=base:Set
    Wave/T name=base:CorrName
    Wave/Z rate=res:$("rates_"+BL2Tag(Set[%Method]))
    Variable i,k=0,used=0,all=0
    String text="",one=""
    if(Set[%Nonlinear])
        text="nonlinearity factors"
        if(WaveExists(rate))
            for(i=0;i<DimSize(rate,0);i+=1)
                if(rate[i][%use])
                    all+=1
                    used+=rate[i][%factor]!=1
                endif
            endfor
            if(used<all)
                text+=" for "+num2istr(used)+" of "+num2istr(all)+" series"
            endif
        endif
    endif
    for(i=0;i<numpnts(name);i+=1)
        if(BL2CorrectionState(i)==1)
            k+=1
            one=name[i]
        endif
    endfor
    if(k>0)
        text+=SelectString(strlen(text)>0,"",",  ")
        if(k==1)
            text+=BL2Clip(LowerStr(one[0])+one[1,Inf],30)
        else
            text+=num2istr(k)+" from the table"
        endif
    endif
    return SelectString(strlen(text)>0,"none",text)
End

// Keep each correction in one place after a choice. The last choice counts. from is a row of the
// table, -1 for the switch on page 5 and -2 for the efficiency εp. Returns a message.
Function/S BL2OnePlace(Variable from)
    DFREF base=root:BL2
    Wave Set=base:Set,use=base:CorrUse
    Wave/T name=base:CorrName
    Variable i
    String effect,text=""
    if(from>=0)
        if(!use[from])
            return ""
        endif
        effect=BL2Effect(name[from])
        if(cmpstr(effect,"nonlinearity")==0 && Set[%Nonlinear])
            Set[%Nonlinear]=0
            text="This row now corrects the nonlinearity. I switched off the factors on page 5, so that it is corrected once."
        elseif(cmpstr(effect,"backscatter")==0 && (Set[%EffP]!=1 || Set[%EffPSD]>0))
            use[from]=0
            return "Protons that scatter back are already part of the proton detection efficiency εp. Set εp to 1 ± 0 in Constants and efficiencies to use this row instead."
        endif
        for(i=0;i<numpnts(use);i+=1)
            if(i!=from && use[i] && strlen(effect)>0 && cmpstr(BL2Effect(name[i]),effect)==0)
                use[i]=0
                text="Two rows have the same effect. I switched off the other one, so that it is corrected once."
            endif
        endfor
        return text
    endif
    for(i=0;i<numpnts(use);i+=1)
        effect=BL2Effect(name[i])
        if(from==-1 && use[i] && Set[%Nonlinear] && cmpstr(effect,"nonlinearity")==0)
            use[i]=0
            text="The factors on this page now correct the nonlinearity. I switched off the row \""+name[i]+"\" on page 6, so that it is corrected once."
        elseif(from==-2 && use[i] && (Set[%EffP]!=1 || Set[%EffPSD]>0) && cmpstr(effect,"backscatter")==0)
            use[i]=0
            text="Protons that scatter back are part of εp. I switched off the row \""+name[i]+"\" on page 6, so that they are corrected once."
        endif
    endfor
    return text
End

// The lifetime with one choice changed at a time. Everything here uses the counts that are
// there, so only the rates and the fit are done again.
Function BL2LifeChoices()
    DFREF base=root:BL2
    DFREF res=BL2Results()
    Wave Set=base:Set,use=base:CorrUse
    Variable m=Set[%Method],direct=Set[%CountBy],k=0,i,j,active=0
    Make/O/T/N=20 res:choice_name/WAVE=name=""
    Make/O/D/N=(20,4) res:choices/WAVE=out=NaN
    BL2Labels(out,1,"lifetime;lifetime_sd;change;chi2;")
    Duplicate/FREE Set,keep
    Duplicate/FREE use,keepUse
    BL2OneChoice(m,direct,"Choices on the panel",name,out,k,keep,keepUse)
    for(i=0;i<2;i+=1)
        if(BL2ValueSource()!=i)
            for(j=0;j<ItemsInList(BL2ValueSet);j+=1)
                String key=StringFromList(j,BL2ValueSet)
                Set[%$key]=BL2ValueOf(key,i+1)
            endfor
            BL2OneChoice(m,direct,"Constants of "+StringFromList(i,"the standard analysis v0.4;Nico et al. 2005;"),name,out,k,keep,keepUse)
        endif
    endfor
    Set[%LengthFrom]=!keep[%LengthFrom]
    BL2OneChoice(m,direct,SelectString(keep[%LengthFrom],"Nominal trap lengths","Measured trap lengths"),name,out,k,keep,keepUse)
    Set[%Nonlinear]=!keep[%Nonlinear]
    BL2OneChoice(m,direct,SelectString(keep[%Nonlinear],"With the nonlinearity factors","Without the nonlinearity factors"),name,out,k,keep,keepUse)
    for(i=0;i<numpnts(use);i+=1)
        active+=BL2CorrectionState(i)==1
    endfor
    if(active)
        use=0
        BL2OneChoice(m,direct,"Without the corrections of the table",name,out,k,keep,keepUse)
    endif
    BL2OneChoice(m,!direct,SelectString(direct,"Direct counting of the protons","Poisson counting of the protons"),name,out,k,keep,keepUse)
    for(i=0;i<3;i+=1)
        if(i!=m && BL2HasMethod(i) && strlen(BL2WindowProblem(i))==0)
            BL2OneChoice(i,direct,"Energy and time from the "+StringFromList(i,"maximum;Gaussian fit;trapezoid filter;"),name,out,k,keep,keepUse)
        endif
    endfor
    Redimension/N=(max(k,1),-1) out
    Redimension/N=(max(k,1)) name
    BL2Rates(m)
    return k
End

Function BL2OneChoice(Variable m,Variable direct,String text,Wave/T name,Wave out,Variable &k,Wave keep,Wave keepUse)
    Wave Set=root:BL2:Set,use=root:BL2:CorrUse,state=root:BL2:rateState
    Make/FREE/D/N=1 one
    // The rates belong to other settings now.
    state=-1
    if(BL2FitLife(m,direct,-1,one)==0)
        name[k]=text
        out[k][%lifetime]=one[%corrected]
        out[k][%lifetime_sd]=one[%corrected_sd]
        out[k][%change]=out[k][%lifetime]-out[0][%lifetime]
        out[k][%chi2]=one[%chi2]
        k+=1
    endif
    Set=keep
    use=keepUse
    state=-1
    return k
End

// The lifetime of the choice on the screen, in the wave Results:life.
Function BL2Fit()
    DFREF res=BL2Results()
    Wave Set=root:BL2:Set
    Make/O/D/N=1 res:life/WAVE=life
    return BL2FitLife(Set[%Method],Set[%CountBy],-1,life)
End

// Lifetime for every method and both ways to count.
Function BL2AllLifetimes()
    DFREF res=BL2Results()
    Variable m,d,k=0
    Make/O/D/N=(6,ItemsInList(BL2LifeCols)+2) res:lifetimes/WAVE=out=NaN
    Make/O/T/N=6 res:lifetime_names/WAVE=names=""
    BL2Labels(out,1,"method;direct;"+BL2LifeCols)
    for(m=0;m<3;m+=1)
        if(!BL2HasMethod(m))
            continue
        endif
        for(d=0;d<2;d+=1)
            Make/FREE/D/N=1 one
            BL2FitLife(m,d,-1,one)
            out[k][2,DimSize(out,1)-1]=one[q-2]
            out[k][0]=m
            out[k][1]=d
            names[k]=BL2MethodName(m)+SelectString(d,", Poisson counting",", direct counting")
            k+=1
        endfor
    endfor
    Redimension/N=(max(k,1),-1) out
    Redimension/N=(max(k,1)) names
    return k
End

// Lifetime without each of the series in turn.
Function BL2LeaveOne(Variable m,Variable direct)
    DFREF res=BL2Results()
    Wave no=root:BL2:SerNo,use=root:BL2:SerUse
    Variable i,k=0,n=numpnts(no)
    Make/O/D/N=(n,5) res:leave_one/WAVE=out=NaN
    BL2Labels(out,1,"series;lifetime;lifetime_sd;chi2;dof;")
    for(i=0;i<n;i+=1)
        if(!use[i])
            continue
        endif
        Make/FREE/D/N=1 one
        if(BL2FitLife(m,direct,i,one)==0)
            out[k][%series]=no[i]
            out[k][%lifetime]=one[%lifetime]
            out[k][%lifetime_sd]=one[%counting_sd]
            out[k][%chi2]=one[%chi2]
            out[k][%dof]=one[%dof]
            k+=1
        endif
    endfor
    Redimension/N=(max(k,1),-1) out
    return k
End

// The deep count: where every record goes and how far the total can move

// Table 1. Every record of the counted runs is in exactly one row, so the rows add up to
// the number of records. The last row holds the trap openings without any record.
Function BL2Audit(Variable series,Variable m)
    DFREF res=BL2Results()
    DFREF sd=BL2Folder(series)
    BL2NeedCount(m)
    String mt=BL2Tag(m)
    Wave class=sd:$(mt+"_class"),ei=sd:event_index,rc=sd:run_counted,e=sd:$(mt+"_energy"),when=sd:$(mt+"_time")
    Wave total=sd:$("total_"+mt)
    Variable i,n=numpnts(class),kinds=ItemsInList(BL2ClassNames)
    Make/O/T/N=(kinds+2) res:audit_name/WAVE=name
    Make/O/D/N=(kinds+2) res:audit_records/WAVE=count=0,res:audit_percent/WAVE=part=0,res:audit_energy/WAVE=ae=NaN
    name[0,kinds-1]=StringFromList(p,BL2ClassNames)
    name[kinds]="All records"
    name[kinds+1]="Trap openings without a record"
    Variable factor=BL2Factor(m)
    if(n>0)
        for(i=0;i<kinds;i+=1)
            Extract/FREE e,mine,class[p]==i+1 && rc[ei[p]]
            count[i]=numpnts(mine)
            if(numpnts(mine)>0)
                ae[i]=mean(mine)*factor
            endif
        endfor
    endif
    count[kinds]=sum(count,0,kinds-1)
    count[kinds+1]=total[%openings]-count[kinds]
    part=100*count[p]/max(count[kinds],1)
    part[kinds+1]=NaN
    // Zero when every record has found its place.
    return count[kinds]-total[%events]
End

// Table 2. The two counts use the same events, so their difference has a smaller error
// than the two errors suggest. It follows from the weights of the single events.
Function BL2TwoCounts(Variable series,Variable m,Variable &error)
    DFREF sd=BL2Folder(series)
    BL2NeedCount(m)
    String mt=BL2Tag(m)
    Wave tw=sd:$(mt+"_timing"),dw=sd:$(mt+"_direct"),total=sd:$("total_"+mt)
    Variable n=numpnts(tw),empty=1-total[%net]/total[%openings]
    error=NaN
    if(n==0 || numtype(total[%poisson]+total[%direct])!=0)
        return NaN
    endif
    Make/FREE/D/N=(n) square=(dw[p]-tw[p]/empty)^2
    error=sqrt(sum(square))
    return total[%direct]-total[%poisson]
End

// Table 3. Events that need a second look, counted in the signal window.
Function BL2Flags(Variable series,Variable m)
    DFREF res=BL2Results()
    DFREF sd=BL2Folder(series)
    BL2NeedCount(m)
    String mt=BL2Tag(m)
    Wave win=sd:$(mt+"_window"),band=sd:$(mt+"_protons"),ei=sd:event_index,rc=sd:run_counted,railA=sd:event_spec_rail,railB=sd:event_preamp_rail
    Wave/Z pulses=sd:trap_pulses,complete=sd:trap_complete,b0=sd:spec_protons,b1=sd:gauss_protons,b2=sd:trap_protons,edge=sd:spec_edge,ok=sd:gauss_ok
    Variable n=numpnts(win),k=0,i
    Make/O/T/N=9 res:flag_name/WAVE=name
    Make/O/D/N=9 res:flag_records/WAVE=count=NaN
    name={"Signal window, all records","Spec amp reaches the end of the digitizer range","Preamp reaches the end of the digitizer range","Two or more separate steps in the preamp","Two or more steps, but counted as one proton","One step, but counted as two or more protons","Trapezoid without both crossings","Gaussian fit without a result","The methods see different numbers of protons"}
    if(n==0)
        return -1
    endif
    Make/FREE/D/N=(n) mine=rc[ei[p]] && (win[p]==1 || win[p]==3),value
    count[0]=sum(mine)
    value=mine[p] && railA[p]
    count[1]=sum(value)
    value=mine[p] && railB[p]
    count[2]=sum(value)
    if(WaveExists(pulses))
        value=mine[p] && pulses[p]>1
        count[3]=sum(value)
        value=mine[p] && pulses[p]>1 && band[p]==1
        count[4]=sum(value)
        value=mine[p] && pulses[p]==1 && band[p]>1
        count[5]=sum(value)
        value=mine[p] && !complete[p]
        count[6]=sum(value)
    endif
    if(WaveExists(ok))
        value=mine[p] && !ok[p]
        count[7]=sum(value)
    endif
    Variable have=WaveExists(pulses)+WaveExists(ok)+WaveExists(edge)
    if(have>1)
        for(i=0;i<3;i+=1)
            if(BL2HasMethod(i))
                BL2NeedCount(i)
            endif
        endfor
        value=0
        if(WaveExists(b0) && WaveExists(b1))
            value=value[p] || b0[p]!=b1[p]
        endif
        if(WaveExists(b0) && WaveExists(b2))
            value=value[p] || b0[p]!=b2[p]
        endif
        if(WaveExists(b1) && WaveExists(b2))
            value=value[p] || b1[p]!=b2[p]
        endif
        value=value[p] && mine[p]
        count[8]=sum(value)
    endif
    return 0
End

// Table 4. The count with one choice changed at a time. A good count hardly moves. The
// error of each change is the root of the difference of the two variances, because the two
// counts share most of their events.
Function BL2Variants(Variable series,Variable m)
    DFREF res=BL2Results()
    Wave Set=root:BL2:Set
    Variable row=BL2SeriesRow(series),i,k=0
    BL2NeedCount(m)
    Duplicate/FREE Set,keep
    String mt=BL2Tag(m)
    DFREF sd=BL2Folder(series)
    Make/O/T/N=20 res:variant_name/WAVE=name=""
    Make/O/D/N=(20,8) res:variants/WAVE=out=NaN
    BL2Labels(out,1,"poisson;poisson_sd;direct;direct_sd;poisson_change;poisson_change_sd;direct_change;direct_change_sd;")
    Variable a=BL2Of("SigA",m),b=BL2Of("SigB",m),c=BL2Of("BkgA",m),d=BL2Of("BkgB",m)
    BL2OneVariant(row,m,"Settings on the Protons page",name,out,k,keep)
    BL2PutOf("SigA",m,a-20)
    BL2OneVariant(row,m,"Signal window starts 20 samples earlier",name,out,k,keep)
    BL2PutOf("SigA",m,a+20)
    BL2OneVariant(row,m,"Signal window starts 20 samples later",name,out,k,keep)
    BL2PutOf("SigB",m,b-50)
    BL2OneVariant(row,m,"Signal window ends 50 samples earlier",name,out,k,keep)
    BL2PutOf("SigB",m,b+50)
    BL2PutOf("BkgA",m,max(c,b+50))
    BL2PutOf("BkgB",m,max(c,b+50)+d-c)
    BL2OneVariant(row,m,"Signal window ends 50 samples later",name,out,k,keep)
    BL2PutOf("BkgB",m,min(BL2Samples,d+d-c))
    BL2OneVariant(row,m,"Longer background window",name,out,k,keep)
    BL2PutOf("BkgA",m,BL2Of("PreA",m))
    BL2PutOf("BkgB",m,BL2Of("PreB",m))
    BL2OneVariant(row,m,"Background from before the signal window",name,out,k,keep)
    Set[%BandLowest]=0.2
    BL2PutOf("Bands",m,0)
    BL2OneVariant(row,m,"Lowest band starts at 20 % of the peak",name,out,k,keep)
    Set[%BandLowest]=0.4
    BL2PutOf("Bands",m,0)
    BL2OneVariant(row,m,"Lowest band starts at 40 % of the peak",name,out,k,keep)
    BL2PutOf("Bands",m,1)
    BL2OneVariant(row,m,"Bands from the peak of all series",name,out,k,keep)
    BL2PutOf("Bands",m,2)
    BL2OneVariant(row,m,"Fixed bands in keV",name,out,k,keep)
    BL2PutOf("Bands",m,3)
    BL2OneVariant(row,m,"Bands of four widths, as in 2023",name,out,k,keep)
    Set[%IncludeStop]=!keep[%IncludeStop]
    BL2OneVariant(row,m,SelectString(keep[%IncludeStop],"Both end samples of the windows count","Last sample of the windows does not count"),name,out,k,keep)
    Wave edges=sd:$("edges_"+mt)
    if(numpnts(edges)>1)
        BL2PutOf("Cut",m,1)
        BL2PutOf("CutLow",m,edges[0])
        BL2PutOf("CutHigh",m,1e6)
        BL2OneVariant(row,m,"No energies below the lowest band",name,out,k,keep)
        BL2PutOf("Cut",m,1)
        BL2PutOf("CutLow",m,-1e6)
        BL2PutOf("CutHigh",m,edges[numpnts(edges)-1])
        BL2OneVariant(row,m,"No energies above the last band",name,out,k,keep)
    endif
    Redimension/N=(k,-1) out
    Redimension/N=(k) name
    // Put the marks of the events back to the settings on the screen.
    Set=keep
    BL2CountSeries(row,m)
    return k
End

Function BL2OneVariant(Variable row,Variable m,String text,Wave/T name,Wave out,Variable &k,Wave keep)
    Wave Set=root:BL2:Set,no=root:BL2:SerNo
    if(strlen(BL2WindowProblem(m))==0)
        DFREF sd=BL2Folder(no[row])
        BL2CountSeries(row,m)
        Wave total=sd:$("total_"+BL2Tag(m))
        name[k]=text
        out[k][0]=total[%poisson]
        out[k][1]=total[%poisson_sd]
        out[k][2]=total[%direct]
        out[k][3]=total[%direct_sd]
        out[k][4]=out[k][0]-out[0][0]
        out[k][5]=sqrt(abs(out[k][1]^2-out[0][1]^2))
        out[k][6]=out[k][2]-out[0][2]
        out[k][7]=sqrt(abs(out[k][3]^2-out[0][3]^2))
        k+=1
    endif
    Set=keep
    return k
End

// Count against the end of the signal window, its start, or the lowest energy. The
// background window keeps its length and moves out of the way.
Function BL2Scan1D(DFREF v,Variable series,Variable m,String what)
    Wave Set=root:BL2:Set
    Variable row=BL2SeriesRow(series),i,n=17,k=0,value,length
    BL2NeedCount(m)
    DFREF sd=BL2Folder(series)
    Wave total=sd:$("total_"+BL2Tag(m))
    Duplicate/FREE Set,keep
    Variable a=BL2Of("SigA",m),b=BL2Of("SigB",m),c=BL2Of("BkgA",m),d=BL2Of("BkgB",m)
    DFREF res=BL2Results()
    Wave peaks=res:$("peak_"+BL2Tag(m))
    Variable center=numtype(peaks[row][0])==0 ? peaks[row][0] : 10000
    length=d-c
    Make/O/D/N=(n) v:scanAt/WAVE=at=NaN,v:scanPoisson/WAVE=y1=NaN,v:scanPoissonSD/WAVE=s1=NaN,v:scanDirect/WAVE=y2=NaN,v:scanDirectSD/WAVE=s2=NaN,v:scanChange/WAVE=u1=NaN,v:scanChangeSD/WAVE=u2=NaN
    Variable ref=total[%poisson],refSD=total[%poisson_sd]
    for(i=0;i<n;i+=1)
        strswitch(what)
            case "end":
                value=round(a+(b-a)*(0.35+0.0875*i))
                BL2PutOf("SigB",m,value)
                BL2PutOf("BkgA",m,max(c,value))
                BL2PutOf("BkgB",m,max(c,value)+length)
                break
            case "start":
                value=round(a-160+20*i)
                BL2PutOf("SigA",m,value)
                break
            default:
                value=center*0.05*i
                BL2PutOf("Cut",m,1)
                BL2PutOf("CutLow",m,value)
                BL2PutOf("CutHigh",m,1e6)
        endswitch
        if(strlen(BL2WindowProblem(m))==0)
            BL2CountSeries(row,m)
            at[k]=value
            y1[k]=total[%poisson]
            s1[k]=total[%poisson_sd]
            y2[k]=total[%direct]
            s2[k]=total[%direct_sd]
            u1[k]=100*(y1[k]-ref)/ref
            u2[k]=100*sqrt(abs(s1[k]^2-refSD^2))/ref
            k+=1
        endif
        Set=keep
    endfor
    Redimension/N=(max(k,1)) at,y1,s1,y2,s2,u1,u2
    BL2CountSeries(row,m)
    return k
End

// Protons that arrive outside of the peak. Protons from decays in flight were never trapped
// and can arrive at any time, and pulses at the end of the range come from high-energy
// particles. Both rates are for one second of trapping time.
Function BL2OutsideRates(Variable series,Variable m,Wave out)
    DFREF sd=BL2Folder(series)
    Wave ms=root:BL2:SerMS,Set=root:BL2:Set
    BL2NeedCount(m)
    String mt=BL2Tag(m)
    Wave win=sd:$(mt+"_window"),band=sd:$(mt+"_protons"),ei=sd:event_index,rc=sd:run_counted,total=sd:$("total_"+mt),class=sd:$(mt+"_class")
    Wave rail=sd:$(SelectString(m==2,"event_spec_rail","event_preamp_rail"))
    Redimension/N=12 out
    BL2Labels(out,0,"early;early_sd;later;later_sd;early_like;early_like_sd;later_like;later_like_sd;rail;rail_sd;seconds;window_us;")
    out=NaN
    Variable n=numpnts(win),row=BL2SeriesRow(series),us=Set[%SampleUS]
    if(n==0)
        return -1
    endif
    Variable seconds=total[%openings]*(1e-3*ms[row]+1e-6*Set[%ExtraP])
    Variable first=max(1,min(BL2Of("PreB",m),BL2Of("SigA",m))-BL2Of("PreA",m))*us,second=(BL2Of("BkgB",m)-BL2Of("BkgA",m)+Set[%IncludeStop])*us
    Make/FREE/D/N=(n) value=rc[ei[p]] && win[p]==2
    // Records in each window for one microsecond and a thousand openings.
    out[%early]=sum(value)/first/total[%openings]*1000
    out[%early_sd]=sqrt(sum(value))/first/total[%openings]*1000
    value=rc[ei[p]] && (win[p]==-1 || win[p]==3)
    out[%later]=sum(value)/second/total[%openings]*1000
    out[%later_sd]=sqrt(sum(value))/second/total[%openings]*1000
    // Pulses with the energy of one to four protons outside of the signal window, for one
    // second of trapping time.
    value=rc[ei[p]] && win[p]==2 && band[p]>0
    out[%early_like]=sum(value)/seconds
    out[%early_like_sd]=sqrt(sum(value))/seconds
    value=rc[ei[p]] && (win[p]==-1 || win[p]==3) && band[p]>0
    out[%later_like]=sum(value)/seconds
    out[%later_like_sd]=sqrt(sum(value))/seconds
    value=rc[ei[p]] && rail[p]
    out[%rail]=sum(value)/seconds
    out[%rail_sd]=sqrt(sum(value))/seconds
    out[%seconds]=seconds
    out[%window_us]=first
    return 0
End

// Table 5. How often two methods find the same number of protons.
Function BL2Agreement(DFREF v,Variable series,Variable m1,Variable m2)
    DFREF sd=BL2Folder(series)
    BL2NeedCount(m1)
    BL2NeedCount(m2)
    Wave b1=sd:$(BL2Tag(m1)+"_protons"),b2=sd:$(BL2Tag(m2)+"_protons"),w1=sd:$(BL2Tag(m1)+"_window"),ei=sd:event_index,rc=sd:run_counted
    Make/O/D/N=(5,5) v:agreement/WAVE=out=0
    Variable i,n=numpnts(b1),same=0,all=0
    for(i=0;i<n;i+=1)
        if(rc[ei[i]] && (w1[i]==1 || w1[i]==3))
            out[min(b1[i],4)][min(b2[i],4)]+=1
            all+=1
            same+=b1[i]==b2[i]
        endif
    endfor
    return all>0 ? 100*same/all : NaN
End

// Position and width of the one, two, three ... proton peaks of the net spectrum.
Function BL2PeakFits(Variable series,Variable m)
    DFREF res=BL2Results()
    DFREF sd=BL2Folder(series)
    BL2NeedCount(m)
    String mt=BL2Tag(m)
    Variable row=BL2SeriesRow(series),k,rows=0,bins,scale=BL2WindowScale(m)
    Wave peaks=res:$("peak_"+mt),edges=sd:$("edges_"+mt),e=sd:$(mt+"_energy"),win=sd:$(mt+"_window"),ei=sd:event_index,rc=sd:run_counted
    Make/O/D/N=(BL2MaxBands,12) res:peak_fits/WAVE=out=NaN
    BL2Labels(out,1,"protons;center;center_sd;sigma;sigma_sd;counts;height;low;high;chi2;dof;bin;")
    Variable center=peaks[row][0],sigma=peaks[row][2]
    if(numtype(center+sigma)!=0 || numpnts(e)==0)
        Redimension/N=(1,-1) out
        return 0
    endif
    Extract/FREE e,inside,(win[p]==1 || win[p]==3) && rc[ei[p]]
    Extract/FREE e,outside,(win[p]==-1 || win[p]==3) && rc[ei[p]]
    for(k=1;k<numpnts(edges);k+=1)
        Variable half=1.4*sigma*sqrt(k),low=k*center-(k==1 ? 1.2 : 1.6)*half,high=k*center+1.3*half
        bins=k==1 ? 24 : 16
        Make/FREE/D/N=0 net,spreadSq
        BL2NetHistogram(inside,outside,low,(high-low)/bins,bins,scale,net,spreadSq)
        if(sum(net)<40)
            continue
        endif
        WaveStats/Q net
        Make/FREE/D/N=(bins) weight=max(1,sqrt(spreadSq[p]))
        Make/FREE/D/N=4 best={0,1,1,1},error=NaN
        best[1]=max(V_max,1)
        best[2]=pnt2x(net,V_maxRowLoc)
        best[3]=sqrt(2)*sigma*sqrt(k)
        if(BL2FitGauss(net,weight,0,bins-1,best,error,"1000")!=0)
            continue
        endif
        if(!(best[2]>low && best[2]<high) || numtype(error[1]+error[2]+error[3])!=0)
            continue
        endif
        Make/FREE/D/N=(bins) miss=((net[p]-best[1]*exp(-((pnt2x(net,p)-best[2])/best[3])^2))/weight[p])^2
        out[rows][%protons]=k
        out[rows][%center]=best[2]
        out[rows][%center_sd]=error[2]
        out[rows][%sigma]=best[3]/sqrt(2)
        out[rows][%sigma_sd]=error[3]/sqrt(2)
        out[rows][%height]=best[1]
        out[rows][%counts]=best[1]*best[3]*sqrt(pi)/deltax(net)
        out[rows][%low]=low
        out[rows][%high]=high
        out[rows][%chi2]=sum(miss)
        out[rows][%dof]=bins-3
        out[rows][%bin]=deltax(net)
        rows+=1
    endfor
    Redimension/N=(max(rows,1),-1) out
    return rows
End

// Median energy and time of the single protons, and the average baseline and noise, for
// each run.
Function BL2RunTrends(Variable series,Variable m)
    DFREF sd=BL2Folder(series)
    BL2NeedCount(m)
    String mt=BL2Tag(m)
    Wave e=sd:$(mt+"_energy"),when=sd:$(mt+"_time"),win=sd:$(mt+"_window"),band=sd:$(mt+"_protons"),ei=sd:event_index,rn=sd:run_number,ru=sd:run_use,rf=sd:run_first,rr=sd:run_records
    Wave base=sd:$(mt+"_baseline")
    // The Gaussian fit has no noise of its own. Its RMS distance from the data does the job.
    Wave noise=sd:$(StringFromList(m,"spec_noise;gauss_rmse;trap_noise;"))
    Variable i,n=numpnts(rn),q1,q2
    Make/O/D/N=(n,9) sd:trends/WAVE=out=NaN
    BL2Labels(out,1,"run;energy;energy_sd;time;time_sd;baseline;baseline_sd;noise;noise_sd;")
    for(i=0;i<n;i+=1)
        out[i][%run]=rn[i]
        if(!ru[i] || rr[i]<3)
            continue
        endif
        Variable a=rf[i],b=rf[i]+rr[i]-1
        Make/FREE/D/N=(rr[i]) ee=((win[p+a]==1 || win[p+a]==3) && band[p+a]==1) ? e[p+a] : NaN,tt=((win[p+a]==1 || win[p+a]==3) && band[p+a]==1) ? when[p+a] : NaN,bb=base[p+a],nn=noise[p+a]
        Extract/FREE ee,e1,numtype(ee[p])==0
        Extract/FREE tt,t1,numtype(tt[p])==0
        if(numpnts(e1)>2)
            out[i][%energy]=BL2Quantile(e1,0.5)
            out[i][%energy_sd]=1.2533*(BL2Quantile(e1,0.75)-BL2Quantile(e1,0.25))/1.349/sqrt(numpnts(e1))
            out[i][%time]=BL2Quantile(t1,0.5)
            out[i][%time_sd]=1.2533*(BL2Quantile(t1,0.75)-BL2Quantile(t1,0.25))/1.349/sqrt(numpnts(t1))
        endif
        WaveStats/Q bb
        out[i][%baseline]=V_avg
        out[i][%baseline_sd]=V_sdev/sqrt(max(V_npnts,1))
        WaveStats/Q nn
        out[i][%noise]=V_avg
        out[i][%noise_sd]=V_sdev/sqrt(max(V_npnts,1))
    endfor
    return n
End

// Try other trapezoid filters on the same waveforms. A good filter gives a narrow peak.
Function BL2FilterScan(Variable series)
    DFREF res=BL2Results()
    DFREF sd=BL2Folder(series)
    Wave Set=root:BL2:Set
    Wave/T words=root:BL2:SetText
    String rises=words[%ScanRise],tops=words[%ScanTop],message
    Variable nr=ItemsInList(rises,","),nt=ItemsInList(tops,","),i,j,k,most=Set[%ScanEvents]
    Wave when=sd:trap_time,ei=sd:event_index,rc=sd:run_counted
    Variable a=BL2Of("SigA",2),b=BL2Of("SigB",2),c=BL2Of("BkgA",2),d=BL2Of("BkgB",2),scale=BL2WindowScale(2)
    Make/FREE/D/N=(numpnts(when)) row=p
    Wave here=BL2FileHere(sd)
    Extract/FREE row,chosen,rc[ei[p]] && here[ei[p]] && ((when[p]>=a && when[p]<b) || (when[p]>=c && when[p]<d))
    Variable n=min(numpnts(chosen),most)
    if(n<50)
        return BL2Fail("The scan needs at least 50 events in the two time windows, with their waveform files on this computer.")
    endif
    // Spread the choice evenly over the series.
    Make/FREE/D/N=(n) use=chosen[floor(p*numpnts(chosen)/n)]
    Make/FREE/W/N=(BL2Samples,n) waves
    BL2ProgressOpen("Trying "+num2istr(nr*nt)+" filters on "+num2istr(n)+" events")
    Make/O/D/N=(nr) res:scan_rise/WAVE=xr=str2num(StringFromList(p,rises,","))
    Make/O/D/N=(nt) res:scan_top/WAVE=yt=str2num(StringFromList(p,tops,","))
    Make/O/D/N=(nr,nt) res:scan_width/WAVE=width=NaN,res:scan_doubles/WAVE=doubles=NaN
    try
        for(i=0;i<n;i+=1)
            Make/FREE/D/N=(BL2Samples) spec,pre
            AbortOnValue BL2Waveform(sd,use[i],spec,pre)!=0,3
            waves[][i]=pre[p]
            if(mod(i,100)==0)
                BL2ProgressStep(0.5*i/n,"Reading waveforms")
            endif
        endfor
        Duplicate/FREE Set,cfg
        for(i=0;i<nr;i+=1)
            for(j=0;j<nt;j+=1)
                if(2*xr[i]+yt[j]>=BL2Samples)
                    continue
                endif
                cfg[%ERise]=xr[i]
                cfg[%ETop]=yt[j]
                Make/FREE/D/N=(n) energy
                MultiThread energy=BL2FilterEnergy(waves,p,cfg)
                Extract/FREE energy,inside,when[use[p]]>=a && when[use[p]]<b && energy[p]>0
                Extract/FREE energy,outside,when[use[p]]>=c && when[use[p]]<d
                Wave peak=BL2FindPeak(inside,outside,scale)
                if(peak[3]==1)
                    width[i][j]=100*2*sqrt(2*ln(2))*peak[2]/peak[0]
                    doubles[i][j]=100*BL2Between(inside,outside,scale,1.5*peak[0],2.5*peak[0])/BL2Between(inside,outside,scale,0.3*peak[0],1.5*peak[0])
                endif
                sprintf message,"Rise %d, top %d",xr[i],yt[j]
                BL2ProgressStep(0.5+0.5*(i*nt+j+1)/(nr*nt),message)
            endfor
        endfor
        AbortOnRTE
    catch
        Variable code=GetRTError(1)
        BL2ProgressClose()
        if(V_AbortCode==3 || code)
            return BL2Fail("The waveform files of this series cannot be opened.")
        endif
        return -1
    endtry
    BL2ProgressClose()
    return 0
End

ThreadSafe Function BL2FilterEnergy(Wave waves,Variable k,Wave cfg)
    Make/FREE/D/N=(BL2Samples) pre=waves[p][k]
    Wave one=BL2Trapezoid(pre,cfg)
    return one[0]
End

Function BL2Between(Wave inside,Wave outside,Variable scale,Variable low,Variable high)
    Variable a=0,b=0
    if(numpnts(inside)>0)
        Extract/FREE inside,one,inside[p]>=low && inside[p]<high
        a=numpnts(one)
    endif
    if(numpnts(outside)>0)
        Extract/FREE outside,two,outside[p]>=low && outside[p]<high
        b=numpnts(two)
    endif
    return a-scale*b
End

// Am-241 calibration. The wave holds counts, its x scaling the amplitude in mV.
Function BL2FitAmericium(Wave counts,Variable low,Variable high,Wave out)
    Variable a=ceil((low-pnt2x(counts,0))/deltax(counts)),b=floor((high-pnt2x(counts,0))/deltax(counts)),n=numpnts(counts)
    a=max(a,0)
    b=min(b,n-1)
    Redimension/N=9 out
    BL2Labels(out,0,"baseline;height;center;width;center_sd;sigma;gain;gain_sd;chi2;")
    out=NaN
    if(b-a<7)
        return -1
    endif
    Make/FREE/D/N=(n) data=counts[p],weight=sqrt(max(counts[p],1))
    SetScale/P x,pnt2x(counts,0),deltax(counts),data
    Make/FREE/D/N=0 smoothed
    Make/FREE/D/N=(b-a+1) part=counts[p+a]
    BL2BoxSum(part,smoothed)
    WaveStats/Q smoothed
    Make/FREE/D/N=4 best,error=NaN
    best[0]=max(BL2Quantile(part,0.1),0)
    best[1]=WaveMax(part)
    best[2]=pnt2x(data,a+V_maxRowLoc)
    best[3]=(high-low)/8
    if(BL2FitGauss(data,weight,a,b,best,error,"0000")!=0)
        return -1
    endif
    if(!(best[2]>low && best[2]<high))
        return -1
    endif
    Make/FREE/D/N=(b-a+1) miss=((data[p+a]-best[0]-best[1]*exp(-((pnt2x(data,p+a)-best[2])/best[3])^2))/weight[p+a])^2
    out[0,3]=best[p]
    out[%center_sd]=error[2]
    out[%sigma]=best[3]/sqrt(2)
    out[%gain]=1000*BL2AmKeV/best[2]
    out[%gain_sd]=out[%gain]*error[2]/best[2]
    out[%chi2]=sum(miss)/(b-a+1-4)
    return 0
End

// Plots. Every plot is an ordinary Igor graph, so everything on it can be changed with a
// double-click. The waves of a graph are in a data folder of their own, and a finished
// figure keeps its waves when the analysis changes.

// The plots of one page, as "key:title;".
Function/S BL2PlotList(Variable page)
    switch(page)
        case 0:
            return "map_side:Arrival time against energy with both spectra;map:Arrival time against energy, map alone;timing:Arrival time spectrum;energy:Energy spectrum;records:Events in each run;"
        case 1:
            return "wave_spec:Spec amp waveform;wave_pre:Preamp waveform and trapezoid;pile_spec:Spec amp waveforms together;pile_pre:Preamp waveforms together;filter_width:Trapezoid filter scan, peak width;filter_doubles:Trapezoid filter scan, double protons;"
        case 2:
            return "timing:Arrival time spectrum;net:Counting protons in the energy spectrum;map_side:Arrival time against energy with both spectra;map:Arrival time against energy, map alone;energy:Energy spectrum;multiplicity:Protons in one opening;peak_fits:Fits to the proton peaks;shape:Pulse shape against energy;three_methods:Energy spectra of the methods;two_energy:Energy from two methods;two_time:Time from two methods;by_method:Protons counted with each method;trends:Stability from run to run;"
        case 3:
            return "alpha_triton:Alpha to triton ratio;monitor_rates:Neutron monitor rate;regions:Counts between the thresholds;pulls:Alphas minus tritons;ways:Three ways to count the neutrons;history:Rate inside one run;pair_rates:Proton rate against neutron rate;slow:System readings from the _4 files;"
        case 4:
            return "trap:The proton trap;by_length:Energy spectrum for each trap length;lengths:Protons and neutrons of each series;"
        case 5:
            return "life:Neutron lifetime;by_run:Rate ratio of each run;all_lives:Lifetime with each method;choices:Lifetime with one choice changed;leave_one:One series left out;test:Systematic test;"
        case 6:
            return "audit:Where every record goes;variants:Count with one choice changed;scan_end:Count against the window end;scan_start:Count against the window start;scan_cut:Count against the lowest energy;multiplicity:Protons in one opening;agreement:Protons seen by two methods;outside:Pulses outside of the arrival peak;"
        case 7:
            return "map_side:Arrival time against energy with both spectra;map:Arrival time against energy, map alone;timing:Arrival time spectrum;net:Counting protons in the energy spectrum;life:Neutron lifetime;"
    endswitch
    return ""
End

Function/S BL2PlotTitle(String key)
    Variable i
    String title=""
    for(i=0;i<8;i+=1)
        title=StringByKey(key,BL2PlotList(i))
        if(strlen(title))
            return title
        endif
    endfor
    return key
End

// All plots once, in the order of the pages.
Function/S BL2AllPlots()
    Variable i,j
    String out="",list,key
    for(i=0;i<7;i+=1)
        list=BL2PlotList(i)
        for(j=0;j<ItemsInList(list);j+=1)
            key=StringFromList(0,StringFromList(j,list),":")
            if(WhichListItem(key,out)<0)
                out+=key+";"
            endif
        endfor
    endfor
    return out
End

// Draw one plot into the graph g. Its waves go to the data folder v. Returns an empty text
// or the reason why there is no plot.
Function/S BL2DrawPlot(String key,String g,DFREF v,Variable big)
    Wave Set=root:BL2:Set,no=root:BL2:SerNo
    Variable series=Set[%Series],m=Set[%Method]
    if(numpnts(no)==0)
        return "Read some files first."
    endif
    String protons="map;map_side;timing;energy;records;net;multiplicity;peak_fits;shape;trends;by_run;life;leave_one;test;audit;variants;scan_end;scan_start;scan_cut;outside;pair_rates;by_length;lengths;wave_spec;wave_pre;pile_spec;pile_pre;three_methods;two_energy;two_time;by_method;agreement;all_lives;choices;"
    String neutrons="alpha_triton;monitor_rates;regions;pulls;ways;history;pair_rates;by_run;"
    if(WhichListItem(key,protons)>=0 && !BL2HasProtons(series))
        return "This series has no proton events."
    endif
    if(WhichListItem(key,neutrons)>=0 && !BL2HasNeutrons(series))
        return "This series has no neutron files."
    endif
    if(WhichListItem(key,protons)>=0)
        if(!BL2HasMethod(m))
            return "The events have no result of this method yet. Add it on the Files page."
        endif
        String problem=BL2WindowProblem(m)
        if(strlen(problem))
            return problem
        endif
        BL2NeedCount(m)
    endif
    if(WhichListItem(key,"three_methods;two_energy;two_time;by_method;agreement;")>=0)
        if(BL2HasMethod(0)+BL2HasMethod(1)+BL2HasMethod(2)<2)
            return "This plot needs two methods. Add another one on the Files page."
        endif
    endif
    strswitch(key)
        case "map":
            return BL2PlotMap(g,v,series,m,big,0)
        case "map_side":
            return BL2PlotMap(g,v,series,m,big,1)
        case "timing":
            return BL2PlotTiming(g,v,series,m,big)
        case "energy":
            return BL2PlotEnergy(g,v,series,m,big)
        case "records":
            return BL2PlotRecords(g,v,series,big)
        case "net":
            return BL2PlotNet(g,v,series,m,big)
        case "multiplicity":
            return BL2PlotMultiplicity(g,v,series,m,big)
        case "peak_fits":
            return BL2PlotPeaks(g,v,series,m,big)
        case "shape":
            return BL2PlotShape(g,v,series,m,big)
        case "three_methods":
            return BL2PlotMethods(g,v,series,big)
        case "two_energy":
            return BL2PlotTwo(g,v,series,m,"energy",big)
        case "two_time":
            return BL2PlotTwo(g,v,series,m,"time",big)
        case "by_method":
            return BL2PlotByMethod(g,v,series,big)
        case "trends":
            return BL2PlotTrends(g,v,series,m,big)
        case "wave_spec":
            return BL2PlotSpecWave(g,v,series,big)
        case "wave_pre":
            return BL2PlotPreWave(g,v,series,big)
        case "pile_spec":
            return BL2PlotPile(g,v,series,m,0,big)
        case "pile_pre":
            return BL2PlotPile(g,v,series,m,1,big)
        case "filter_width":
            return BL2PlotScan2D(g,v,0,big)
        case "filter_doubles":
            return BL2PlotScan2D(g,v,1,big)
        case "alpha_triton":
            return BL2PlotAlphaTriton(g,v,series,big)
        case "monitor_rates":
            return BL2PlotMonitorRates(g,v,series,big)
        case "regions":
            return BL2PlotRegions(g,v,series,big)
        case "pulls":
            return BL2PlotPulls(g,v,series,big)
        case "ways":
            return BL2PlotWays(g,v,series,big)
        case "history":
            return BL2PlotHistory(g,v,series,big)
        case "slow":
            return BL2PlotSlow(g,v,series,big)
        case "pair_rates":
            return BL2PlotPairRates(g,v,series,m,big)
        case "trap":
            return BL2PlotTrap(g,v,series,big)
        case "by_length":
            return BL2PlotByLength(g,v,m,big)
        case "lengths":
            return BL2PlotTotals(g,v,m,big)
        case "life":
            return BL2PlotLife(g,v,m,big)
        case "by_run":
            return BL2PlotByRun(g,v,series,m,big)
        case "all_lives":
            return BL2PlotLives(g,v,big)
        case "choices":
            return BL2PlotChoices(g,v,m,big)
        case "leave_one":
            return BL2PlotLeaveOne(g,v,m,big)
        case "test":
            return BL2PlotTest(g,v,m,big)
        case "audit":
            return BL2PlotAudit(g,v,series,m,big)
        case "variants":
            return BL2PlotVariants(g,v,series,m,big)
        case "scan_end":
            return BL2PlotScan1D(g,v,series,m,"end",big)
        case "scan_start":
            return BL2PlotScan1D(g,v,series,m,"start",big)
        case "scan_cut":
            return BL2PlotScan1D(g,v,series,m,"cut",big)
        case "agreement":
            return BL2PlotAgreement(g,v,series,big)
        case "outside":
            return BL2PlotOutside(g,v,series,m,big)
    endswitch
    return "There is no plot with this name."
End

// Units and names

// A sample number on the time axis of the screen, and back.
Function BL2TimeValue(Variable sample)
    Wave Set=root:BL2:Set
    if(Set[%TimeUnit]==0)
        return (sample-Set[%Trigger])*Set[%SampleUS]
    elseif(Set[%TimeUnit]==1)
        return sample-Set[%Trigger]
    endif
    return sample
End

Function BL2TimeSample(Variable value)
    Wave Set=root:BL2:Set
    if(Set[%TimeUnit]==0)
        return round(1e6*(value/Set[%SampleUS]+Set[%Trigger]))/1e6
    elseif(Set[%TimeUnit]==1)
        return value+Set[%Trigger]
    endif
    return value
End

Function BL2TimeStep()
    Wave Set=root:BL2:Set
    return Set[%TimeUnit]==0 ? Set[%SampleUS] : 1
End

Function/S BL2TimeLabel()
    Wave Set=root:BL2:Set
    String text
    switch(Set[%TimeUnit])
        case 0:
            return "Time after the trigger (µs)"
        case 1:
            sprintf text,"Time bin after the trigger (each bin = %g µs)",Set[%SampleUS]
            return text
    endswitch
    sprintf text,"Sample number (each sample = %g µs)",Set[%SampleUS]
    return text
End

Function/S BL2TimeShort()
    Wave Set=root:BL2:Set
    return StringFromList(Set[%TimeUnit],"µs;bins;samples;")
End

// Digitizer counts times this number give the energy axis of the screen.
Function BL2EnergyScale(Variable m)
    Wave Set=root:BL2:Set
    if(Set[%EnergyUnit]==0)
        return BL2Factor(m)
    elseif(Set[%EnergyUnit]==1)
        return 1
    endif
    return Set[%RangeV]/65536
End

Function/S BL2EnergyShort()
    Wave Set=root:BL2:Set
    return StringFromList(Set[%EnergyUnit],"keV;a.u.;V;")
End

Function/S BL2EnergyLabel()
    Wave Set=root:BL2:Set
    return StringFromList(Set[%EnergyUnit],"Proton energy (keV);Proton energy (arbitrary unit);Pulse height (V);")
End

// The energy axis settings are in keV. This gives them in the unit on the screen.
Function BL2FromKeV(Variable value,Variable m)
    return value*BL2EnergyScale(m)/BL2Factor(m)
End

// The other way: a number in the unit on the screen in keV
Function BL2InKeV(Variable value,Variable m)
    return value*BL2Factor(m)/BL2EnergyScale(m)
End

// How an energy is written in the unit on the screen: 20.21 keV, 6573 a.u. or 0.4012 V
Function/S BL2EnergyFormat()
    Wave Set=root:BL2:Set
    return StringFromList(Set[%EnergyUnit],"%.2f;%.0f;%.4f;")
End

// An energy in digitizer counts with the unit on the screen
Function/S BL2EnergyWritten(Variable counts,Variable m)
    return BL2Cell(counts*BL2EnergyScale(m),BL2EnergyFormat())+" "+BL2EnergyShort()
End

// A time in samples with the unit on the screen
Function/S BL2TimeWritten(Variable sample)
    Wave Set=root:BL2:Set
    return BL2Cell(BL2TimeValue(sample),StringFromList(Set[%TimeUnit],"%.2f;%.1f;%.1f;"))+" "+BL2TimeShort()
End

Function/S BL2SeriesName(Variable series)
    Wave e=root:BL2:SerElec,ms=root:BL2:SerMS
    Variable row=BL2SeriesRow(series)
    String text="Series "+num2istr(series),more
    if(row<0)
        return text
    endif
    if(e[row]>0)
        text+=", "+num2istr(e[row])+" electrodes"
    endif
    if(ms[row]>0)
        sprintf more,", %g ms",ms[row]
        text+=more
    endif
    return text
End

Function/S BL2Subtitle(Variable series,Variable m)
    return BL2SeriesName(series)+",  "+BL2MethodName(m)
End

// Looks

Function BL2Rgb(String name,Variable &red,Variable &green,Variable &blue)
    strswitch(name)
        case "blue":
        case "spec":
            red=4626
            green=14649
            blue=46517
            break
        case "red":
        case "gauss":
            red=55255
            green=6425
            blue=7196
            break
        case "green":
        case "trap":
            red=0
            green=35466
            blue=24158
            break
        case "orange":
            red=55769
            green=24415
            blue=514
            break
        case "purple":
            red=36494
            green=15163
            blue=45232
            break
        case "brown":
            red=36000
            green=28000
            blue=7900
            break
        case "pink":
            red=58339
            green=4626
            blue=28270
            break
        case "gray":
            red=30000
            green=31500
            blue=34500
            break
        default:
            red=4400
            green=6200
            blue=10000
    endswitch
    return 0
End

// Colors for a number of curves, from blue over green and yellow to red.
Function BL2Ramp(Variable i,Variable n,Variable &red,Variable &green,Variable &blue)
    Make/FREE/D/N=5 a={4626,0,0,54998,55255},b={14649,35466,35466,38550,6425},c={46517,41120,24158,0,7196}
    Variable at=n>1 ? 4*i/(n-1) : 0
    red=a[min(4,floor(at))]+(at-floor(at))*(a[min(4,floor(at)+1)]-a[min(4,floor(at))])
    green=b[min(4,floor(at))]+(at-floor(at))*(b[min(4,floor(at)+1)]-b[min(4,floor(at))])
    blue=c[min(4,floor(at))]+(at-floor(at))*(c[min(4,floor(at)+1)]-c[min(4,floor(at))])
    return 0
End

// Frame, ticks and letters of every plot, with its title and second line.
Function BL2Frame(String g,Variable big,String title,String subtitle)
    Variable size=big ? 14 : 12
    ModifyGraph/W=$g mirror=2,tick=2,standoff=0,minor=1,axThick=1.2,fSize=size,font="Arial",btLen=6,stLen=3
    ModifyGraph/W=$g wbRGB=(65535,65535,65535)
    TextBox/W=$g/C/N=title/F=0/B=1/E/A=MT "\\JC\\F'Arial'\\Z"+StringFromList(big,"15;18;")+"\\f01"+title+"\\f00\r\\JC\\Z"+StringFromList(big,"11;13;")+"\\K(26000,28000,32000)"+subtitle
    return 0
End

// Closed frames around the parts of a plot with several axes. Each one is given as its left,
// top, right and bottom edge, in fractions of the plot area.
Function BL2Boxes(String g,String list)
    Variable i
    String one
    ModifyGraph/W=$g mirror=0
    SetDrawLayer/W=$g UserFront
    for(i=0;i<ItemsInList(list);i+=1)
        one=StringFromList(i,list)
        SetDrawEnv/W=$g xcoord=prel,ycoord=prel,fillpat=0,linefgc=(0,0,0),linethick=1.2
        DrawRect/W=$g str2num(StringFromList(0,one,",")),str2num(StringFromList(1,one,",")),str2num(StringFromList(2,one,",")),str2num(StringFromList(3,one,","))
    endfor
    return 0
End

Function BL2AxisText(String g,String axis,String text)
    Label/W=$g/Z $axis,"\\F'Arial'"+text
    return 0
End

// A histogram as one stepped line with a light fill.
Function BL2Steps(String g,Wave w,String name,String color,Variable fill,Variable thick,Variable dash)
    Variable a,b,c
    BL2Rgb(color,a,b,c)
    if(fill>0)
        String under=name+"_fill"
        AppendToGraph/W=$g w/TN=$under
        ModifyGraph/W=$g mode($under)=5,hbFill($under)=2,lsize($under)=0,rgb($under)=(a,b,c,65535*fill)
    endif
    AppendToGraph/W=$g w/TN=$name
    ModifyGraph/W=$g mode($name)=6,lsize($name)=thick,lstyle($name)=dash,rgb($name)=(a,b,c)
    return 0
End

// Points with error bars.
Function BL2Points(String g,Wave w,Wave at,Wave/Z error,String name,String color,Variable marker,Variable size)
    Variable a,b,c
    BL2Rgb(color,a,b,c)
    AppendToGraph/W=$g w/TN=$name vs at
    ModifyGraph/W=$g mode($name)=3,marker($name)=marker,msize($name)=size,rgb($name)=(a,b,c)
    if(WaveExists(error))
        ErrorBars/W=$g/T=1/L=1.2 $name Y,wave=(error,error)
    endif
    return 0
End

Function BL2Curve(String g,Wave w,Wave at,String name,String color,Variable thick,Variable dash)
    Variable a,b,c
    BL2Rgb(color,a,b,c)
    AppendToGraph/W=$g w/TN=$name vs at
    ModifyGraph/W=$g mode($name)=0,lsize($name)=thick,lstyle($name)=dash,rgb($name)=(a,b,c)
    return 0
End

// Range of an axis from the data, with room above it for the key and the numbers.
Function BL2Room(String g,String axis,Wave w,Wave/Z error,Variable above)
    Variable i,low=Inf,high=-Inf,bar
    for(i=0;i<numpnts(w);i+=1)
        bar=0
        if(WaveExists(error))
            bar=numtype(error[i])==0 ? error[i] : 0
        endif
        if(numtype(w[i])==0)
            low=min(low,w[i]-bar)
            high=max(high,w[i]+bar)
        endif
    endfor
    if(numtype(low+high)!=0)
        return -1
    endif
    Variable span=high-low
    if(span<=0)
        span=max(abs(high),1)*0.1
    endif
    SetAxis/W=$g $axis,low-0.07*span,high+(0.07+above)*span
    return 0
End

// A colored area behind the data over the full height, with a name at the top.
Function BL2Shade(String g,Variable low,Variable high,Variable red,Variable green,Variable blue,Variable alpha,String text)
    SetDrawLayer/W=$g UserBack
    SetDrawEnv/W=$g xcoord=bottom,ycoord=prel,fillfgc=(red,green,blue,alpha),linethick=0
    DrawRect/W=$g low,0,high,1
    if(strlen(text))
        SetDrawEnv/W=$g xcoord=bottom,ycoord=prel,textxjust=1,textyjust=2,fname="Arial",fsize=12,textrgb=(9000,10500,14000)
        Variable middle=(low+high)/2
        DrawText/W=$g middle,0.015,text
    endif
    SetDrawLayer/W=$g UserFront
    return 0
End

Function BL2Mark(String g,Variable at,String color,Variable dash)
    Variable a,b,c
    BL2Rgb(color,a,b,c)
    SetDrawLayer/W=$g UserFront
    SetDrawEnv/W=$g xcoord=bottom,ycoord=prel,linefgc=(a,b,c),dash=dash,linethick=1
    DrawLine/W=$g at,0,at,1
    return 0
End

Function BL2Level(String g,Variable at,String color,Variable dash,Variable thick)
    Variable a,b,c
    BL2Rgb(color,a,b,c)
    SetDrawLayer/W=$g UserBack
    SetDrawEnv/W=$g xcoord=prel,ycoord=left,linefgc=(a,b,c),dash=dash,linethick=thick
    DrawLine/W=$g 0,at,1,at
    SetDrawLayer/W=$g UserFront
    return 0
End

// A white box with numbers.
Function BL2Note(String g,String anchor,Variable x0,Variable y0,Variable big,String text)
    TextBox/W=$g/C/N=numbers/F=2/D={0.5,2,0}/B=(65535,65535,65535,58000)/G=(4400,6200,10000)/A=$anchor/X=(x0)/Y=(y0) "\\F'Arial'\\Z"+StringFromList(big,"11;13;")+text
    return 0
End

Function BL2Key(String g,String anchor,Variable x0,Variable y0,Variable big,String text)
    Legend/W=$g/C/N=legend0/F=0/B=1/A=$anchor/X=(x0)/Y=(y0) "\\F'Arial'\\Z"+StringFromList(big,"11;13;")+text
    return 0
End

// The windows of the present method behind a time spectrum.
Function BL2ShadeWindows(String g,Variable m)
    Wave Set=root:BL2:Set
    Variable stop=Set[%IncludeStop]
    BL2Shade(g,BL2TimeValue(BL2Of("BkgA",m)),BL2TimeValue(BL2Of("BkgB",m)+stop),23130,53970,30840,15000,"R-III\rbackground")
    BL2Shade(g,BL2TimeValue(BL2Of("SigA",m)),BL2TimeValue(BL2Of("SigB",m)+stop),65535,30840,43690,17000,"R-II\rsignal")
    Variable early=BL2Of("PreA",m),late=min(BL2Of("PreB",m),BL2Of("SigA",m))
    if(late>early)
        BL2Shade(g,BL2TimeValue(early),BL2TimeValue(late),30000,34000,42000,9000,"R-I\rbefore")
    endif
    return 0
End

// Histogram of a wave with the values below the first bin left out. log=1 lifts empty bins
// to 0.1, so the line of a logarithmic plot does not break.
Function BL2Hist(DFREF v,String name,Wave w,Variable start,Variable width,Variable bins,Variable logarithmic)
    Make/O/D/N=(bins) v:$name/WAVE=h=0
    if(numpnts(w)>0)
        Histogram/B={start,width,bins}/DP w,h
    endif
    Variable top=WaveMax(h)
    if(logarithmic)
        h=max(h[p],0.1)
    endif
    SetScale/P x,start,width,"",h
    return top
End

// Decades from below one count to well above the highest bin.
Function BL2CountAxis(String g,Variable top,Variable room)
    Wave Set=root:BL2:Set
    if(Set[%LogCounts])
        ModifyGraph/W=$g log(left)=1
        SetAxis/W=$g left 0.7,max(top,10)*10^room
    else
        SetAxis/W=$g left 0,max(top,1)*(1+0.35*room)
    endif
    return 0
End

// Proton plots

Function/S BL2PlotTiming(String g,DFREF v,Variable series,Variable m,Variable big)
    DFREF sd=BL2Folder(series)
    Wave Set=root:BL2:Set
    String mt=BL2Tag(m),text,more
    Wave when=sd:$(mt+"_time"),tw=sd:$(mt+"_timing"),ei=sd:event_index,rc=sd:run_counted,e=sd:$(mt+"_energy"),total=sd:$("total_"+mt)
    Variable width=limit(round(Set[%TimeBin]),1,200),bins=ceil(BL2Samples/width),step=BL2TimeStep()
    Variable cut=BL2Of("Cut",m)==1,low=BL2CutFrom(m),high=BL2CutTo(m)
    Extract/FREE when,mine,rc[ei[p]] && numtype(when[p])==0 && (!cut || (e[p]>=low && e[p]<high))
    Variable top=BL2Hist(v,"TimeCounts",mine,0,width,bins,Set[%LogCounts])
    Wave h=v:TimeCounts
    SetScale/P x,BL2TimeValue(0),width*step,"",h
    BL2Steps(g,h,"arrival",mt,0.35,1.3,0)
    BL2CountAxis(g,top,1.35)
    SetAxis/W=$g bottom BL2TimeValue(0),BL2TimeValue(BL2Samples)
    BL2AxisText(g,"bottom",BL2TimeLabel())
    sprintf text,"Counts per %g %s",width*step,BL2TimeShort()
    BL2AxisText(g,"left",text)
    BL2ShadeWindows(g,m)
    BL2Frame(g,big,"Proton arrival time spectrum",BL2Subtitle(series,m)+SelectString(cut,"",BL2CutText(m)))
    text="Signal window     "+BL2Big(total[%signal])
    sprintf more,"\rBackground     %s × %.4g",BL2Big(total[%background]),BL2WindowScale(m)
    text+=more
    text+="\rNet     "+BL2PM(total[%net],total[%net_sd])
    text+="\rOpenings     "+BL2Big(total[%openings])
    text+="\r\\f01Protons     "+BL2PM(total[%poisson],total[%poisson_sd])
    BL2Note(g,"RT",2,20,big,text)
    BL2Key(g,"RT",2,2,big,"\\s(arrival) "+BL2MethodName(m))
    return ""
End

Function/S BL2PlotEnergy(String g,DFREF v,Variable series,Variable m,Variable big)
    DFREF sd=BL2Folder(series)
    DFREF res=BL2Results()
    BL2NeedPeaks(m)
    Wave Set=root:BL2:Set,peaks=res:$("peak_"+BL2Tag(m))
    String mt=BL2Tag(m),text
    Wave e=sd:$(mt+"_energy"),ei=sd:event_index,rc=sd:run_counted
    Variable scale=BL2EnergyScale(m),width=BL2FromKeV(Set[%EnergyBin],m),limitX=BL2FromKeV(Set[%EnergyWide],m)
    Extract/FREE e,mine,rc[ei[p]] && numtype(e[p])==0
    mine*=scale
    Variable top=BL2Hist(v,"EnergyCounts",mine,0,width,max(2,ceil(limitX/width)),Set[%LogCounts]),k,row=BL2SeriesRow(series),center=peaks[row][0]*scale
    Wave h=v:EnergyCounts
    BL2Steps(g,h,"energy",mt,0.35,1.3,0)
    BL2CountAxis(g,top,1)
    SetAxis/W=$g bottom 0,limitX
    BL2AxisText(g,"bottom",BL2EnergyLabel())
    sprintf text,"Counts per %.4g %s",width,BL2EnergyShort()
    BL2AxisText(g,"left",text)
    if(BL2Of("Cut",m))
        // The energies outside of the cut are gray.
        BL2Shade(g,0,limit(BL2CutFrom(m)*scale,0,limitX),30000,34000,42000,12000,"")
        BL2Shade(g,limit(BL2CutTo(m)*scale,0,limitX),limitX,30000,34000,42000,12000,"")
    endif
    if(numtype(center)==0 && Set[%Labels])
        for(k=1;k<=4;k+=1)
            if(k*center<limitX)
                BL2ArrowText(g,k*center,WaveMax(h,(k-0.3)*center,(k+0.3)*center),num2istr(k)+SelectString(k>1," proton"," protons"))
            endif
        endfor
    endif
    BL2Frame(g,big,"Proton energy spectrum",BL2Subtitle(series,m)+",  all recorded events"+BL2CutText(m))
    text="Single-proton peak\r"+BL2EnergyWritten(peaks[row][0],m)+",  FWHM "+BL2EnergyWritten(2*sqrt(2*ln(2))*peaks[row][2],m)
    BL2Note(g,"RT",3,4,big,text)
    return ""
End

// A name with a short arrow above a peak.
Function BL2ArrowText(String g,Variable at,Variable height,String text)
    Wave Set=root:BL2:Set
    Variable low=height*(Set[%LogCounts] ? 1.6 : 1.03),high=height*(Set[%LogCounts] ? 4 : 1.12)
    SetDrawLayer/W=$g UserFront
    SetDrawEnv/W=$g xcoord=bottom,ycoord=left,arrow=1,arrowlen=7,linefgc=(4400,6200,10000),linethick=1
    DrawLine/W=$g at,high,at,low
    SetDrawEnv/W=$g xcoord=bottom,ycoord=left,textxjust=1,textyjust=0,fname="Arial",fsize=12,textrgb=(4400,6200,10000)
    high*=Set[%LogCounts] ? 1.1 : 1.01
    DrawText/W=$g at,high,text
    return 0
End

Function/S BL2PlotNet(String g,DFREF v,Variable series,Variable m,Variable big)
    DFREF sd=BL2Folder(series)
    Wave Set=root:BL2:Set
    String mt=BL2Tag(m),text,more
    Wave e=sd:$(mt+"_energy"),ei=sd:event_index,rc=sd:run_counted,win=sd:$(mt+"_window"),bands=sd:$("bands_"+mt),total=sd:$("total_"+mt),edges=sd:$("edges_"+mt)
    Variable scale=BL2EnergyScale(m),width=BL2FromKeV(Set[%EnergyBin],m),limitX=BL2FromKeV(Set[%EnergyNear],m),ratio=BL2WindowScale(m)
    Variable bins=max(2,ceil(limitX/width)),i,cut=BL2Of("Cut",m),low=BL2CutFrom(m),high=BL2CutTo(m),a,b,c
    Extract/FREE e,inside,rc[ei[p]] && (win[p]==1 || win[p]==3) && (cut==0 || (e[p]>=low && e[p]<high))
    Extract/FREE e,outside,rc[ei[p]] && (win[p]==-1 || win[p]==3) && (cut==0 || (e[p]>=low && e[p]<high))
    inside*=scale
    outside*=scale
    Variable top=BL2Hist(v,"SignalCounts",inside,0,width,bins,0)
    BL2Hist(v,"BackgroundCounts",outside,0,width,bins,0)
    Wave h1=v:SignalCounts,h2=v:BackgroundCounts
    Duplicate/O h1,v:NetCounts/WAVE=h3,v:NetError/WAVE=h4
    h4=sqrt(h1[p]+ratio^2*h2[p])
    h2*=ratio
    h3=h1[p]-h2[p]
    if(Set[%LogCounts])
        h1=max(h1[p],0.1)
        h2=max(h2[p],0.1)
        h3=max(h3[p],0.1)
    endif
    BL2Steps(g,h1,"signal","green",0.12,1.4,0)
    BL2Steps(g,h2,"background","black",0,1.2,0)
    BL2Steps(g,h3,"net","red",0,1.8,1)
    BL2CountAxis(g,top,1.25)
    SetAxis/W=$g bottom 0,limitX
    BL2AxisText(g,"bottom",BL2EnergyLabel())
    sprintf text,"Counts per %.4g %s",width,BL2EnergyShort()
    BL2AxisText(g,"left",text)
    Wave ranges=BL2RangesOf(sd,m)
    Variable lowest=cut ? low*scale : 0,highest=cut ? min(high*scale,limitX) : limitX,one,two
    for(i=0;i<DimSize(ranges,0);i+=1)
        // The part of the band that is inside the cut and on the axis
        one=max(ranges[i][0]*scale,lowest)
        two=min(ranges[i][1]*scale,highest)
        if(numtype(one+two)!=0 || two<=one)
            continue
        endif
        BL2Rgb(StringFromList(mod(i,6),"blue;orange;green;purple;brown;gray;"),a,b,c)
        text=SelectString(two-one>0.07*limitX,SelectString(two-one>0.02*limitX,"",num2istr(i+1)),num2istr(i+1)+SelectString(i>0,"\rproton","\rprotons"))
        BL2Shade(g,one,two,a,b,c,5500,text)
        BL2Mark(g,one,"gray",2)
        BL2Mark(g,two,"gray",2)
    endfor
    BL2Frame(g,big,"Counting protons in the energy spectrum",BL2Subtitle(series,m)+BL2CutText(m))
    text=""
    for(i=0;i<DimSize(bands,0);i+=1)
        if(numtype(bands[i][%low]+bands[i][%net])==0)
            sprintf more,"%d ×  %s\r",i+1,BL2PM(bands[i][%net],bands[i][%net_sd])
            text+=more
        endif
    endfor
    text+="\\f01Protons  "+BL2PM(total[%direct],total[%direct_sd])
    BL2Note(g,"RT",2,34,big,text)
    // The white background keeps the edge of the last band out of the text.
    Legend/W=$g/C/N=legend0/F=0/B=(65535,65535,65535,58000)/A=RT/X=2/Y=16 "\\F'Arial'\\Z"+StringFromList(big,"11;13;")+"\\s(signal) Signal window\r\\s(background) Background, scaled\r\\s(net) Background subtracted"
    return ""
End

// Two-dimensional histogram of two waves with the same number of points.
Function BL2Hist2D(DFREF v,String name,Wave a,Wave b,Variable a0,Variable da,Variable na,Variable b0,Variable db,Variable nb)
    Variable n=numpnts(a)
    Make/O/D/N=(na*nb) v:$name/WAVE=h=0
    if(n>0)
        Make/FREE/D/N=(n) at=floor((a[p]-a0)/da),up=floor((b[p]-b0)/db)
        Make/FREE/D/N=(n) place=(at[p]>=0 && at[p]<na && up[p]>=0 && up[p]<nb) ? at[p]+na*up[p] : -10
        Histogram/B={-0.5,1,na*nb}/DP place,h
    endif
    Redimension/N=(na,nb) h
    SetScale/P x,a0+da/2,da,"",h
    SetScale/P y,b0+db/2,db,"",h
    Variable top=WaveMax(h)
    // Empty cells stay white.
    h=h[p][q]>0 ? h[p][q] : NaN
    return max(top,1)
End

Function BL2Image(String g,Wave image,Variable top,Variable big,String text)
    Wave Set=root:BL2:Set
    String name=NameOfWave(image),table=StringFromList(Set[%Colors],"Red;Turbo;Rainbow256;YellowHot;Grays;")
    Variable turn=str2num(StringFromList(Set[%Colors],"1;0;1;1;1;"))
    AppendImage/W=$g image
    ModifyImage/W=$g $name ctab={0.5,max(top,2),$table,turn},log=1
    ColorScale/W=$g/C/N=scale0/F=0/B=1/A=RC/E image=$name,heightPct=88,width=12,log=1,fsize=(big ? 12 : 10),"\\F'Arial'"+text
    return 0
End

// The map of every event. With sides=1 it has the energy spectrum above and the arrival time
// spectrum on the right, made from the same cells.
Function/S BL2PlotMap(String g,DFREF v,Variable series,Variable m,Variable big,Variable sides)
    DFREF sd=BL2Folder(series)
    Wave Set=root:BL2:Set
    String mt=BL2Tag(m),text,more
    Wave e=sd:$(mt+"_energy"),when=sd:$(mt+"_time"),ei=sd:event_index,rc=sd:run_counted,total=sd:$("total_"+mt)
    Variable scale=BL2EnergyScale(m),limitX=BL2MapEnd(m),width=limitX/200,step=BL2TimeStep(),tall=limit(round(Set[%MapBin]),1,100),stop=Set[%IncludeStop]
    Extract/FREE e,x1,rc[ei[p]] && numtype(e[p]+when[p])==0
    Extract/FREE when,y1,rc[ei[p]] && numtype(e[p]+when[p])==0
    // The times that the timing spectrum counts. An energy cut that also works on Poisson counting takes events out here.
    Extract/FREE y1,y2,BL2Of("Cut",m)!=1 || (x1[p]>=BL2CutFrom(m) && x1[p]<BL2CutTo(m))
    Wave ranges=BL2RangesOf(sd,m)
    x1*=scale
    y1=BL2TimeValue(0)+y1[p]*step
    y2=BL2TimeValue(0)+y2[p]*step
    Variable top=BL2Hist2D(v,"EnergyTime",x1,y1,0,width,200,BL2TimeValue(0),tall*step,ceil(BL2Samples/tall)),i
    Wave image=v:EnergyTime
    BL2Image(g,image,top,big,"Counts")
    SetAxis/W=$g bottom 0,limitX
    SetAxis/W=$g left BL2TimeValue(0),BL2TimeValue(BL2Samples)
    BL2AxisText(g,"bottom",BL2EnergyLabel())
    BL2AxisText(g,"left",BL2TimeLabel())
    // The boxes show the energies that count: all of them, or those of the cut. The broken lines
    // in the proton window are the ends of the bands.
    Variable cut=BL2Of("Cut",m),cutLow=cut ? limit(BL2CutFrom(m)*scale,0,limitX) : 0,cutHigh=cut ? limit(BL2CutTo(m)*scale,0,limitX) : limitX,n=DimSize(ranges,0)
    Variable first=cutLow,last=cutHigh
    Variable sigA=BL2TimeValue(BL2Of("SigA",m)),sigB=BL2TimeValue(BL2Of("SigB",m)+stop),bkgA=BL2TimeValue(BL2Of("BkgA",m)),bkgB=BL2TimeValue(BL2Of("BkgB",m)+stop),low,high,next
    SetDrawLayer/W=$g UserFront
    if(cut)
        // Everything outside of the cut is pale.
        BL2MapPale(g,0,cutLow,sides)
        BL2MapPale(g,cutHigh,limitX,sides)
    endif
    // The two counting windows
    SetDrawEnv/W=$g xcoord=bottom,ycoord=left,fillfgc=(65535,30840,43690,9000),linefgc=(58339,4626,28270),linethick=1.6
    DrawRect/W=$g first,sigB,last,sigA
    SetDrawEnv/W=$g xcoord=bottom,ycoord=left,fillfgc=(23130,53970,30840,9000),linefgc=(0,35466,24158),linethick=1.6
    DrawRect/W=$g first,bkgB,last,bkgA
    if(cut==2)
        // Poisson counting still uses all energies, up to the broken outline.
        SetDrawEnv/W=$g xcoord=bottom,ycoord=left,fillpat=0,linefgc=(58339,4626,28270),linethick=1,dash=2
        DrawRect/W=$g 0,sigB,limitX,sigA
        SetDrawEnv/W=$g xcoord=bottom,ycoord=left,fillpat=0,linefgc=(0,35466,24158),linethick=1,dash=2
        DrawRect/W=$g 0,bkgB,limitX,bkgA
    endif
    for(i=0;i<n;i+=1)
        // The part of the band that is inside the cut
        low=max(ranges[i][0]*scale,cutLow)
        high=min(ranges[i][1]*scale,cutHigh)
        if(numtype(low+high)!=0 || high<=low)
            continue
        endif
        next=i<n-1 ? ranges[i+1][0]*scale : NaN
        if(low>first)
            BL2MapStep(g,low,sigA,sigB,sides)
        endif
        if(high<last && high!=next)
            BL2MapStep(g,high,sigA,sigB,sides)
        endif
        if(Set[%Labels] && high-low>0.03*limitX)
            SetDrawEnv/W=$g xcoord=bottom,ycoord=left,textxjust=1,textyjust=2,fname="Arial",fsize=11,textrgb=(4400,6200,10000)
            next=(low+high)/2
            DrawText/W=$g next,sigA-10*step,SelectString(high-low>0.1*limitX,num2istr(i+1),BL2Protons(i+1))
        endif
    endfor
    if(Set[%Labels])
        // In a narrow box the names stand on its right side.
        Variable narrow=last-first<0.35*limitX && last<0.7*limitX,at=narrow ? last+0.012*limitX : last-0.01*limitX
        SetDrawEnv/W=$g xcoord=bottom,ycoord=left,textxjust=(narrow ? 0 : 2),textyjust=1,fname="Arial",fsize=11,textrgb=(45000,3000,21000)
        DrawText/W=$g at,(sigA+sigB)/2,SelectString(sides,"Proton counting window","Proton window")
        SetDrawEnv/W=$g xcoord=bottom,ycoord=left,textxjust=(narrow ? 0 : 2),textyjust=1,fname="Arial",fsize=11,textrgb=(0,24000,16000)
        DrawText/W=$g at,(bkgA+bkgB)/2,"Background window"
    endif
    String inside=BL2InsideCut(sd,m)
    if(sides)
        BL2MapSides(g,v,image,y2,m,big)
        BL2Frame(g,big,"Arrival time against energy",BL2Subtitle(series,m)+",  "+BL2Big(total[%events])+" events"+BL2CutText(m))
        BL2MapFrames(g)
        text="\\f01Events in windows\\f00\rproton  "+BL2Big(total[%signal])+"\rbackground  "+BL2Big(total[%background])
        // With a cut the box needs a line more, so the heading of the last two lines goes.
        text+=SelectString(strlen(inside)>0,"\r\\f01Protons\\f00","\rin cut  "+inside)
        text+="\r"+SelectString(strlen(inside)>0,"Poisson","\\f01Poisson\\f00")+"  "+BL2PM(total[%poisson],total[%poisson_sd])
        text+="\r"+SelectString(strlen(inside)>0,"direct","\\f01Direct\\f00")+"  "+BL2PM(total[%direct],total[%direct_sd])
        BL2Note(g,"RT",0,0,big,text)
        return ""
    endif
    BL2Frame(g,big,"Arrival time against energy",BL2Subtitle(series,m)+BL2CutText(m))
    text=BL2Big(total[%events])+" events in "+BL2Big(total[%openings])+" openings"
    text+="\rProton window   "+BL2Big(total[%signal])+" events\rBackground window   "+BL2Big(total[%background])+" events"
    if(strlen(inside))
        text+="\rInside the energy cut   "+inside+" events"
    endif
    text+="\rPoisson counting   "+BL2PM(total[%poisson],total[%poisson_sd])+" protons"
    text+="\rDirect counting   "+BL2PM(total[%direct],total[%direct_sd])+" protons"
    BL2Note(g,"RT",2,2,big,text)
    return ""
End

// End of the energy axis of the map. A cut that starts beyond the short axis needs the long one.
Function BL2MapEnd(Variable m)
    Wave Set=root:BL2:Set
    Variable near=BL2FromKeV(Set[%EnergyNear],m),wide=BL2FromKeV(Set[%EnergyWide],m)
    return (Set[%MapWide] || BL2CutFrom(m)*BL2EnergyScale(m)>=near) ? wide : near
End

// Make a part of the map pale, and with sides=1 also the energy spectrum above it.
Function BL2MapPale(String g,Variable low,Variable high,Variable sides)
    if(high<=low)
        return 0
    endif
    SetDrawEnv/W=$g xcoord=bottom,ycoord=left,fillfgc=(65535,65535,65535,47000),linethick=0
    DrawRect/W=$g low,BL2TimeValue(BL2Samples),high,BL2TimeValue(0)
    if(sides)
        SetDrawEnv/W=$g xcoord=bottom,ycoord=prel,fillfgc=(65535,65535,65535,47000),linethick=0
        DrawRect/W=$g low,0,high,0.22
    endif
    return 0
End

// The step between two bands, in the signal window and in the energy spectrum above the map
Function BL2MapStep(String g,Variable at,Variable sigA,Variable sigB,Variable sides)
    SetDrawEnv/W=$g xcoord=bottom,ycoord=left,linefgc=(58339,4626,28270),dash=3,linethick=1
    DrawLine/W=$g at,sigA,at,sigB
    if(sides)
        SetDrawEnv/W=$g xcoord=bottom,ycoord=prel,linefgc=(30000,34000,42000),dash=3,linethick=1
        DrawLine/W=$g at,0,at,0.22
    endif
    return 0
End

// The two spectra at the sides of the map. The energies add up the columns of the map, and the
// times are those that the timing spectrum counts.
Function BL2MapSides(String g,DFREF v,Wave image,Wave times,Variable m,Variable big)
    Wave Set=root:BL2:Set
    Variable nx=DimSize(image,0),ny=DimSize(image,1),x0=DimOffset(image,0),dx=DimDelta(image,0),y0=DimOffset(image,1),dy=DimDelta(image,1),i
    Make/O/D/N=(nx+1) v:EnergySide/WAVE=h1=0
    BL2Hist(v,"TimeSideCounts",times,y0-dy/2,dy,ny,0)
    Wave h2=v:TimeSideCounts
    Make/FREE/D/N=(ny) along
    for(i=0;i<nx;i+=1)
        along=numtype(image[i][p])==0 ? image[i][p] : 0
        h1[i]=sum(along)
    endfor
    Variable top1=WaveMax(h1),top2=WaveMax(h2)
    h1=max(h1[p],0.1)
    h1[nx]=h1[nx-1]
    // The cells of an image have their middle on the scale, a step has its left edge there.
    SetScale/P x,x0-dx/2,dx,"",h1
    // Igor fills curves only up and down, so lines from the axis to the curve fill this one.
    Make/O/D/N=(3*ny) v:TimeSideFillX/WAVE=fx=mod(p,3)==2 ? NaN : (mod(p,3)==0 ? 0.1 : max(h2[floor(p/3)],0.1)),v:TimeSideFill/WAVE=fy=mod(p,3)==2 ? NaN : y0+floor(p/3)*dy
    Make/O/D/N=(2*ny) v:TimeSideX/WAVE=sx=max(h2[floor(p/2)],0.1),v:TimeSide/WAVE=sy=y0+floor((p+1)/2)*dy-dy/2
    AppendToGraph/W=$g/L=upper h1/TN=energies_fill
    AppendToGraph/W=$g/L=upper h1/TN=energies
    AppendToGraph/W=$g/B=beside fy/TN=times_fill vs fx
    AppendToGraph/W=$g/B=beside sy/TN=times vs sx
    ModifyGraph/W=$g mode(energies_fill)=5,hbFill(energies_fill)=2,lsize(energies_fill)=0,rgb(energies_fill)=(58339,4626,28270,16000)
    ModifyGraph/W=$g mode(energies)=6,lsize(energies)=1.2,rgb(energies)=(58339,4626,28270)
    ModifyGraph/W=$g mode(times_fill)=0,lsize(times_fill)=3,rgb(times_fill)=(50400,54200,62600)
    ModifyGraph/W=$g mode(times)=0,lsize(times)=1.2,rgb(times)=(4626,14135,46517)
    ModifyGraph/W=$g axisEnab(left)={0,0.74},axisEnab(bottom)={0,0.78},axisEnab(upper)={0.78,1},axisEnab(beside)={0.82,1}
    ModifyGraph/W=$g freePos(upper)={0,kwFraction},freePos(beside)={0,kwFraction},log(upper)=1,log(beside)=1
    ModifyGraph/W=$g lblPosMode(left)=1,lblPosMode(upper)=1,lblPosMode(beside)=1
    SetAxis/W=$g upper 0.7,max(top1,10)*3
    SetAxis/W=$g beside 0.7,max(top2,10)*3
    BL2AxisText(g,"upper","Counts")
    BL2AxisText(g,"beside","Counts")
    // The two windows go through to the spectrum of the arrival times.
    Variable stop=Set[%IncludeStop]
    SetDrawLayer/W=$g UserBack
    SetDrawEnv/W=$g xcoord=prel,ycoord=left,fillfgc=(65535,30840,43690,17000),linethick=0
    DrawRect/W=$g 0.82,BL2TimeValue(BL2Of("SigB",m)+stop),1,BL2TimeValue(BL2Of("SigA",m))
    SetDrawEnv/W=$g xcoord=prel,ycoord=left,fillfgc=(23130,53970,30840,15000),linethick=0
    DrawRect/W=$g 0.82,BL2TimeValue(BL2Of("BkgB",m)+stop),1,BL2TimeValue(BL2Of("BkgA",m))
    SetDrawLayer/W=$g UserFront
    return 0
End

// A frame around each of the three parts. The mirror axes of Igor would go around all of them.
Function BL2MapFrames(String g)
    ModifyGraph/W=$g mirror=0
    SetDrawLayer/W=$g UserFront
    SetDrawEnv/W=$g xcoord=prel,ycoord=prel,fillpat=0,linefgc=(0,0,0),linethick=1.2
    DrawRect/W=$g 0,0.26,0.78,1
    SetDrawEnv/W=$g xcoord=prel,ycoord=prel,fillpat=0,linefgc=(0,0,0),linethick=1.2
    DrawRect/W=$g 0,0,0.78,0.22
    SetDrawEnv/W=$g xcoord=prel,ycoord=prel,fillpat=0,linefgc=(0,0,0),linethick=1.2
    DrawRect/W=$g 0.82,0.26,1,1
    return 0
End

Function/S BL2PlotRecords(String g,DFREF v,Variable series,Variable big)
    DFREF sd=BL2Folder(series)
    Wave rn=sd:run_number,rr=sd:run_records,ru=sd:run_use
    Variable n=numpnts(rn),average,averageSD,chi2
    Make/O/D/N=(n) v:RunNumber/WAVE=at=rn[p],v:RunEvents/WAVE=y1=ru[p] ? rr[p] : NaN,v:RunEventsSD/WAVE=e1=ru[p] ? sqrt(max(rr[p],1)) : NaN,v:RunOff/WAVE=y2=ru[p] ? NaN : rr[p]
    average=BL2WeightedMean(y1,e1,averageSD,chi2)
    BL2Points(g,y1,at,e1,"used","blue",19,3)
    BL2Points(g,y2,at,$"","off","gray",8,3)
    BL2Level(g,average,"red",0,1.5)
    BL2AxisText(g,"bottom","Run number")
    BL2AxisText(g,"left","Recorded events")
    SetAxis/W=$g/A/N=2 bottom
    BL2Room(g,"left",y1,e1,0.22)
    BL2Frame(g,big,"Recorded events in each run",BL2SeriesName(series))
    BL2Note(g,"RT",2,3,big,"Average "+BL2PM(average,averageSD)+"\r"+BL2ChiText(chi2,sum(ru)-1))
    BL2Key(g,"LT",2,3,big,"\\s(used) Runs in use\r\\s(off) Runs switched off")
    return ""
End

Function/S BL2ChiText(Variable chi2,Variable dof)
    String text
    if(numtype(chi2)!=0 || dof<1)
        return "No degrees of freedom"
    endif
    sprintf text,"χ² / degrees of freedom = %.1f / %d,  P = %.2g",chi2,dof,BL2PValue(chi2,dof)
    return text
End

Function/S BL2PlotMultiplicity(String g,DFREF v,Variable series,Variable m,Variable big)
    DFREF sd=BL2Folder(series)
    Wave bands=sd:$("bands_"+BL2Tag(m)),total=sd:$("total_"+BL2Tag(m))
    Variable n=DimSize(bands,0),i,chi2=0,used=0
    if(!(total[%direct]>0))
        return "There are no protons in the bands."
    endif
    Variable average=total[%direct]/total[%openings]
    Make/O/D/N=(n) v:Protons/WAVE=at=p+1,v:Observed/WAVE=y1=(bands[p][%net]>0 && numtype(bands[p][%low])==0) ? bands[p][%net] : NaN,v:ObservedSD/WAVE=e1=bands[p][%net_sd]
    Make/O/D/N=(n) v:Expected/WAVE=y2=bands[p][%expected]
    Make/O/D/N=(n) v:Expected0/WAVE=x2=p+0.6
    for(i=0;i<n;i+=1)
        // The average comes from the same data, which costs one degree of freedom.
        if(y2[i]>5 && numtype(bands[i][%low])==0)
            chi2+=(bands[i][%net]-y2[i])^2/max(bands[i][%net_sd]^2,y2[i])
            used+=1
        endif
    endfor
    SetScale/P x,0.5,1,"",y2
    BL2Steps(g,y2,"poisson","gray",0.4,1.5,0)
    BL2Points(g,y1,at,e1,"counted",BL2Tag(m),19,5)
    ModifyGraph/W=$g log(left)=1,manTick(bottom)={0,1,0,0},manMinor(bottom)={0,50}
    SetAxis/W=$g bottom 0.5,n+0.5
    SetAxis/W=$g left 0.3,max(WaveMax(y1),10)*20
    BL2AxisText(g,"bottom","Protons in one trap opening")
    BL2AxisText(g,"left","Trap openings")
    BL2Frame(g,big,"How many protons are in one opening",BL2Subtitle(series,m)+",  background subtracted"+BL2CutText(m))
    String text
    sprintf text,"Average %.5f protons in one opening\r",average
    text+=BL2ChiText(chi2,used-1)
    BL2Note(g,"RT",2,3,big,text)
    BL2Key(g,"RT",2,18,big,"\\s(counted) Counted in the bands\r\\s(poisson) Poisson statistics")
    return ""
End

Function/S BL2PlotPeaks(String g,DFREF v,Variable series,Variable m,Variable big)
    DFREF sd=BL2Folder(series)
    DFREF res=BL2Results()
    String mt=BL2Tag(m),text="",more,name
    Variable rows=BL2PeakFits(series,m),scale=BL2EnergyScale(m),i,ratio=BL2WindowScale(m),bins
    if(rows<1)
        return "No proton peak could be fitted."
    endif
    Wave fits=res:peak_fits,e=sd:$(mt+"_energy"),win=sd:$(mt+"_window"),ei=sd:event_index,rc=sd:run_counted
    Extract/FREE e,inside,(win[p]==1 || win[p]==3) && rc[ei[p]]
    Extract/FREE e,outside,(win[p]==-1 || win[p]==3) && rc[ei[p]]
    Variable limitX=(fits[rows-1][%high]+fits[0][%sigma])*scale,width=fits[0][%bin]
    Make/FREE/D/N=0 net,spreadSq
    bins=ceil(limitX/scale/width)
    BL2NetHistogram(inside,outside,0,width,bins,ratio,net,spreadSq)
    Make/O/D/N=(bins) v:NetX/WAVE=x1=(p+0.5)*width*scale,v:NetY/WAVE=y1=net[p]>0 ? net[p] : NaN,v:NetSD/WAVE=e1=sqrt(max(spreadSq[p],1))
    BL2Points(g,y1,x1,e1,"net","black",19,2)
    for(i=0;i<rows;i+=1)
        name="Fit"+num2istr(i+1)
        Make/O/D/N=200 v:$(name+"X")/WAVE=fx=(fits[i][%low]+p*(fits[i][%high]-fits[i][%low])/199)*scale
        Make/O/D/N=200 v:$(name+"Y")/WAVE=fy=fits[i][%height]*width/fits[i][%bin]*exp(-((fx[p]/scale-fits[i][%center])/fits[i][%sigma])^2/2)
        BL2Curve(g,fy,fx,name,StringFromList(mod(i,6),"blue;orange;green;purple;brown;gray;"),2.2,0)
        sprintf more,"%d proton%s   %s %s",fits[i][%protons],SelectString(fits[i][%protons]>1,"","s"),BL2PM(fits[i][%center]*scale,fits[i][%center_sd]*scale),BL2EnergyShort()
        text+=SelectString(i>0,"","\r")+more
        if(i>0)
            sprintf more,"  (%.3f × single)",fits[i][%center]/fits[0][%center]
            text+=more
        endif
    endfor
    ModifyGraph/W=$g log(left)=1
    SetAxis/W=$g left 0.7,WaveMax(y1)*30
    SetAxis/W=$g bottom 0,limitX
    BL2AxisText(g,"bottom",BL2EnergyLabel())
    sprintf more,"Net counts per %.4g %s",width*scale,BL2EnergyShort()
    BL2AxisText(g,"left",more)
    BL2Frame(g,big,"Fits to the proton peaks",BL2Subtitle(series,m)+",  background subtracted")
    BL2Note(g,"RT",2,3,big,text)
    return ""
End

Function/S BL2PlotShape(String g,DFREF v,Variable series,Variable m,Variable big)
    DFREF sd=BL2Folder(series)
    Wave Set=root:BL2:Set
    // A second proton at another time makes the pulse wider.
    String column=StringFromList(m,"spec_fwhm;gauss_fwhm;trap_flat;"),label0=StringFromList(m,"Full width at half height (samples);Full width of the Gaussian (samples);Slope of the flat top (0 for a clean pulse);")
    String mt=BL2Tag(m)
    Wave e=sd:$(mt+"_energy"),shape=sd:$column,ei=sd:event_index,rc=sd:run_counted,win=sd:$(mt+"_window")
    Variable scale=BL2EnergyScale(m),limitX=BL2FromKeV(Set[%EnergyNear],m)
    Extract/FREE e,x1,rc[ei[p]] && (win[p]==1 || win[p]==3) && numtype(e[p]+shape[p])==0
    Extract/FREE shape,y1,rc[ei[p]] && (win[p]==1 || win[p]==3) && numtype(e[p]+shape[p])==0
    if(numpnts(y1)<5)
        return "There are not enough events in the signal window."
    endif
    x1*=scale
    Variable low=BL2Quantile(y1,0.002),high=BL2Quantile(y1,0.998),room=0.25*(high-low)+1e-6
    low-=room
    high+=2*room
    Variable cell=(high-low)/120
    if(m==0)
        // The width is a whole number of samples.
        cell=max(1,ceil(cell))
        low=floor(low)-0.5
        high=low+120*cell
    endif
    Variable top=BL2Hist2D(v,"ShapeMap",x1,y1,0,limitX/200,200,low,cell,120)
    Wave image=v:ShapeMap
    BL2Image(g,image,top,big,"Counts")
    SetAxis/W=$g bottom 0,limitX
    SetAxis/W=$g left low,high
    BL2AxisText(g,"bottom",BL2EnergyLabel())
    BL2AxisText(g,"left",label0)
    BL2Frame(g,big,"Pulse shape against energy",BL2Subtitle(series,m)+",  signal window")
    return ""
End

Function/S BL2PlotMethods(String g,DFREF v,Variable series,Variable big)
    DFREF sd=BL2Folder(series)
    DFREF res=BL2Results()
    Wave Set=root:BL2:Set
    Variable m,bins,ratio,limitX=0,width=0,top=1,row=BL2SeriesRow(series),scale
    String text="",mt,name
    // One axis and one bin width for all methods, in the unit on the screen
    for(m=0;m<3;m+=1)
        if(BL2HasMethod(m))
            limitX=max(limitX,BL2FromKeV(Set[%EnergyNear],m))
            width=max(width,BL2FromKeV(Set[%EnergyBin],m))
        endif
    endfor
    for(m=0;m<3;m+=1)
        if(!BL2HasMethod(m))
            continue
        endif
        BL2NeedCount(m)
        mt=BL2Tag(m)
        name="Net_"+mt
        Wave e=sd:$(mt+"_energy"),win=sd:$(mt+"_window"),ei=sd:event_index,rc=sd:run_counted
        scale=BL2EnergyScale(m)
        ratio=BL2WindowScale(m)
        Extract/FREE e,inside,(win[p]==1 || win[p]==3) && rc[ei[p]]
        Extract/FREE e,outside,(win[p]==-1 || win[p]==3) && rc[ei[p]]
        inside*=scale
        outside*=scale
        bins=max(2,ceil(limitX/width))
        Make/FREE/D/N=0 net,spreadSq
        BL2NetHistogram(inside,outside,0,width,bins,ratio,net,spreadSq)
        Make/O/D/N=(bins) v:$name/WAVE=h=Set[%LogCounts] ? max(net[p],0.1) : net[p]
        SetScale/P x,0,width,"",h
        top=max(top,WaveMax(h))
        BL2Steps(g,h,name,mt,0,1.6,0)
        text+=SelectString(strlen(text)>0,"","\r")+"\\s("+name+") "+BL2MethodName(m)
    endfor
    BL2CountAxis(g,top,1)
    SetAxis/W=$g bottom 0,limitX
    BL2AxisText(g,"bottom",BL2EnergyLabel())
    sprintf name,"Net counts per %.4g %s",width,BL2EnergyShort()
    BL2AxisText(g,"left",name)
    BL2Frame(g,big,"Energy spectra of the methods",BL2SeriesName(series)+",  background subtracted")
    BL2Key(g,"RT",3,4,big,text)
    return ""
End

// The other method in a comparison: the first one that is there and is not m.
Function BL2OtherMethod(Variable m)
    Variable i
    for(i=0;i<3;i+=1)
        if(i!=m && BL2HasMethod(i))
            return i
        endif
    endfor
    return -1
End

Function/S BL2PlotTwo(String g,DFREF v,Variable series,Variable m,String what,Variable big)
    DFREF sd=BL2Folder(series)
    Wave Set=root:BL2:Set
    Variable other=BL2OtherMethod(m),isTime=cmpstr(what,"time")==0,a,b,low,high,step
    Wave w1=sd:$(BL2Tag(m)+"_"+what),w2=sd:$(BL2Tag(other)+"_"+what),ei=sd:event_index,rc=sd:run_counted
    Extract/FREE w1,x1,rc[ei[p]] && numtype(w1[p]+w2[p])==0
    Extract/FREE w2,y1,rc[ei[p]] && numtype(w1[p]+w2[p])==0
    if(numpnts(x1)<5)
        return "There are not enough events."
    endif
    Variable top,average
    if(isTime)
        // The difference of the two times, against the time of the first method.
        y1=(y1[p]-x1[p])*BL2TimeStep()
        x1=BL2TimeValue(0)+x1[p]*BL2TimeStep()
        average=BL2Quantile(y1,0.5)
        step=max(6*(BL2Quantile(y1,0.84)-BL2Quantile(y1,0.16)),4*BL2TimeStep())
        low=average-step
        high=average+step
        top=BL2Hist2D(v,"TimeMap",x1,y1,BL2TimeValue(0),BL2Samples/256*BL2TimeStep(),256,low,(high-low)/120,120)
        Wave image=v:TimeMap
        BL2Image(g,image,top,big,"Counts")
        SetAxis/W=$g bottom BL2TimeValue(0),BL2TimeValue(BL2Samples)
        SetAxis/W=$g left low,high
        BL2AxisText(g,"bottom","Time from the "+BL2MethodWord(m)+" ("+BL2TimeShort()+")")
        BL2AxisText(g,"left",BL2MethodName(other)+" minus "+BL2MethodWord(m)+" ("+BL2TimeShort()+")")
    else
        a=BL2EnergyScale(m)
        b=BL2EnergyScale(other)
        x1*=a
        y1*=b
        high=BL2FromKeV(Set[%EnergyNear],m)
        low=BL2FromKeV(Set[%EnergyNear],other)
        top=BL2Hist2D(v,"EnergyMap",x1,y1,0,high/200,200,0,low/200,200)
        Wave map=v:EnergyMap
        BL2Image(g,map,top,big,"Counts")
        SetAxis/W=$g bottom 0,high
        SetAxis/W=$g left 0,low
        BL2AxisText(g,"bottom",BL2MethodName(m)+" ("+BL2EnergyShort()+")")
        BL2AxisText(g,"left",BL2MethodName(other)+" ("+BL2EnergyShort()+")")
    endif
    BL2Frame(g,big,SelectString(isTime,"Energy from two methods","Time from two methods"),BL2SeriesName(series))
    if(isTime)
        String text
        sprintf text,"Median difference %.4g %s\rHalf width %.3g %s",average,BL2TimeShort(),(BL2Quantile(y1,0.84)-BL2Quantile(y1,0.16))/2,BL2TimeShort()
        BL2Note(g,"RT",2,3,big,text)
    endif
    return ""
End

Function/S BL2PlotByMethod(String g,DFREF v,Variable series,Variable big)
    DFREF sd=BL2Folder(series)
    Variable m,k=0
    Make/O/D/N=3 v:MethodAt/WAVE=x1=NaN,v:MethodAt2/WAVE=x2=NaN,v:PoissonCount/WAVE=y1=NaN,v:PoissonSD/WAVE=e1=NaN,v:DirectCount/WAVE=y2=NaN,v:DirectSD/WAVE=e2=NaN
    Make/O/D/N=3 v:TickAt/WAVE=at=p
    Make/O/T/N=3 v:TickName/WAVE=names=StringFromList(p,"Spec amp\rmaximum;Gaussian\rfit;Trapezoid\rfilter;")
    for(m=0;m<3;m+=1)
        if(!BL2HasMethod(m))
            continue
        endif
        BL2NeedCount(m)
        Wave total=sd:$("total_"+BL2Tag(m))
        x1[m]=m-0.09
        x2[m]=m+0.09
        y1[m]=total[%poisson]
        e1[m]=total[%poisson_sd]
        y2[m]=total[%direct]
        e2[m]=total[%direct_sd]
        k+=1
    endfor
    BL2Points(g,y1,x1,e1,"timing","blue",19,5)
    BL2Points(g,y2,x2,e2,"direct","orange",16,5)
    SetAxis/W=$g bottom -0.6,2.6
    BL2Room(g,"left",y1,e1,0.3)
    BL2AxisText(g,"left","Protons in the series")
    BL2Frame(g,big,"Protons counted with each method",BL2SeriesName(series))
    ModifyGraph/W=$g userticks(bottom)={at,names}
    BL2Key(g,"RT",3,4,big,"\\s(timing) Poisson counting, timing spectrum\r\\s(direct) Direct counting, energy spectrum")
    return ""
End

// Four quantities that should not move from run to run, one above the other.
Function/S BL2PlotTrends(String g,DFREF v,Variable series,Variable m,Variable big)
    DFREF sd=BL2Folder(series)
    BL2RunTrends(series,m)
    Wave trends=sd:trends
    Variable n=DimSize(trends,0),i,average,averageSD,chi2,scale=BL2EnergyScale(m)
    String name,axis,labels="Energy ("+BL2EnergyShort()+");Time ("+BL2TimeShort()+");Baseline (a.u.);Noise (a.u.);",text="",more
    Make/O/D/N=(n) v:TrendRun/WAVE=at=trends[p][0]
    for(i=0;i<4;i+=1)
        name="Trend"+num2istr(i)
        axis="L"+num2istr(i)
        Make/O/D/N=(n) v:$name/WAVE=y1=trends[p][2*i+1],v:$(name+"SD")/WAVE=e1=trends[p][2*i+2]
        if(i==0)
            y1*=scale
            e1*=scale
        elseif(i==1)
            y1=BL2TimeValue(y1[p])
            e1*=BL2TimeStep()
        endif
        average=BL2WeightedMean(y1,e1,averageSD,chi2)
        Make/O/D/N=2 v:$(name+"Mean")/WAVE=mean0=average,v:TrendEnds/WAVE=ends
        ends[0]=WaveMin(at)
        ends[1]=WaveMax(at)
        AppendToGraph/W=$g/L=$axis y1/TN=$name vs at
        AppendToGraph/W=$g/L=$axis mean0/TN=$(name+"_mean") vs ends
        Variable a,b,c
        BL2Rgb(BL2Tag(m),a,b,c)
        ModifyGraph/W=$g mode($name)=3,marker($name)=19,msize($name)=2.5,rgb($name)=(a,b,c),rgb($(name+"_mean"))=(20000,21000,24000),lstyle($(name+"_mean"))=3
        ErrorBars/W=$g/T=0/L=1 $name Y,wave=(e1,e1)
        ModifyGraph/W=$g axisEnab($axis)={1-0.25*(i+1)+0.03,1-0.25*i},freePos($axis)={0,kwFraction},lblPosMode($axis)=1
        SetAxis/W=$g/A/N=2 $axis
        sprintf more,"χ²/dof %.2f",chi2/max(1,n-1)
        BL2AxisText(g,axis,StringFromList(i,labels)+"\r\\Z10"+more)
    endfor
    BL2AxisText(g,"bottom","Run number")
    BL2Frame(g,big,"Stability from run to run",BL2Subtitle(series,m)+",  single protons in the signal window")
    ModifyGraph/W=$g nticks(L0)=3,nticks(L1)=3,nticks(L2)=3,nticks(L3)=3,lblMargin=4
    BL2Boxes(g,"0,0,1,0.22;0,0.25,1,0.47;0,0.5,1,0.72;0,0.75,1,0.97;")
    return ""
End

// One event

Function/S BL2EventText(Variable series,Variable event)
    DFREF sd=BL2Folder(series)
    Wave er=sd:event_run,ew=sd:event_row
    String text
    sprintf text,"Series %d,  run %d,  event %d of the file",series,er[event],ew[event]+1
    return text
End

Function/S BL2PlotSpecWave(String g,DFREF v,Variable series,Variable big)
    DFREF sd=BL2Folder(series)
    Wave Set=root:BL2:Set,er=sd:event_run
    Variable event=limit(round(Set[%Event]),0,numpnts(er)-1),i
    Make/O/D/N=(BL2Samples) v:SpecWave/WAVE=y1
    Make/FREE/D/N=(BL2Samples) pre
    if(BL2Waveform(sd,event,y1,pre)!=0)
        return "The waveform file of this run cannot be read. Is its disk or Google Drive connected?"
    endif
    // The same event with the settings on this page.
    Wave one=BL2Maximum(y1,Set),fit=BL2Gauss(y1,one,Set)
    SetScale/P x,BL2TimeValue(0),BL2TimeStep(),"",y1
    Variable a,b,c
    AppendToGraph/W=$g y1/TN=spec
    BL2Rgb("spec",a,b,c)
    ModifyGraph/W=$g rgb(spec)=(a,b,c),lsize(spec)=1
    BL2AxisText(g,"left","Spec amp (digitizer counts)")
    BL2AxisText(g,"bottom",BL2TimeLabel())
    SetAxis/W=$g bottom BL2TimeValue(0),BL2TimeValue(BL2Samples)
    String key0="\\s(spec) Spec amp",text,more
    Make/O/D/N=1 v:PeakX/WAVE=px=BL2TimeValue(one[1]),v:PeakY/WAVE=py=one[3]
    BL2Points(g,py,px,$"","peak","orange",8,6)
    Make/O/D/N=2 v:BaseX/WAVE=bx=BL2TimeValue(p*BL2Samples),v:BaseY/WAVE=by=one[2]
    BL2Curve(g,by,bx,"base","gray",1.2,3)
    key0+="\r\\s(peak) Maximum\r\\s(base) Baseline"
    if(fit[20])
        Duplicate/O y1,v:GaussCurve/WAVE=y2
        y2=fit[3]+fit[0]*exp(-((p-fit[1])/fit[2])^2)
        AppendToGraph/W=$g y2/TN=gaussian
        BL2Rgb("gauss",a,b,c)
        ModifyGraph/W=$g rgb(gaussian)=(a,b,c),lsize(gaussian)=2
        key0+="\r\\s(gaussian) Gaussian fit"
    endif
    Variable low=WaveMin(y1),high=WaveMax(y1)
    SetAxis/W=$g left low-0.05*(high-low),high+0.12*(high-low)
    sprintf text,"\\f01Maximum\\f00\rEnergy %s   Time %s\rNoise %.3g a.u.   S/N %.1f   FWHM %.0f samples",BL2EnergyWritten(one[0],0),BL2TimeWritten(one[1]),one[4],one[5],one[6]
    if(fit[20])
        sprintf more,"\r\\f01Gaussian fit\\f00\rEnergy %s ± %s   Time %.3f ± %.3f %s\rWidth %.1f samples   χ²/dof %.2f",BL2Cell(fit[0]*BL2EnergyScale(1),BL2EnergyFormat()),BL2EnergyWritten(fit[4],1),BL2TimeValue(fit[1]),fit[5]*BL2TimeStep(),BL2TimeShort(),fit[2],fit[12]
        text+=more
    else
        text+="\r\\f01Gaussian fit\\f00\rNo good fit for this waveform"
    endif
    BL2Frame(g,big,"Spec amp waveform",BL2EventText(series,event))
    BL2Note(g,"RT",2,3,big,text)
    BL2Key(g,"LT",2,3,big,key0)
    return ""
End

Function/S BL2PlotPreWave(String g,DFREF v,Variable series,Variable big)
    DFREF sd=BL2Folder(series)
    Wave Set=root:BL2:Set,er=sd:event_run
    Variable event=limit(round(Set[%Event]),0,numpnts(er)-1),step=BL2TimeStep(),zero=BL2TimeValue(0),a,b,c
    Make/O/D/N=(BL2Samples) v:PreampWave/WAVE=y1
    Make/FREE/D/N=(BL2Samples) spec
    if(BL2Waveform(sd,event,spec,y1)!=0)
        return "The waveform file of this run cannot be read. Is its disk or Google Drive connected?"
    endif
    Wave one=BL2Trapezoid(y1,Set)
    Make/FREE/D/N=(BL2Samples) signal=y1[p]-one[2]
    Wave slow=BL2Filter(signal,Set[%ERise],Set[%ETop],Set[%Decay]),fast=BL2Filter(signal,Set[%TRise],Set[%TTop],Set[%Decay])
    Make/O/D/N=(BL2Samples) v:EnergyFilter/WAVE=y2=slow[p],v:TimeFilter/WAVE=y3=fast[p],v:PreampSignal/WAVE=y4=signal[p]
    SetScale/P x,zero,step,"",y1,y2,y3,y4
    AppendToGraph/W=$g y4/TN=preamp
    AppendToGraph/W=$g y3/TN=timing
    AppendToGraph/W=$g y2/TN=trapezoid
    BL2Rgb("gray",a,b,c)
    ModifyGraph/W=$g rgb(preamp)=(a,b,c),lsize(preamp)=1
    BL2Rgb("orange",a,b,c)
    ModifyGraph/W=$g rgb(timing)=(a,b,c),lsize(timing)=1.4
    BL2Rgb("trap",a,b,c)
    ModifyGraph/W=$g rgb(trapezoid)=(a,b,c),lsize(trapezoid)=2.2
    BL2AxisText(g,"left","Preamp without its baseline (digitizer counts)")
    BL2AxisText(g,"bottom",BL2TimeLabel())
    SetAxis/W=$g bottom zero,BL2TimeValue(BL2Samples)
    Variable high=max(WaveMax(y2),max(WaveMax(y3),WaveMax(y4))),low=min(WaveMin(y2),min(WaveMin(y3),WaveMin(y4)))
    SetAxis/W=$g left low-0.05*(high-low),high+0.3*(high-low)
    String key0="\\s(preamp) Preamp\r\\s(trapezoid) Energy filter\r\\s(timing) Time filter",text
    if(one[23])
        Make/O/D/N=2 v:CrossX/WAVE=cx=BL2TimeValue(one[8+p]),v:CrossY/WAVE=cy=one[5]
        BL2Points(g,cy,cx,$"","crossings","purple",19,3.5)
        Make/O/D/N=1 v:ReadX/WAVE=rx=BL2TimeValue(one[10]),v:ReadY/WAVE=ry=one[0]
        BL2Points(g,ry,rx,$"","energy","red",16,4.5)
        key0+="\r\\s(crossings) Crossing level\r\\s(energy) Energy is read here"
    endif
    BL2Mark(g,BL2TimeValue(one[1]),"red",3)
    sprintf text,"\\f01Trapezoid filter\\f00\rEnergy %s   Time %s\rS/N %.1f   Steps %d\rSlopes %.2f, %.2f, %.2f",BL2EnergyWritten(one[0],2),BL2TimeWritten(one[1]),one[15],one[18],one[20],one[22],one[21]
    BL2Frame(g,big,"Preamp waveform and trapezoid filter",BL2EventText(series,event))
    BL2Note(g,"RT",2,3,big,text)
    BL2Key(g,"LT",2,3,big,key0)
    return ""
End

// Many waveforms on top of each other, as on a storage oscilloscope.
Function/S BL2PlotPile(String g,DFREF v,Variable series,Variable m,Variable preamp,Variable big)
    DFREF sd=BL2Folder(series)
    Wave Set=root:BL2:Set,ei=sd:event_index,rc=sd:run_counted
    Wave band=sd:$(BL2Tag(m)+"_protons"),win=sd:$(BL2Tag(m)+"_window")
    Variable kind=Set[%EventKind],i,n
    Make/FREE/D/N=(numpnts(ei)) row=p
    Wave here=BL2FileHere(sd)
    Make/FREE/B/N=(numpnts(ei)) good=here[ei[p]] && BL2IsKind(sd,m,kind,p)
    Extract/FREE row,chosen,good[p]
    n=min(numpnts(chosen),Set[%PileEvents])
    if(n<1)
        return "No waveform file on this computer has an event of this kind."
    endif
    Make/FREE/W/N=(BL2Samples,n) waves
    Make/FREE/D/N=(BL2Samples) spec,pre
    Make/O/D/N=(BL2Samples) v:PileAverage/WAVE=average=0
    for(i=0;i<n;i+=1)
        if(BL2Waveform(sd,chosen[floor(i*numpnts(chosen)/n)],spec,pre)!=0)
            return "The waveform files of this series cannot be read. Is their disk or Google Drive connected?"
        endif
        Variable base
        if(preamp)
            base=mean(pre,50,399)
            waves[][i]=limit(pre[p]-base,-32768,32767)
            average+=(pre[p]-base)/n
        else
            base=BL2Quantile(spec,0.5)
            waves[][i]=limit(spec[p]-base,-32768,32767)
            average+=(spec[p]-base)/n
        endif
    endfor
    Variable low=WaveMin(waves),high=WaveMax(waves),room=0.05*(high-low)+1
    low-=room
    high+=2*room
    Make/FREE/D/N=(BL2Samples*n) x1=BL2TimeValue(mod(p,BL2Samples)),y1
    Duplicate/FREE waves,flat
    Redimension/N=(BL2Samples*n) flat
    y1=flat[p]
    Variable top=BL2Hist2D(v,"PileMap",x1,y1,BL2TimeValue(0)-0.01*BL2TimeStep(),8*BL2TimeStep(),256,low,(high-low)/160,160),a,b,c
    Wave image=v:PileMap
    BL2Image(g,image,top,big,"Samples")
    SetScale/P x,BL2TimeValue(0),BL2TimeStep(),"",average
    AppendToGraph/W=$g average/TN=average
    BL2Rgb("blue",a,b,c)
    ModifyGraph/W=$g rgb(average)=(a,b,c),lsize(average)=2
    SetAxis/W=$g bottom BL2TimeValue(0),BL2TimeValue(BL2Samples)
    SetAxis/W=$g left low,high
    BL2AxisText(g,"bottom",BL2TimeLabel())
    BL2AxisText(g,"left",SelectString(preamp,"Spec amp","Preamp")+" without its baseline (counts)")
    BL2Frame(g,big,SelectString(preamp,"Spec amp waveforms together","Preamp waveforms together"),BL2SeriesName(series)+",  "+num2istr(n)+" events,  "+LowerStr(StringFromList(kind,BL2KindList())))
    BL2Key(g,"RT",3,4,big,"\\s(average) Average of these waveforms")
    return ""
End

Function/S BL2KindList()
    return "All events;Signal window;1 proton in the signal window;2 protons in the signal window;3 or more protons in the signal window;Signal window, below the lowest band;Signal window, above the bands or in a gap;Background window only;Before the signal window;After the background window;End of the digitizer range;Two or more steps in the preamp;Methods see different numbers;No pulse found;"
End

// Does event k belong to this kind? The kinds are the entries of the list above.
Function BL2IsKind(DFREF sd,Variable m,Variable kind,Variable k)
    Wave ei=sd:event_index,rc=sd:run_counted,class=sd:$(BL2Tag(m)+"_class")
    if(!rc[ei[k]])
        return 0
    endif
    switch(kind)
        case 0:
            return 1
        case 1:
            return class[k]<=11
        case 2:
            return class[k]==1
        case 3:
            return class[k]==2
        case 4:
            return class[k]>=3 && class[k]<=8
        case 5:
            return class[k]==9
        case 6:
            return class[k]==10
        case 7:
            return class[k]==12
        case 8:
            return class[k]==13
        case 9:
            return class[k]==14
        case 10:
            Wave railA=sd:event_spec_rail,railB=sd:event_preamp_rail
            return railA[k] || railB[k]
        case 11:
            Wave/Z pulses=sd:trap_pulses
            if(!WaveExists(pulses))
                return 0
            endif
            return pulses[k]>1
        case 12:
            Wave/Z b0=sd:spec_protons,b1=sd:gauss_protons,b2=sd:trap_protons
            if(WaveExists(b0) && WaveExists(b1))
                if(b0[k]!=b1[k])
                    return 1
                endif
            endif
            if(WaveExists(b0) && WaveExists(b2))
                if(b0[k]!=b2[k])
                    return 1
                endif
            endif
            if(WaveExists(b1) && WaveExists(b2))
                return b1[k]!=b2[k]
            endif
            return 0
        case 13:
            return class[k]==16
    endswitch
    return 0
End

Function/S BL2PlotScan2D(String g,DFREF v,Variable doubles,Variable big)
    DFREF res=BL2Results()
    Wave Set=root:BL2:Set
    Wave/Z w=res:$(SelectString(doubles,"scan_width","scan_doubles"))
    if(!WaveExists(w))
        return "Press \"Scan the energy filter\" on the Waveforms page first."
    endif
    Wave rise=res:scan_rise,flat=res:scan_top
    Variable nr=numpnts(rise),nt=numpnts(flat),i,j,best=NaN,bi=0,bj=0
    if(numtype(WaveMin(w))!=0)
        return "No filter of the scan gave a clean peak."
    endif
    Duplicate/O w,v:ScanMap/WAVE=image
    Make/O/D/N=(nr) v:ScanX/WAVE=ax=p
    Make/O/T/N=(nr) v:ScanXName/WAVE=tx=num2str(rise[p])
    Make/O/D/N=(nt) v:ScanY/WAVE=ay=p
    Make/O/T/N=(nt) v:ScanYName/WAVE=ty=num2str(flat[p])
    AppendImage/W=$g image
    ModifyImage/W=$g ScanMap ctab={*,*,Grays,0}
    ModifyImage/W=$g ScanMap ctab={*,*,YellowHot,0}
    ColorScale/W=$g/C/N=scale0/F=0/B=1/A=RC/E image=ScanMap,heightPct=88,width=12,"\\F'Arial'"+SelectString(doubles,"Peak width, FWHM (%)","Double over single protons (%)")
    String text
    for(i=0;i<nr;i+=1)
        for(j=0;j<nt;j+=1)
            if(numtype(w[i][j])!=0)
                continue
            endif
            sprintf text,"%.2f",w[i][j]
            SetDrawEnv/W=$g xcoord=bottom,ycoord=left,textxjust=1,textyjust=1,fname="Arial",fsize=11
            if(w[i][j]<(WaveMin(w)+WaveMax(w))/2)
                SetDrawEnv/W=$g xcoord=bottom,ycoord=left,textxjust=1,textyjust=1,fname="Arial",fsize=11,textrgb=(65535,65535,65535)
            endif
            DrawText/W=$g i,j,text
            if(rise[i]==Set[%ERise] && flat[j]==Set[%ETop])
                SetDrawEnv/W=$g xcoord=bottom,ycoord=left,fillpat=0,linefgc=(4626,14649,46517),linethick=3
                DrawRect/W=$g i-0.47,j+0.47,i+0.47,j-0.47
            endif
            if(!(w[i][j]>=best))
                best=w[i][j]
                bi=i
                bj=j
            endif
        endfor
    endfor
    BL2AxisText(g,"bottom","Rise time of the energy filter (samples)")
    BL2AxisText(g,"left","Flat top (samples)")
    BL2Frame(g,big,SelectString(doubles,"Width of the single-proton peak","Double protons over single protons"),"Trapezoid filter scan,  the blue frame marks the present filter")
    ModifyGraph/W=$g userticks(bottom)={ax,tx},userticks(left)={ay,ty}
    if(!doubles)
        sprintf text,"Narrowest peak: rise %d, top %d",rise[bi],flat[bj]
        BL2Note(g,"LT",2,2,big,text)
    endif
    return ""
End

// Neutron plots

Function/S BL2DetectorColor(Variable d)
    return StringFromList(d,"blue;orange;green;purple;")
End

Function/S BL2PlotAlphaTriton(String g,DFREF v,Variable series,Variable big)
    DFREF sd=BL2Folder(series)
    BL2RatioTrends(series)
    Wave mon=sd:monitor,trends=sd:ratio_trends
    Variable d,n=DimSize(mon,0),a,b,c
    String name,axisL,axisB,text
    Make/FREE/D/N=(n) row=p
    for(d=0;d<4;d+=1)
        Extract/FREE row,mine,mon[p][%detector]==d+1
        name="Ratio"+num2istr(d+1)
        axisL="L"+num2istr(d+1)
        axisB="B"+num2istr(mod(d,2)+1)
        Make/O/D/N=(max(1,numpnts(mine))) v:$(name+"Run")/WAVE=x1=NaN,v:$name/WAVE=y1=NaN,v:$(name+"SD")/WAVE=e1=NaN
        if(numpnts(mine)>0)
            x1=mon[mine[p]][%run]
            y1=mon[mine[p]][%ratio]
            e1=mon[mine[p]][%ratio_sd]
        endif
        Make/O/D/N=2 v:$(name+"LineX")/WAVE=lx,v:$(name+"LineY")/WAVE=ly=trends[d][%average]
        lx[0]=WaveMin(x1)-1
        lx[1]=WaveMax(x1)+1
        AppendToGraph/W=$g/L=$axisL/B=$axisB y1/TN=$name vs x1
        AppendToGraph/W=$g/L=$axisL/B=$axisB ly/TN=$(name+"_mean") vs lx
        BL2Rgb(BL2DetectorColor(d),a,b,c)
        ModifyGraph/W=$g mode($name)=3,marker($name)=19,msize($name)=2.2,rgb($name)=(a,b,c),rgb($(name+"_mean"))=(4400,6200,10000),lsize($(name+"_mean"))=1.6
        ErrorBars/W=$g/T=0/L=1 $name Y,wave=(e1,e1)
        Variable bottom0=d<2 ? 0.55 : 0,top0=d<2 ? 0.95 : 0.4,textY=d<2 ? 0.035 : 0.585
        ModifyGraph/W=$g axisEnab($axisL)={bottom0,top0},freePos($axisL)={mod(d,2)*0.54,kwFraction},lblPosMode($axisL)=1
        ModifyGraph/W=$g axisEnab($axisB)={mod(d,2)*0.54,mod(d,2)*0.54+0.46},freePos($axisB)={0,kwFraction},lblPosMode($axisB)=1
        SetAxis/W=$g/A/N=2 $axisL
        BL2AxisText(g,axisL,"Alpha / triton")
        BL2AxisText(g,axisB,"Run number")
        sprintf text,"Detector %d    %s    χ²/dof %.2f",d+1,BL2PM(trends[d][%average],trends[d][%average_sd]),trends[d][%chi2]/max(1,trends[d][%dof])
        SetDrawLayer/W=$g UserFront
        SetDrawEnv/W=$g xcoord=prel,ycoord=prel,textxjust=0,textyjust=0,fname="Arial",fsize=(big ? 13 : 11),fstyle=1,textrgb=(a,b,c)
        DrawText/W=$g mod(d,2)*0.54+0.01,textY,text
    endfor
    BL2Frame(g,big,"Alpha to triton ratio of the neutron monitor",BL2SeriesName(series)+",  every neutron makes one alpha and one triton, so the ratio is close to 1")
    BL2Boxes(g,"0,0.05,0.46,0.45;0.54,0.05,1,0.45;0,0.6,0.46,1;0.54,0.6,1,1;")
    return ""
End

Function/S BL2PlotMonitorRates(String g,DFREF v,Variable series,Variable big)
    DFREF sd=BL2Folder(series)
    Wave mon=sd:monitor,ms=root:BL2:SerMS,Set=root:BL2:Set
    Variable d,n=DimSize(mon,0),row0=BL2SeriesRow(series)
    String name,text=""
    if(!(ms[row0]>0))
        return "Type the trapping time of this series on the page Trap and series."
    endif
    Make/FREE/D/N=(n) row=p
    for(d=0;d<4;d+=1)
        Extract/FREE row,mine,mon[p][%detector]==d+1
        if(numpnts(mine)==0)
            continue
        endif
        name="Rate"+num2istr(d+1)
        Make/O/D/N=(numpnts(mine)) v:$(name+"Run")/WAVE=x1=mon[mine[p]][%run]
        Make/O/D/N=(numpnts(mine)) v:$name/WAVE=y1=mon[mine[p]][%monitor]/(mon[mine[p]][%openings]*(1e-3*ms[row0]+1e-6*Set[%ExtraN]))
        Make/O/D/N=(numpnts(mine)) v:$(name+"SD")/WAVE=e1=mon[mine[p]][%monitor_sd]/(mon[mine[p]][%openings]*(1e-3*ms[row0]+1e-6*Set[%ExtraN]))
        BL2Points(g,y1,x1,e1,name,BL2DetectorColor(d),str2num(StringFromList(d,"19;16;18;17;")),2.5)
        text+=SelectString(d>0,"","   ")+"\\s("+name+") Detector "+num2istr(d+1)
    endfor
    SetAxis/W=$g/A/N=2 bottom
    SetAxis/W=$g/A/N=2 left
    BL2AxisText(g,"bottom","Run number")
    BL2AxisText(g,"left","Alphas + tritons (1/s)")
    BL2Frame(g,big,"Neutron monitor rate",BL2SeriesName(series)+",  background subtracted")
    Legend/W=$g/C/N=legend0/F=0/B=1/E/A=MB "\\F'Arial'\\Z"+StringFromList(big,"11;13;")+text
    return ""
End

// Four groups of bars, one for each detector.
Function/S BL2PlotRegions(String g,DFREF v,Variable series,Variable big)
    DFREF sd=BL2Folder(series)
    BL2NeutronWays(series)
    Wave ways=sd:neutron_ways
    String names="Below the alphas, c1 − c2;Alphas, c2 − c3;Tritons, c3 − c4;Above the tritons, c4;",name,text=""
    Variable k,a,b,c
    Make/O/D/N=4 v:TickAt/WAVE=at=p+1
    Make/O/T/N=4 v:TickName/WAVE=tn="Detector "+num2istr(p+1)
    for(k=0;k<4;k+=1)
        name="Region"+num2istr(k+1)
        // A bar goes from one X value to the next one. The point between two bars is empty.
        Make/O/D/N=8 v:$(name+"X")/WAVE=x1=floor(p/2)+1+(k-1.5)*0.19+(mod(p,2)==0 ? -0.08 : 0.08)
        Make/O/D/N=8 v:$name/WAVE=y1=mod(p,2)==1 ? NaN : max(0.5,ways[floor(p/2)][1+k]-(k<3 ? ways[floor(p/2)][2+k] : 0))
        AppendToGraph/W=$g y1/TN=$name vs x1
        BL2Rgb(StringFromList(k,"gray;blue;orange;purple;"),a,b,c)
        ModifyGraph/W=$g mode($name)=5,hbFill($name)=2,lsize($name)=0,rgb($name)=(a,b,c)
        text+=SelectString(k>0,"","\r")+"\\K("+num2istr(a)+","+num2istr(b)+","+num2istr(c)+")\\W516\\K(0,0,0) "+StringFromList(k,names)
    endfor
    ModifyGraph/W=$g log(left)=1
    SetAxis/W=$g bottom 0.45,4.55
    SetAxis/W=$g left max(1,WaveMin(ways)/10+10),max(ways[4][%c1],100)*20
    BL2AxisText(g,"left","Counts")
    BL2Frame(g,big,"Counts between the thresholds of the neutron monitor",BL2SeriesName(series)+",  all runs in use")
    ModifyGraph/W=$g userticks(bottom)={at,tn}
    BL2Key(g,"RT",2,3,big,text)
    return ""
End

Function/S BL2PlotPulls(String g,DFREF v,Variable series,Variable big)
    DFREF sd=BL2Folder(series)
    Wave mon=sd:monitor
    Make/FREE/D/N=(DimSize(mon,0)) all=mon[p][%sigmas]
    Extract/FREE all,mine,numtype(all[p])==0
    if(numpnts(mine)<3)
        return "There are not enough runs."
    endif
    WaveStats/Q mine
    Variable average=V_avg,spread=V_sdev,n=V_npnts,top=BL2Hist(v,"PullCounts",mine,-5,0.4,25,0)
    Wave h=v:PullCounts
    BL2Steps(g,h,"runs","blue",0.35,1.5,0)
    Make/O/D/N=201 v:PullX/WAVE=x1=-5+0.05*p,v:PullY/WAVE=y1=n*0.4/sqrt(2*pi)*exp(-x1[p]^2/2)
    BL2Curve(g,y1,x1,"normal","red",2,0)
    SetAxis/W=$g bottom -5,5
    SetAxis/W=$g left 0,max(top,WaveMax(y1))*1.35
    BL2AxisText(g,"bottom","(Alphas − tritons) / uncertainty")
    BL2AxisText(g,"left","Runs and detectors")
    BL2Frame(g,big,"Alphas minus tritons",BL2SeriesName(series)+",  one entry for each run and detector")
    String text
    sprintf text,"Average %.3f ± %.3f\rSpread %.3f ± %.3f",average,spread/sqrt(n),spread,spread/sqrt(2*(n-1))
    BL2Note(g,"RT",2,3,big,text)
    BL2Key(g,"LT",2,3,big,"\\s(runs) Data\r\\s(normal) Counting statistics alone")
    return ""
End

Function/S BL2PlotWays(String g,DFREF v,Variable series,Variable big)
    DFREF sd=BL2Folder(series)
    BL2NeutronWays(series)
    Wave ways=sd:neutron_ways
    Variable d,k
    String text
    Make/O/D/N=4 v:TickAt/WAVE=at=p+1
    Make/O/T/N=4 v:TickName/WAVE=tn="Detector "+num2istr(p+1)
    Make/O/D/N=4 v:WayX1/WAVE=x1=p+0.85,v:WayX2/WAVE=x2=p+1,v:WayX3/WAVE=x3=p+1.15
    Make/O/D/N=4 v:FromAlphas/WAVE=y1=ways[p][%alpha],v:FromAlphasSD/WAVE=e1=ways[p][%alpha_sd],v:FromTritons/WAVE=y2=ways[p][%triton],v:FromTritonsSD/WAVE=e2=ways[p][%triton_sd],v:FromBoth/WAVE=y3=ways[p][%both],v:FromBothSD/WAVE=e3=ways[p][%both_sd]
    BL2Points(g,y1,x1,e1,"alphas","blue",19,5)
    BL2Points(g,y2,x2,e2,"tritons","orange",16,5)
    BL2Points(g,y3,x3,e3,"both","green",18,6)
    SetAxis/W=$g bottom 0.4,4.6
    Make/FREE/D/N=12 every=p<4 ? y1[p] : (p<8 ? y2[p-4] : y3[p-8]),everySD=p<4 ? e1[p] : (p<8 ? e2[p-4] : e3[p-8])
    BL2Room(g,"left",every,everySD,0.45)
    BL2AxisText(g,"left","Alphas + tritons in the series")
    BL2Frame(g,big,"Three ways to count the neutrons",BL2SeriesName(series)+",  they agree when both peaks are complete")
    ModifyGraph/W=$g userticks(bottom)={at,tn}
    text="All four detectors\rTwice the alphas  "+BL2PM(ways[4][%alpha],ways[4][%alpha_sd])+"\rTwice the tritons  "+BL2PM(ways[4][%triton],ways[4][%triton_sd])+"\r\\f01Both  "+BL2PM(ways[4][%both],ways[4][%both_sd])
    BL2Note(g,"RT",2,3,big,text)
    BL2Key(g,"LT",2,3,big,"\\s(alphas) Twice the alphas\r\\s(tritons) Twice the tritons\r\\s(both) Alphas + tritons")
    return ""
End

Function/S BL2PlotHistory(String g,DFREF v,Variable series,Variable big)
    DFREF sd=BL2Folder(series)
    Wave Set=root:BL2:Set,rn=sd:run_number,ms=root:BL2:SerMS
    Variable row=limit(round(Set[%HistoryRun]),0,numpnts(rn)-1),d,a,b,c,seconds=1e-3*ms[BL2SeriesRow(series)]+1e-6*Set[%ExtraN]
    if(numtype(seconds)!=0)
        return "Type the trapping time of this series on the page Trap and series."
    endif
    if(BL2CounterHistory(v,series,row,60)<2)
        return "The neutron file of this run cannot be read. Is its disk or Google Drive connected?"
    endif
    Wave history=v:history,at=v:historyOpening
    String name,text=""
    for(d=0;d<4;d+=1)
        name="Inside"+num2istr(d+1)
        Make/O/D/N=(numpnts(at)) v:$name/WAVE=y1=history[p][d]/seconds
        BL2Curve(g,y1,at,name,BL2DetectorColor(d),1.6,0)
        text+=SelectString(d>0,"","   ")+"\\s("+name+") Detector "+num2istr(d+1)
    endfor
    SetAxis/W=$g/A/N=2/E=1 left
    BL2AxisText(g,"bottom","Trap opening")
    BL2AxisText(g,"left","Alphas + tritons (1/s)")
    BL2Frame(g,big,"Neutron rate inside one run",BL2SeriesName(series)+",  run "+num2istr(rn[row]))
    Legend/W=$g/C/N=legend0/F=0/B=1/E/A=MB "\\F'Arial'\\Z"+StringFromList(big,"11;13;")+text
    return ""
End

Function/S BL2PlotPairRates(String g,DFREF v,Variable series,Variable m,Variable big)
    DFREF sd=BL2Folder(series)
    BL2Rates(m)
    Wave rate=sd:$("ratio_"+BL2Tag(m))
    Variable n=DimSize(rate,0)
    Make/O/D/N=(n) v:NeutronRate/WAVE=x1=rate[p][%neutron_rate],v:NeutronRateSD/WAVE=e1=rate[p][%neutron_rate_sd],v:ProtonRate/WAVE=y1=rate[p][%proton_rate],v:ProtonRateSD/WAVE=e2=rate[p][%proton_rate_sd]
    if(numtype(WaveMax(x1)+WaveMax(y1))!=0)
        return "Enter the trapping time of this series first."
    endif
    BL2Points(g,y1,x1,$"","runs",BL2Tag(m),19,2.5)
    ErrorBars/W=$g/T=0/L=1 runs XY,wave=(e1,e1),wave=(e2,e2)
    // The line through zero with the ratio of the whole series.
    WaveStats/Q x1
    Variable meanX=V_avg,low=V_min,high=V_max
    WaveStats/Q y1
    Variable ratio=V_avg/meanX
    Make/O/D/N=2 v:LineX/WAVE=lx,v:LineY/WAVE=ly
    lx={low,high}
    ly=ratio*lx[p]
    BL2Curve(g,ly,lx,"fitted","gray",1.6,3)
    BL2Room(g,"left",y1,e2,0.18)
    SetAxis/W=$g/A/N=2 bottom
    BL2AxisText(g,"bottom","Alphas + tritons (1/s)")
    BL2AxisText(g,"left","Protons (1/s)")
    BL2Frame(g,big,"Proton rate against neutron rate",BL2Subtitle(series,m)+",  one point for each run")
    BL2Key(g,"LT",2,3,big,"\\s(runs) Runs\r\\s(fitted) Same ratio as the average")
    return ""
End

// Trap and series

// A drawing of the trap electrodes to scale, with the door, the central trap and the mirror.
Function/S BL2PlotTrap(String g,DFREF v,Variable series,Variable big)
    DFREF base=root:BL2
    Wave Set=base:Set,ec=base:SerElec,ff=base:SerFirst
    Make/FREE/D/N=0 mm,gap
    BL2DrawnLengths(mm,gap)
    Variable n=numpnts(mm),i,row=BL2SeriesRow(series),at=0,total=(sum(mm)+sum(gap))/10,r1,g1,b1,length,door=Set[%Door],mirrors=Set[%MirrorEl]
    String remark,text,color
    length=BL2TrapLength(row,remark)
    // The door is at the upstream end and stays where it is. Then come the grounded electrodes of
    // the trap and the mirror. Their place depends on the number of electrodes of the series.
    Variable known=BL2Whole(ec[row],1,n),first=numtype(ff[row])==0 ? ff[row] : door+1,last=known ? first+ec[row]-1 : NaN
    if(known && last+mirrors>n)
        remark="only "+num2istr(n)+" electrodes, so the mirror does not fit"
    endif
    Make/O/D/N=2 v:TrapX/WAVE=x1={0,1},v:TrapY/WAVE=y1={0,0}
    x1[1]=total
    AppendToGraph/W=$g y1/TN=axis0 vs x1
    ModifyGraph/W=$g rgb(axis0)=(65535,65535,65535)
    SetAxis/W=$g bottom -0.02*total,1.02*total
    SetAxis/W=$g left -1.6,1.9
    SetDrawLayer/W=$g UserFront
    // Left and right end of the door, the trap and the mirror
    Make/FREE/D/N=(3,2) ends=NaN
    for(i=0;i<n;i+=1)
        Variable part=-1,width=mm[i]/10
        if(known && i+1>=first-door && i+1<first)
            part=0
        elseif(known && i+1>=first && i+1<=last)
            part=1
        elseif(known && i+1>last && i+1<=last+mirrors)
            part=2
        endif
        color=SelectString(part<0,StringFromList(part,"orange;blue;purple;"),"gray")
        BL2Rgb(color,r1,g1,b1)
        if(part<0)
            r1=47000
            g1=48500
            b1=51000
        else
            ends[part][0]=numtype(ends[part][0])==0 ? ends[part][0] : at
            ends[part][1]=at+width
        endif
        SetDrawEnv/W=$g xcoord=bottom,ycoord=left,fillfgc=(r1,g1,b1),linethick=0
        DrawRect/W=$g at,1,at+width,0.62
        SetDrawEnv/W=$g xcoord=bottom,ycoord=left,fillfgc=(r1,g1,b1),linethick=0
        DrawRect/W=$g at,-0.62,at+width,-1
        SetDrawEnv/W=$g xcoord=bottom,ycoord=left,textxjust=1,textyjust=1,fname="Arial",fsize=11,fstyle=1,textrgb=(65535,65535,65535)
        DrawText/W=$g at+width/2,0.81,num2istr(i+1)
        at+=(mm[i]+gap[i])/10
    endfor
    if(known)
        Variable start=ends[1][0],finish=ends[1][1],middle=(start+finish)/2
        SetDrawEnv/W=$g xcoord=bottom,ycoord=left,fillfgc=(4626,14649,46517,9000),linethick=0
        DrawRRect/W=$g start,0.42,finish,-0.42
        SetDrawEnv/W=$g xcoord=bottom,ycoord=left,arrow=3,arrowlen=9,linefgc=(4400,6200,10000),linethick=1.2
        DrawLine/W=$g start,1.34,finish,1.34
        sprintf text,"%d grounded electrodes,  %.3f cm",ec[row],length
        if(numtype(length)!=0)
            text=num2istr(ec[row])+" grounded electrodes,  length not known yet"
        endif
        SetDrawEnv/W=$g xcoord=bottom,ycoord=left,textxjust=1,textyjust=0,fname="Arial",fsize=(big ? 15 : 13),fstyle=1,textrgb=(4626,14649,46517)
        DrawText/W=$g middle,1.42,text
        SetDrawEnv/W=$g xcoord=bottom,ycoord=left,textxjust=1,textyjust=1,fname="Arial",fsize=(big ? 14 : 12),textrgb=(4626,14649,46517)
        DrawText/W=$g middle,0,"trapped protons"
        for(i=0;i<3;i+=2)
            if(numtype(ends[i][0])!=0)
                continue
            endif
            BL2Rgb(StringFromList(i,"orange;blue;purple;"),r1,g1,b1)
            Variable place=(ends[i][0]+ends[i][1])/2
            SetDrawEnv/W=$g xcoord=bottom,ycoord=left,textxjust=1,textyjust=0,fname="Arial",fsize=(big ? 14 : 12),fstyle=1,textrgb=(r1,g1,b1)
            DrawText/W=$g place,1.07,StringFromList(i,"door;trap;mirror;")
        endfor
        // The neutrons come in through the door and leave through the mirror.
        SetDrawEnv/W=$g xcoord=bottom,ycoord=left,arrow=1,arrowlen=9,linefgc=(30000,31500,34500),linethick=1.2
        DrawLine/W=$g 0,0,start-0.02*total,0
        SetDrawEnv/W=$g xcoord=bottom,ycoord=left,textxjust=0,textyjust=0,fname="Arial",fsize=(big ? 13 : 11),textrgb=(26000,28000,32000)
        DrawText/W=$g 0,0.05,"neutron beam"
        TextBox/W=$g/C/N=numbers/F=0/B=1/A=MB/X=0/Y=4 "\\F'Arial'\\Z"+StringFromList(big,"12;14;")+BL2TrapKey()
    else
        SetDrawEnv/W=$g xcoord=bottom,ycoord=left,textxjust=1,textyjust=1,fname="Arial",fsize=(big ? 16 : 14),fstyle=1,textrgb=(55255,6425,7196)
        DrawText/W=$g total/2,0.12,"How many electrodes does the trap of series "+num2istr(series)+" have?"
        SetDrawEnv/W=$g xcoord=bottom,ycoord=left,textxjust=1,textyjust=1,fname="Arial",fsize=(big ? 14 : 12),textrgb=(26000,28000,32000)
        DrawText/W=$g total/2,-0.14,"Type the number in the column Central of the series table.  Then door, trap and mirror get their colors."
    endif
    BL2AxisText(g,"bottom","Position along the trap (cm)")
    BL2Frame(g,big,StringFromList(Set[%Trap],"Mark II;Mark III;Proton;")+" trap,  drawn to scale along its axis",BL2SeriesName(series)+SelectString(strlen(remark)>0,"",",  "+remark))
    ModifyGraph/W=$g noLabel(left)=2,axThick(left)=0,nticks(left)=0,mirror(bottom)=0,mirror(left)=0,tick(bottom)=0
    return ""
End

// The colors of the trap drawing in words
Function/S BL2TrapKey()
    String text="",list="orange,Door,  high voltage;blue,Trap,  grounded;purple,Mirror,  high voltage;",one,more
    Variable i,r1,g1,b1
    for(i=0;i<3;i+=1)
        one=StringFromList(i,list)
        BL2Rgb(StringFromList(0,one,","),r1,g1,b1)
        sprintf more,"\\K(%d,%d,%d)\\W516\\K(0,0,0) %s        ",r1,g1,b1,one[strsearch(one,",",0)+1,Inf]
        text+=more
    endfor
    return text+"\\K(47000,48500,51000)\\W516\\K(0,0,0) Not used"
End

Function/S BL2PlotByLength(String g,DFREF v,Variable m,Variable big)
    DFREF res=BL2Results()
    Wave no=root:BL2:SerNo,Set=root:BL2:Set,use=root:BL2:SerUse,el=root:BL2:SerElec
    String mt=BL2Tag(m),name,text="",more
    Variable i,k=0,n=0,scale=BL2EnergyScale(m),limitX=BL2FromKeV(Set[%EnergyNear],m),width=2*BL2FromKeV(Set[%EnergyBin],m),top=0,r1,g1,b1
    BL2Rates(m)
    Wave rate=res:$("rates_"+mt)
    for(i=0;i<numpnts(no);i+=1)
        n+=BL2HasProtons(no[i]) && use[i]
    endfor
    for(i=0;i<numpnts(no);i+=1)
        if(!BL2HasProtons(no[i]) || !use[i])
            continue
        endif
        DFREF sd=BL2Folder(no[i])
        Wave e=sd:$(mt+"_energy"),win=sd:$(mt+"_window"),ei=sd:event_index,rc=sd:run_counted
        Extract/FREE e,mine,(win[p]==1 || win[p]==3) && rc[ei[p]]
        mine*=scale
        name="Length"+num2istr(k+1)
        BL2Hist(v,name,mine,0,width,max(2,ceil(limitX/width)),0)
        Wave h=v:$name
        // Counts for the same number of neutrons, so the curves grow with the trap length.
        if(rate[i][%neutrons]>0)
            h*=1e6/rate[i][%neutrons]
        endif
        if(Set[%LogCounts])
            h=max(h[p],0.05)
        endif
        top=max(top,WaveMax(h))
        AppendToGraph/W=$g h/TN=$name
        BL2Ramp(k,n,r1,g1,b1)
        ModifyGraph/W=$g mode($name)=6,rgb($name)=(r1,g1,b1),lsize($name)=1.4
        sprintf more,"%s\\s(%s) %.2f cm,  %d electrodes",SelectString(k>0,"","\r"),name,rate[i][%length_cm],el[i]
        text+=more
        k+=1
    endfor
    BL2CountAxis(g,top,0.9)
    if(Set[%LogCounts])
        SetAxis/W=$g left 0.05,max(top,1)*8
    endif
    SetAxis/W=$g bottom 0,limitX
    BL2AxisText(g,"bottom",BL2EnergyLabel())
    BL2AxisText(g,"left","Counts per million alphas + tritons")
    BL2Frame(g,big,"Energy spectrum for each trap length",BL2MethodName(m)+",  signal window")
    BL2Key(g,"RT",3,3,big,text)
    return ""
End

Function/S BL2PlotTotals(String g,DFREF v,Variable m,Variable big)
    DFREF res=BL2Results()
    BL2Rates(m)
    Wave rate=res:$("rates_"+BL2Tag(m))
    Variable n=DimSize(rate,0),direct=BL2Get("CountBy")
    String name=SelectString(direct,"protons_poisson","protons_direct")
    Make/O/D/N=(n) v:TotalLength/WAVE=x1=rate[p][%length_cm],v:TotalProtons/WAVE=y1=rate[p][%$name],v:TotalProtonsSD/WAVE=e1=rate[p][%$(name+"_sd")],v:TotalNeutrons/WAVE=y2=rate[p][%neutrons]/1e6,v:TotalNeutronsSD/WAVE=e2=rate[p][%neutrons_sd]/1e6
    if(numtype(WaveMax(x1))!=0)
        return "Enter the number of electrodes of each series first."
    endif
    BL2Points(g,y1,x1,e1,"protons",BL2Tag(m),19,5)
    Variable a,b,c
    BL2Rgb("orange",a,b,c)
    AppendToGraph/W=$g/R y2/TN=neutrons vs x1
    ModifyGraph/W=$g mode(neutrons)=3,marker(neutrons)=16,msize(neutrons)=4.5,rgb(neutrons)=(a,b,c)
    ErrorBars/W=$g/T=1/L=1.2 neutrons Y,wave=(e2,e2)
    SetAxis/W=$g left 0,WaveMax(y1)*1.35
    if(numtype(WaveMax(y2))==0)
        SetAxis/W=$g right 0,WaveMax(y2)*1.25
    endif
    SetAxis/W=$g/A/N=2 bottom
    BL2AxisText(g,"bottom","Trap length (cm)")
    BL2AxisText(g,"left","Protons in the series")
    BL2AxisText(g,"right","Alphas + tritons in the series (millions)")
    BL2Frame(g,big,"Protons and neutrons of each series",BL2MethodName(m)+SelectString(direct,",  Poisson counting",",  direct counting"))
    ModifyGraph/W=$g mirror(left)=0,mirror(right)=0
    BL2Key(g,"LT",2,3,big,"\\s(protons) Protons\r\\s(neutrons) Alphas + tritons")
    return ""
End

Function BL2Get(String name)
    Wave Set=root:BL2:Set
    return Set[%$name]
End

// Lifetime

Function/S BL2PlotLife(String g,DFREF v,Variable m,Variable big)
    DFREF res=BL2Results()
    Wave Set=root:BL2:Set
    Variable direct=Set[%CountBy],i,k=0,n,bad
    BL2Rates(m)
    Make/FREE/D/N=1 life
    bad=BL2FitLife(m,direct,-1,life)
    Wave rate=res:$("rates_"+BL2Tag(m))
    n=DimSize(rate,0)
    String name=SelectString(direct,"ratio_poisson","ratio_direct"),text,more,axisText="Protons per second / alphas + tritons per second (10\\S−3\\M)"
    Make/O/D/N=(n) v:FitLength/WAVE=x1=rate[p][%length_cm],v:FitRatio/WAVE=y1=(rate[p][%use] && rate[p][%$(name+"_sd")]>0) ? 1000*rate[p][%$name] : NaN,v:FitRatioSD/WAVE=e1=1000*rate[p][%$(name+"_sd")]
    if(bad==-1)
        if(numtype(WaveMax(y1)+WaveMax(x1))!=0)
            return "The fit needs the electrodes, the trapping time and both kinds of files."
        endif
        return "The fit needs at least two different trap lengths."
    endif
    Variable low=WaveMin(x1),high=WaveMax(x1),room=0.08*(high-low)
    Make/O/D/N=50 v:FitX/WAVE=fx=low-room+p*(high-low+2*room)/49
    Make/O/D/N=50 v:FitY/WAVE=fy=1000*(life[0]+life[1]*fx[p]),v:FitBand/WAVE=fb=1000*BL2LineError(life,fx[p])
    Make/O/D/N=(n) v:FitPull/WAVE=pull=(y1[p]-1000*(life[0]+life[1]*x1[p])),v:FitZero/WAVE=zero0=0
    BL2Curve(g,fy,fx,"fitted","red",2,0)
    ErrorBars/W=$g fitted SHADE={0,2,(55255,6425,7196,14000),(0,0,0)},wave=(fb,fb)
    BL2Points(g,y1,x1,e1,"series",BL2Tag(m),19,5)
    AppendToGraph/W=$g/L=lower pull/TN=pull vs x1
    Variable a,b,c
    BL2Rgb(BL2Tag(m),a,b,c)
    ModifyGraph/W=$g mode(pull)=3,marker(pull)=19,msize(pull)=4,rgb(pull)=(a,b,c)
    ErrorBars/W=$g/T=1/L=1.2 pull Y,wave=(e1,e1)
    ModifyGraph/W=$g axisEnab(left)={0.32,1},axisEnab(lower)={0,0.24},freePos(lower)={0,kwFraction},zero(lower)=1,lblPosMode(left)=1,lblPosMode(lower)=1
    SetAxis/W=$g bottom low-room,high+room
    SetAxis/W=$g/A/N=2 left
    SetAxis/W=$g/A/N=2/E=2 lower
    BL2AxisText(g,"bottom","Trap length (cm)")
    BL2AxisText(g,"left",axisText)
    BL2AxisText(g,"lower","Residual")
    BL2Frame(g,big,"Neutron lifetime from the rate ratio",BL2MethodName(m)+SelectString(direct,",  Poisson counting",",  direct counting"))
    ModifyGraph/W=$g lowTrip(lower)=0.001
    BL2Boxes(g,"0,0,1,0.68;0,0.76,1,1;")
    if(bad==0)
        sprintf text,"\\f01τ = %.1f ± %.1f s\\f00\rCounting %.1f s,  monitor %.1f s%s\r",life[%lifetime],life[%lifetime_sd],life[%counting_sd],life[%monitor_sd],BL2MoreErrors(life)
        if(life[%corrected]!=life[%lifetime] || life[%systematic_sd]!=life[%monitor_sd])
            sprintf more,"With corrections %.1f ± %.1f s\r",life[%corrected],life[%corrected_sd]
            text+=more
        endif
    else
        text="The rate ratio does not rise with trap length\r"
    endif
    text+=BL2ChiText(life[%chi2],life[%dof])
    BL2Note(g,"LT",3,3,big,text)
    BL2Key(g,"RB",3,36,big,"\\s(series) Series ± 1 σ\r\\s(fitted) Straight line fit ± 1 σ")
    return ""
End

Function/S BL2PlotByRun(String g,DFREF v,Variable series,Variable m,Variable big)
    DFREF sd=BL2Folder(series)
    BL2Rates(m)
    Wave rate=sd:$("ratio_"+BL2Tag(m)),Set=root:BL2:Set
    Variable direct=Set[%CountBy],n=DimSize(rate,0),average,averageSD,chi2,used
    String name=SelectString(direct,"ratio_poisson","ratio_direct")
    Make/O/D/N=(n) v:RunNumber/WAVE=x1=rate[p][%run],v:RunRatio/WAVE=y1=1000*rate[p][%$name],v:RunRatioSD/WAVE=e1=1000*rate[p][%$(name+"_sd")]
    average=BL2WeightedMean(y1,e1,averageSD,chi2)
    if(numtype(average)!=0)
        return "Enter the trapping time of this series first."
    endif
    WaveStats/Q y1
    used=V_npnts
    BL2Points(g,y1,x1,e1,"runs",BL2Tag(m),19,3)
    BL2Level(g,average,"red",0,1.8)
    SetAxis/W=$g/A/N=2 bottom
    BL2Room(g,"left",y1,e1,0.22)
    BL2AxisText(g,"bottom","Run number")
    BL2AxisText(g,"left","Proton rate / alpha + triton rate (10\\S−3\\M)")
    BL2Frame(g,big,"Rate ratio of each run",BL2Subtitle(series,m)+SelectString(direct,",  Poisson counting",",  direct counting"))
    BL2Note(g,"RT",2,3,big,"Average "+BL2PM(average,averageSD)+"\r"+BL2ChiText(chi2,used-1))
    return ""
End

Function/S BL2PlotLives(String g,DFREF v,Variable big)
    DFREF res=BL2Results()
    Variable k=BL2AllLifetimes(),i
    Wave all=res:lifetimes
    Make/FREE/D/N=(DimSize(all,0)) good=all[p][%lifetime]
    if(k==0 || numtype(WaveMax(good))!=0)
        return "There is no lifetime yet. The fit needs two trap lengths with both kinds of files."
    endif
    Make/O/D/N=3 v:TickAt/WAVE=at=p
    Make/O/T/N=3 v:TickName/WAVE=names=StringFromList(p,"Spec amp\rmaximum;Gaussian\rfit;Trapezoid\rfilter;")
    Make/O/D/N=(k) v:LifeAt/WAVE=x1=all[p][%direct]==0 ? all[p][%method]-0.09 : NaN,v:LifeAt2/WAVE=x2=all[p][%direct]==1 ? all[p][%method]+0.09 : NaN,v:Lives/WAVE=y1=all[p][%lifetime],v:LivesSD/WAVE=e1=all[p][%lifetime_sd]
    BL2Points(g,y1,x1,e1,"timing","blue",19,5)
    BL2Points(g,y1,x2,e1,"direct","orange",16,5)
    SetAxis/W=$g bottom -0.6,2.6
    BL2Room(g,"left",y1,e1,0.3)
    BL2AxisText(g,"left","Neutron lifetime (s)")
    BL2Frame(g,big,"Lifetime with each method","The points use the same data, so they move together")
    ModifyGraph/W=$g userticks(bottom)={at,names}
    BL2Key(g,"RT",3,4,big,"\\s(timing) Poisson counting, timing spectrum\r\\s(direct) Direct counting, energy spectrum")
    return ""
End

// How much the lifetime moves when one choice is changed. The band is the counting error.
Function/S BL2PlotChoices(String g,DFREF v,Variable m,Variable big)
    DFREF res=BL2Results()
    Wave Set=root:BL2:Set
    Variable n=BL2LifeChoices(),i,a,b,c,far
    Wave out=res:choices
    Wave/T name=res:choice_name
    Make/FREE/D/N=1 life
    if(n<2 || BL2FitLife(m,Set[%CountBy],-1,life)!=0)
        return "There is no lifetime yet. The fit needs two trap lengths with both kinds of files."
    endif
    Make/O/D/N=(n) v:ChoiceAt/WAVE=y1=p,v:ChoiceChange/WAVE=x1=out[p][%change]
    Duplicate/O/T name,v:ChoiceName/WAVE=names
    AppendToGraph/W=$g y1/TN=changes vs x1
    BL2Rgb(BL2Tag(m),a,b,c)
    ModifyGraph/W=$g mode(changes)=3,marker(changes)=19,msize(changes)=5,rgb(changes)=(a,b,c)
    Make/FREE/D/N=(n) reach=abs(x1[p])
    far=1.25*max(WaveMax(reach),life[%counting_sd])
    BL2Shade(g,-life[%counting_sd],life[%counting_sd],23130,53970,30840,12000,"")
    BL2Mark(g,0,"gray",2)
    SetAxis/W=$g bottom -far,far
    SetAxis/W=$g left n-0.4,-0.6
    // The value next to each point
    String text
    SetDrawLayer/W=$g UserFront
    for(i=0;i<n;i+=1)
        sprintf text,"%.1f s",out[i][%lifetime]
        SetDrawEnv/W=$g xcoord=prel,ycoord=left,textxjust=2,textyjust=1,fsize=(big ? 13 : 11),textrgb=(20000,23000,28000)
        DrawText/W=$g 0.99,i,text
    endfor
    BL2AxisText(g,"bottom","Change of the lifetime (s),  green is the counting error")
    BL2Frame(g,big,"The lifetime with one choice changed at a time",BL2MethodName(m)+SelectString(Set[%CountBy],",  Poisson counting",",  direct counting")+",  corrections: "+BL2CorrectionText())
    ModifyGraph/W=$g userticks(left)={y1,names}
    BL2Boxes(g,"0,0,1,1;")
    return ""
End

Function/S BL2PlotLeaveOne(String g,DFREF v,Variable m,Variable big)
    DFREF res=BL2Results()
    Wave Set=root:BL2:Set
    Variable direct=Set[%CountBy],k=BL2LeaveOne(m,direct)
    Wave table=res:leave_one
    Make/FREE/D/N=1 life
    if(k<2 || BL2FitLife(m,direct,-1,life)!=0)
        return "This test needs three or more series with different trap lengths."
    endif
    Make/O/D/N=(k) v:LeftAt/WAVE=x1=p,v:LeftLife/WAVE=y1=table[p][%lifetime],v:LeftLifeSD/WAVE=e1=table[p][%lifetime_sd]
    Make/O/T/N=(k) v:LeftName/WAVE=names=num2istr(table[p][%series])
    BL2Points(g,y1,x1,e1,"left_out",BL2Tag(m),19,5)
    SetDrawLayer/W=$g UserBack
    SetDrawEnv/W=$g xcoord=prel,ycoord=left,fillfgc=(55255,6425,7196,9000),linethick=0
    DrawRect/W=$g 0,life[%lifetime]+life[%counting_sd],1,life[%lifetime]-life[%counting_sd]
    BL2Level(g,life[%lifetime],"red",0,1.8)
    SetAxis/W=$g bottom -0.6,k-0.4
    SetAxis/W=$g/A/N=2 left
    BL2AxisText(g,"bottom","Series that is left out")
    BL2AxisText(g,"left","Neutron lifetime (s)")
    BL2Frame(g,big,"Lifetime without one of the series",BL2MethodName(m)+",  the band is the fit of all series")
    ModifyGraph/W=$g userticks(bottom)={x1,names}
    return ""
End

Function/S BL2PlotTest(String g,DFREF v,Variable m,Variable big)
    DFREF res=BL2Results()
    Wave Set=root:BL2:Set
    Wave/T words=root:BL2:SetText
    BL2Rates(m)
    Wave rate=res:$("rates_"+BL2Tag(m))
    Variable n=DimSize(rate,0),direct=Set[%CountBy],k
    String fromX=StringFromList(Set[%TestX],"setting;length_cm;series;trap_ms;"),labelX=StringFromList(Set[%TestX],words[%TestName]+";Trap length (cm);Series number;Trapping time (ms);")
    String name=StringFromList(Set[%TestY],SelectString(direct,"ratio_poisson","ratio_direct")+";"+SelectString(direct,"protons_poisson","protons_direct")+";neutrons;peak;")
    String labelY=StringFromList(Set[%TestY],"Rate ratio (10\\S−3\\M);Protons for one opening;Alphas + tritons for one opening;Single-proton peak ("+BL2EnergyShort()+");")
    Make/O/D/N=(n) v:TestAt/WAVE=x1=rate[p][%use] ? rate[p][%$fromX] : NaN,v:TestValue/WAVE=y1=rate[p][%$name],v:TestValueSD/WAVE=e1=rate[p][%$(name+"_sd")]
    if(Set[%TestY]==0)
        y1*=1000
        e1*=1000
    elseif(Set[%TestY]<3)
        y1/=rate[p][%openings]
        e1/=rate[p][%openings]
    else
        y1*=BL2EnergyScale(m)
        e1*=BL2EnergyScale(m)
    endif
    Extract/FREE x1,good,numtype(x1[p]+y1[p]+e1[p])==0
    k=numpnts(good)
    if(k==0)
        return "Enter the setting of each series on the Trap page first."
    endif
    BL2Points(g,y1,x1,e1,"series",BL2Tag(m),19,5)
    Make/FREE/D/N=8 line=NaN
    String text="A line needs two different settings"
    if(BL2Line(x1,y1,e1,line)==0)
        Variable low=WaveMin(good),high=WaveMax(good)
        Make/O/D/N=50 v:TestX0/WAVE=fx=low+p*(high-low)/49
        Make/O/D/N=50 v:TestLine/WAVE=fy=line[0]+line[1]*fx[p],v:TestBand/WAVE=fb=BL2LineError(line,fx[p])
        BL2Curve(g,fy,fx,"fitted","red",2,0)
        ErrorBars/W=$g fitted SHADE={0,2,(55255,6425,7196,14000),(0,0,0)},wave=(fb,fb)
        sprintf text,"Slope %s,  %.1f σ from zero\r",BL2PM(line[1],line[3]),abs(line[1]/line[3])
        text+=BL2ChiText(line[5],line[6])
    endif
    SetAxis/W=$g/A/N=2 left
    SetAxis/W=$g/A/N=2 bottom
    BL2AxisText(g,"bottom",labelX)
    BL2AxisText(g,"left",labelY)
    BL2Frame(g,big,"Systematic test",BL2MethodName(m)+",  one point for each series")
    BL2Note(g,"LT",3,3,big,text)
    return ""
End

// Deep count

// Horizontal bars with their names on the left. Every bar is a thick line, so its color and
// width can be changed like any other trace.
Function BL2Bars(String g,DFREF v,Wave value,Wave/T name,String color,Variable logarithmic,Variable big)
    // The lines of a trace can be 10 points wide at most, so the bars are rectangles. The
    // trace itself stays hidden and only makes the axes.
    Variable n=numpnts(value),i,a,b,c,start=logarithmic ? 0.7 : 0
    Make/O/D/N=(3*n) v:BarX/WAVE=x1=mod(p,3)==2 ? NaN : (mod(p,3)==0 ? start : max(value[floor(p/3)],start)),v:BarY/WAVE=y1=mod(p,3)==2 ? NaN : floor(p/3)
    Make/O/D/N=(n) v:BarAt/WAVE=at=p
    Duplicate/O/T name,v:BarName/WAVE=names
    AppendToGraph/W=$g y1/TN=bars vs x1
    BL2Rgb(color,a,b,c)
    ModifyGraph/W=$g rgb(bars)=(a,b,c),lsize(bars)=0
    Variable high=max(WaveMax(value),1)
    if(logarithmic)
        ModifyGraph/W=$g log(bottom)=1
        SetAxis/W=$g bottom 0.7,high*30
    else
        SetAxis/W=$g bottom 0,high*1.3
    endif
    SetAxis/W=$g left n-0.4,-0.6
    SetDrawLayer/W=$g UserBack
    for(i=0;i<n;i+=1)
        if(value[i]>start)
            if(cmpstr(color,"place")==0)
                BL2Rgb(BL2PlaceColor(name[i]),a,b,c)
            endif
            SetDrawEnv/W=$g xcoord=bottom,ycoord=left,fillfgc=(a,b,c),linethick=0
            DrawRect/W=$g start,i-0.33,value[i],i+0.33
        endif
    endfor
    SetDrawLayer/W=$g UserFront
    String text
    for(i=0;i<n;i+=1)
        text="  "+BL2Big(value[i])
        SetDrawEnv/W=$g xcoord=bottom,ycoord=left,textxjust=0,textyjust=1,fname="Arial",fsize=(big ? 12 : 11),textrgb=(4400,6200,10000)
        DrawText/W=$g max(value[i],start),i,text
    endfor
    return 0
End

// Counted protons, records that need a look, background and the rest.
Function/S BL2PlaceColor(String place)
    if(GrepString(place,"^[1-8] proton"))
        return "blue"
    elseif(GrepString(place,"^Signal window"))
        return "orange"
    elseif(GrepString(place,"^Background"))
        return "green"
    elseif(GrepString(place,"^(All|Trap)"))
        return "gray"
    endif
    return "purple"
End

Function/S BL2PlotAudit(String g,DFREF v,Variable series,Variable m,Variable big)
    DFREF res=BL2Results()
    Variable left=BL2Audit(series,m),n,i,k=0
    Wave/T name=res:audit_name
    Wave count=res:audit_records
    n=numpnts(count)
    // Only the classes that hold something, and the first four bands.
    Make/FREE/D/N=(n) value=NaN
    Make/FREE/T/N=(n) words=""
    for(i=0;i<n;i+=1)
        if(i<4 || count[i]>0)
            value[k]=count[i]
            words[k]=name[i]
            k+=1
        endif
    endfor
    Redimension/N=(k) value,words
    BL2Bars(g,v,value,words,"place",1,big)
    BL2AxisText(g,"bottom","Records")
    BL2Frame(g,big,"Where every record goes",BL2Subtitle(series,m)+SelectString(left==0,",  WARNING, "+num2str(left)+" records are missing",",  the rows add up to all records"))
    Wave at=v:BarAt
    Wave/T names=v:BarName
    ModifyGraph/W=$g userticks(left)={at,names}
    BL2Boxes(g,"0,0,1,1;")
    return ""
End

Function/S BL2PlotVariants(String g,DFREF v,Variable series,Variable m,Variable big)
    DFREF res=BL2Results()
    Wave Set=root:BL2:Set
    Variable n=BL2Variants(series,m),direct=Set[%CountBy]
    Wave out=res:variants
    Wave/T name=res:variant_name
    if(n<2 || numtype(out[0][2*direct])!=0)
        return "There is no count to compare."
    endif
    Make/O/D/N=(n) v:VariantAt/WAVE=y1=p,v:VariantChange/WAVE=x1=100*out[p][4+2*direct]/out[0][2*direct],v:VariantSD/WAVE=e1=100*out[p][5+2*direct]/out[0][2*direct]
    Duplicate/O/T name,v:VariantName/WAVE=names
    AppendToGraph/W=$g y1/TN=changes vs x1
    Variable a,b,c,statistic=100*out[0][1+2*direct]/out[0][2*direct],far
    BL2Rgb(BL2Tag(m),a,b,c)
    ModifyGraph/W=$g mode(changes)=3,marker(changes)=19,msize(changes)=4.5,rgb(changes)=(a,b,c)
    ErrorBars/W=$g/T=1/L=1.5 changes X,wave=(e1,e1)
    Make/FREE/D/N=(n) reach=abs(x1[p])+e1[p]
    far=max(WaveMax(reach),1.2*statistic)*1.15
    BL2Shade(g,-statistic,statistic,23130,53970,30840,12000,"")
    BL2Mark(g,0,"gray",2)
    SetAxis/W=$g bottom -far,far
    SetAxis/W=$g left n-0.4,-0.6
    BL2AxisText(g,"bottom","Change of the proton count (%),  green is the counting error")
    BL2Frame(g,big,"The count with one choice changed at a time",BL2Subtitle(series,m)+SelectString(direct,",  Poisson counting",",  direct counting"))
    ModifyGraph/W=$g userticks(left)={y1,names}
    BL2Boxes(g,"0,0,1,1;")
    return ""
End

Function/S BL2PlotScan1D(String g,DFREF v,Variable series,Variable m,String what,Variable big)
    Wave Set=root:BL2:Set
    Variable n=BL2Scan1D(v,series,m,what),direct=Set[%CountBy],now,scale=BL2EnergyScale(m)
    if(n<2)
        return "The scan has no window that fits into the waveform."
    endif
    Wave at=v:scanAt,y1=v:scanPoisson,e1=v:scanPoissonSD,y2=v:scanDirect,e2=v:scanDirectSD,u1=v:scanChange,u2=v:scanChangeSD
    String labelX,title
    strswitch(what)
        case "end":
            at=BL2TimeValue(at[p])
            now=BL2TimeValue(BL2Of("SigB",m))
            labelX="End of the signal window ("+BL2TimeShort()+")"
            title="Protons against the end of the signal window"
            break
        case "start":
            at=BL2TimeValue(at[p])
            now=BL2TimeValue(BL2Of("SigA",m))
            labelX="Start of the signal window ("+BL2TimeShort()+")"
            title="Protons against the start of the signal window"
            break
        default:
            at*=scale
            now=BL2Of("Cut",m)==0 ? 0 : BL2Of("CutLow",m)*scale
            labelX="Lowest energy ("+BL2EnergyShort()+")"
            title="Protons against the lowest energy"
    endswitch
    BL2Points(g,y1,at,e1,"timing","blue",19,4)
    BL2Points(g,y2,at,e2,"direct","orange",16,4)
    AppendToGraph/W=$g/L=lower u1/TN=change vs at
    ModifyGraph/W=$g mode(change)=4,marker(change)=19,msize(change)=3,rgb(change)=(4626,14649,46517)
    ErrorBars/W=$g/T=1/L=1 change Y,wave=(u2,u2)
    ModifyGraph/W=$g axisEnab(left)={0.4,1},axisEnab(lower)={0,0.32},freePos(lower)={0,kwFraction},zero(lower)=1,lblPosMode(left)=1,lblPosMode(lower)=1
    SetAxis/W=$g/A/N=2 left
    SetAxis/W=$g/A/N=2 lower
    SetAxis/W=$g/A/N=2 bottom
    BL2Mark(g,now,"red",3)
    BL2AxisText(g,"bottom",labelX)
    BL2AxisText(g,"left","Protons in the series")
    BL2AxisText(g,"lower","Change (%)")
    BL2Frame(g,big,title,BL2Subtitle(series,m)+",  the dashed line is the present choice")
    BL2Boxes(g,"0,0,1,0.6;0,0.68,1,1;")
    BL2Key(g,StringFromList(cmpstr(what,"end")==0,"LB;RB;"),3,43,big,"\\s(timing) Poisson counting, timing spectrum\r\\s(direct) Direct counting, energy spectrum")
    return ""
End

Function/S BL2PlotAgreement(String g,DFREF v,Variable series,Variable big)
    Wave Set=root:BL2:Set
    Variable m=Set[%Method],other=BL2OtherMethod(m),same=BL2Agreement(v,series,m,other),i,j
    Wave table=v:agreement
    Duplicate/O table,v:AgreementMap/WAVE=image
    image=table[p][q]>0 ? table[p][q] : NaN
    Make/O/D/N=5 v:TickAt/WAVE=at=p
    Make/O/T/N=5 v:TickName/WAVE=names=StringFromList(p,"none;1;2;3;4 or more;")
    BL2Image(g,image,WaveMax(table),big,"Records in the signal window")
    for(i=0;i<5;i+=1)
        for(j=0;j<5;j+=1)
            if(table[i][j]>0)
                SetDrawEnv/W=$g xcoord=bottom,ycoord=left,textxjust=1,textyjust=1,fname="Arial",fsize=13,fstyle=1,textrgb=(4400,6200,10000)
                if(table[i][j]>0.05*WaveMax(table))
                    SetDrawEnv/W=$g xcoord=bottom,ycoord=left,textxjust=1,textyjust=1,fname="Arial",fsize=13,fstyle=1,textrgb=(65535,65535,65535)
                endif
                DrawText/W=$g i,j,BL2Big(table[i][j])
            endif
        endfor
    endfor
    SetAxis/W=$g bottom -0.5,4.5
    SetAxis/W=$g left -0.5,4.5
    BL2AxisText(g,"bottom","Protons from the "+BL2MethodWord(m))
    BL2AxisText(g,"left","Protons from the "+BL2MethodWord(other))
    String text
    sprintf text,"%s,  the two methods agree for %.2f %% of the records",BL2SeriesName(series),same
    BL2Frame(g,big,"Protons seen by two methods",text)
    ModifyGraph/W=$g userticks(bottom)={at,names},userticks(left)={at,names}
    return ""
End

Function/S BL2PlotOutside(String g,DFREF v,Variable series,Variable m,Variable big)
    DFREF sd=BL2Folder(series)
    Wave Set=root:BL2:Set
    String mt=BL2Tag(m),text,more
    Wave e=sd:$(mt+"_energy"),win=sd:$(mt+"_window"),ei=sd:event_index,rc=sd:run_counted,edges=sd:$("edges_"+mt)
    Variable scale=BL2EnergyScale(m),limitX=BL2FromKeV(Set[%EnergyWide],m),width=limitX/100
    Extract/FREE e,early,win[p]==2 && rc[ei[p]]
    Extract/FREE e,later,(win[p]==-1 || win[p]==3) && rc[ei[p]]
    early*=scale
    later*=scale
    Variable top=BL2Hist(v,"EarlyCounts",early,0,width,100,0),top2=BL2Hist(v,"LaterCounts",later,0,width,100,0)
    Wave h1=v:EarlyCounts,h2=v:LaterCounts
    // Both windows on the length of the background window.
    Variable ratio=(BL2Of("BkgB",m)-BL2Of("BkgA",m))/max(1,min(BL2Of("PreB",m),BL2Of("SigA",m))-BL2Of("PreA",m))
    h1*=ratio
    if(Set[%LogCounts])
        h1=max(h1[p],0.1)
        h2=max(h2[p],0.1)
    endif
    BL2Steps(g,h1,"before","purple",0.2,1.6,0)
    BL2Steps(g,h2,"after","green",0.2,1.6,0)
    BL2CountAxis(g,max(top*ratio,top2),1.3)
    SetAxis/W=$g bottom 0,limitX
    if(numpnts(edges)>1)
        BL2Mark(g,edges[0]*scale,"gray",2)
        BL2Mark(g,min(limitX,edges[numpnts(edges)-1]*scale),"gray",2)
    endif
    BL2AxisText(g,"bottom",BL2EnergyLabel())
    sprintf text,"Counts per %.4g %s",width,BL2EnergyShort()
    BL2AxisText(g,"left",text)
    BL2Frame(g,big,"Pulses outside of the arrival peak",BL2Subtitle(series,m)+",  decays in flight, noise and high-energy particles")
    Make/FREE/D/N=1 rate
    BL2OutsideRates(series,m,rate)
    text="Per second of trapping time"
    text+="\rProton-like, before the signal   "+BL2PM(rate[%early_like],rate[%early_like_sd])
    text+="\rProton-like, after the signal   "+BL2PM(rate[%later_like],rate[%later_like_sd])
    text+="\rEnd of the digitizer range   "+BL2PM(rate[%rail],rate[%rail_sd])
    BL2Note(g,"RT",2,3,big,text)
    BL2Key(g,"RT",2,26,big,"\\s(before) Before the signal window, scaled\r\\s(after) Background window")
    return ""
End


// Pressures, high voltage and cryogen levels from the _4 files of the runs. Each record has
// a Unix time and ten readings, 84 bytes in total.
Function/S BL2PlotSlow(String g,DFREF v,Variable series,Variable big)
    DFREF sd=BL2Folder(series)
    Wave/T fp=sd:run_proton_file,fn=sd:run_neutron_file
    Variable i,j,k,n=0,ref,rows,seconds,value
    String path,axis,name
    Make/O/D/N=(0,11) v:SlowReadings/WAVE=w
    for(i=0;i<numpnts(fp);i+=1)
        path=SelectString(strlen(fn[i])>0,fp[i],fn[i])
        path=ReplaceString(".dat",path,"")
        path=path[0,strsearch(path,"_",strlen(path)-1,1)]+"4.dat"
        GetFileFolderInfo/Q/Z path
        if(V_flag!=0)
            continue
        endif
        rows=floor(V_logEOF/84)
        ref=BL2OpenData(path,rows*84)
        if(ref<0)
            continue
        endif
        // One empty row between two files, so no line joins them.
        Redimension/N=(n+rows+(n>0),-1) w
        if(n>0)
            w[n][]=NaN
            n+=1
        endif
        for(j=0;j<rows;j+=1)
            FBinRead/B=3/F=3 ref,seconds
            w[n][0]=seconds
            for(k=1;k<11;k+=1)
                FBinRead/B=3/F=5 ref,value
                w[n][k]=value
            endfor
            n+=1
        endfor
        Close ref
    endfor
    if(n<2)
        return "There are no _4 files next to the files of this series."
    endif
    Variable first=w[0][0]
    Make/O/D/N=(n) v:SlowHours/WAVE=hours=(w[p][0]-first)/3600
    // Two columns with five readings each.
    for(k=0;k<10;k+=1)
        axis="V"+num2istr(k)
        name="reading"+num2istr(k+1)
        String below=SelectString(k<5,"bottomB","bottomA")
        Make/O/D/N=(n) v:$name/WAVE=y1=w[p][k+1]
        AppendToGraph/W=$g/L=$axis/B=$below y1/TN=$name vs hours
        Variable a,b,c,at=0.2*(4-mod(k,5)),side=k<5 ? 0 : 0.56
        BL2Rgb(StringFromList(mod(k,5),"blue;red;green;orange;purple;"),a,b,c)
        ModifyGraph/W=$g rgb($name)=(a,b,c),lsize($name)=1.6
        ModifyGraph/W=$g axisEnab($axis)={at,at+0.15},axisEnab($below)={side,side+0.44}
        ModifyGraph/W=$g freePos($axis)={side,kwFraction},freePos($below)={0,kwFraction},lblPosMode($axis)=1,lblPosMode($below)=1
        SetAxis/W=$g/A/N=2 $axis
        Label/W=$g $axis,"\\F'Arial'\\Z10"+num2istr(k+1)
    endfor
    BL2Frame(g,big,"System readings during the runs",BL2SeriesName(series)+",  the ten readings of the _4 files")
    ModifyGraph/W=$g fSize=10,mirror=1
    Label/W=$g bottomA "\\F'Arial'Hours after the first reading"
    Label/W=$g bottomB "\\F'Arial'Hours after the first reading"
    return ""
End
// The panel

StrConstant BL2Pages="Files;Waveforms;Protons;Neutrons;Trap and series;Lifetime;Deep count;Tables and saving;"
StrConstant BL2PageHints="Choose a folder with .dat files, open the example data, or make new data.~The plot shows one event with the settings of this page. Extract again uses them for all events.~Every change counts again at once. A box in the plot of a new graph, with a click inside it, also sets the windows, the cut or a band.~Take the check mark away to leave a run out. A ratio away from one points to a threshold or noise problem.~The lifetime needs the central electrodes and the trapping time (ms) of each series. Length is in cm, and 0 brings back the one from the trap.~The slope of the line gives the lifetime. A correction counts when its check mark is on.~Every record of the files has one place in this list, so nothing gets lost.~Every column of the tables is also a wave. Save the whole analysis keeps everything in one folder."
StrConstant BL2Fixed="series0;method0;count0;energy0;time0;names0;size0;tab0;tab1;tab2;tab3;tab4;tab5;tab6;tab7;plot0;before0;after0;graph0;colors0;footer;brand;brand2;cardA;cardB;cardC;cardD;cardA2;cardB2;cardC2;cardD2;cardA3;cardB3;cardC3;cardD3;cap1;cap2;cap3;cap4;"

// Every menu entry and button comes through here. The data folder of the user is put back
// even when something goes wrong.
Function BL2Do(String what)
    DFREF old=GetDataFolderDFR()
    Variable result=0,code
    String reason
    try
        BL2Setup()
        SetDataFolder root:BL2
        result=BL2Command(what)
        AbortOnRTE
        BL2ProgressClose()
        BL2PanelAfter(what,result)
        AbortOnRTE
    catch
        code=GetRTError(0)
        reason=GetErrMessage(code,3)
        code=GetRTError(1)
        BL2ProgressClose()
        if(WinType("BL2Panel"))
            SetActiveSubwindow BL2Panel
        endif
        if(code)
            Print "BL2, ",what,": ",reason
            BL2Fail("This step stopped with a message from Igor:\r"+reason+"\rThe history window has it too.")
        endif
        result=-1
    endtry
    if(DataFolderRefStatus(old)!=0)
        SetDataFolder old
    endif
    return result
End

// Igor calls this after it has compiled the procedures. The panel opens by itself once in an
// experiment. When it was closed on purpose, a later compile leaves it closed.
static Function AfterCompiledHook()
    if(!exists("root:BL2:panelShown"))
        Execute/P/Q/Z "BL2FirstPanel()"
    endif
    return 0
End

Function BL2FirstPanel()
    if(exists("root:BL2:panelShown") || WinType("BL2Panel"))
        return 0
    endif
    return BL2Do("open")
End

// A command from the menu asks and works first. Then the panel shows what came out of it.
Function BL2PanelAfter(String what,Variable result)
    Wave no=root:BL2:SerNo
    Variable loaded=result==0 && WhichListItem(what,"example;make;download;openAll;")>=0
    // Without data the Files page is the place to begin.
    Variable begin=numpnts(no)==0 && WhichListItem(what,"custom;tools;report;surface;saveAll;savePlots;removeSeries;newGraph;pictures;")>=0
    if(loaded || ((begin || cmpstr(what,"panelSize")==0) && !WinType("BL2Panel")))
        DoWindow/F BL2Panel
        if(V_flag==0)
            BL2PanelOpen()
        endif
    endif
    return 0
End

Function BL2Command(String what)
    Wave Set=root:BL2:Set,no=root:BL2:SerNo
    Wave/T words=root:BL2:SetText
    Variable k
    if(GrepString(what,"^tab[0-7]$"))
        Set[%Page]=str2num(what[3])
        SVAR line=root:BL2:statusLine
        line=StringFromList(Set[%Page],BL2PageHints,"~")
        return BL2ShowPage(1)
    endif
    strswitch(what)
        case "open":
            return BL2PanelOpen()
        case "example":
            return BL2OpenExample()
        case "make":
            return BL2MakeDialog()
        case "download":
            return BL2Download()
        case "folder":
            return BL2PickFolder()
        case "files":
            return BL2PickFiles()
        case "allSeries":
        case "noSeries":
        case "allRuns":
        case "noRuns":
            return BL2CheckAll(what)
        case "read":
            return BL2ReadChosen()
        case "again":
            return BL2ReadAgain()
        case "addMethod":
            return BL2AskMethod()
        case "standard":
            return BL2StandardSettings()
        case "scan":
            if(!BL2HasMethod(2))
                return BL2Fail("The scan needs the arrival times of the trapezoid filter. Add this method on the Files page first.")
            endif
            if(BL2FilterScan(Set[%Series])==0)
                return BL2ShowPlot("filter_width")
            endif
            return -1
        case "previous":
        case "next":
            return BL2MoveEvent(cmpstr(what,"next")==0 ? 1 : -1)
        case "before0":
        case "after0":
            return BL2MovePlot(cmpstr(what,"after0")==0 ? 1 : -1)
        case "graph0":
        case "newGraph":
            return BL2NewGraph("")
        case "colors0":
            Set[%Colors]=mod(Set[%Colors]+1,5)
            return BL2Refresh()
        case "countPage":
            return BL2CountPage()
        case "names":
            return BL2NamesOpen("")
        case "names0":
            return BL2NamesOpen("page_"+num2istr(Set[%Page]))
        case "size0":
        case "panelSize":
            return BL2PanelSize()
        case "americium":
            return BL2AskAmericium()
        case "lengthTable":
        case "values":
        case "valuesUse":
        case "valuesNico":
        case "valuesV04":
        case "valuesClose":
        case "trapUse":
        case "trapStandard":
        case "trapPaste":
        case "trapNominal":
        case "trapClose":
            return BL2ValuesCommand(what)
        case "runsOn":
        case "runsFlagged":
            return BL2SwitchRuns(what)
        case "copyTime":
            return BL2CopyTime()
        case "askTrap":
            return BL2AskTrapAgain()
        case "report":
            return BL2Report()
        case "removeSeries":
            return BL2RemoveDialog()
        case "showTable":
            return BL2ShowTable()
        case "saveTable":
            return BL2SaveTableDialog()
        case "saveAll":
            return BL2SaveAllDialog()
        case "openAll":
            return BL2OpenAnalysis("")
        case "savePlots":
            return BL2SavePlotsDialog()
        case "savePlot":
            return BL2SavePlotDialog()
        case "custom":
            return BL2CustomOpen()
        case "tools":
            return BL2ToolsOpen()
        case "surface":
            return BL2Surface()
        case "checks":
            return BL2Checks()
        case "bandTable":
        case "bandAdd":
        case "bandLess":
        case "bandPeaks":
        case "bandClose":
            return BL2BandCommand(what)
        case "tour":
        case "tourBack":
        case "tourNext":
        case "tourClose":
            return BL2TourCommand(what)
        case "pictures":
            return BL2GuidePictures()
    endswitch
    return BL2Fail("There is no command "+what+".")
End

Function BL2PanelOpen()
    DoWindow/F BL2Panel
    if(V_flag)
        return BL2Refresh()
    endif
    Wave Set=root:BL2:Set
    if(!exists("root:BL2:panelShown"))
        Set[%PanelScale]=min(Set[%PanelScale],BL2ScreenScale())
    endif
    Variable/G root:BL2:panelShown=1
    NewPanel/K=1/N=BL2Panel/W=(30,40,1210,776) as "BL2   |   Proton and neutron analysis"
    DefaultGUIFont/W=BL2Panel all={"Arial",12,0},panel={"Arial",12,0}
    ModifyPanel/W=BL2Panel fixedSize=1,expand=Set[%PanelScale],cbRGB=(60500,62200,63800)
    // Header
    SetDrawLayer/W=BL2Panel ProgBack
    SetDrawEnv/W=BL2Panel fillfgc=(3600,8800,15400),linethick=0
    DrawRect/W=BL2Panel 0,0,1180,56
    SetDrawEnv/W=BL2Panel fillfgc=(4600,43000,40000),linethick=0
    DrawRect/W=BL2Panel 0,0,8,56
    TitleBox brand,win=BL2Panel,pos={22,11},frame=0,title="BL2",fSize=26,fStyle=1,fColor=(65535,65535,65535)
    TitleBox brand2,win=BL2Panel,pos={84,13},frame=0,title="Proton and\rneutron analysis",fSize=12,fColor=(47000,58500,62500)
    BL2Caption("cap1","SERIES",214)
    BL2Caption("cap2","ENERGY AND TIME FROM",462)
    BL2Caption("cap3","PROTONS COUNTED BY",650)
    BL2Caption("cap4","UNITS",892)
    PopupMenu series0,win=BL2Panel,pos={212,24},size={238,20},bodyWidth=238,fSize=12,value=#"BL2SeriesPopup()",mode=1,proc=BL2PopupProc
    PopupMenu method0,win=BL2Panel,pos={460,24},size={178,20},bodyWidth=178,fSize=12,value=#"BL2MethodPopup()",mode=1,proc=BL2PopupProc
    PopupMenu count0,win=BL2Panel,pos={648,24},size={232,20},bodyWidth=232,fSize=12,value=#"\"Poisson counting, timing spectrum;Direct counting, energy spectrum;\"",mode=Set[%CountBy]+1,proc=BL2PopupProc
    PopupMenu energy0,win=BL2Panel,pos={890,24},size={76,20},bodyWidth=76,fSize=12,value=#"\"keV;a.u.;V;\"",mode=Set[%EnergyUnit]+1,proc=BL2PopupProc
    PopupMenu time0,win=BL2Panel,pos={974,24},size={92,20},bodyWidth=92,fSize=12,value=#"\"µs;bins;samples;\"",mode=Set[%TimeUnit]+1,proc=BL2PopupProc
    Button names0,win=BL2Panel,pos={1078,5},size={88,22},title="Names...",fSize=12,proc=BL2ButtonProc
    Button size0,win=BL2Panel,pos={1078,30},size={88,22},title="Size...",fSize=12,proc=BL2ButtonProc
    // One tab for each step
    Variable i
    for(i=0;i<8;i+=1)
        Button $("tab"+num2istr(i)),win=BL2Panel,pos={12+i*145,64},size={141,28},title=num2istr(i+1)+"   "+StringFromList(i,BL2Pages),fSize=12,proc=BL2ButtonProc
    endfor
    // Cards for the settings, the plot and the results
    BL2Card(12,104,356,640)
    BL2Card(364,104,1168,640)
    PopupMenu plot0,win=BL2Panel,pos={418,112},size={396,20},bodyWidth=396,fSize=13,value=#"BL2PlotPopup()",mode=1,proc=BL2PopupProc
    Button before0,win=BL2Panel,pos={374,110},size={38,25},title="<",fSize=14,fStyle=1,proc=BL2ButtonProc
    Button after0,win=BL2Panel,pos={820,110},size={38,25},title=">",fSize=14,fStyle=1,proc=BL2ButtonProc
    Button colors0,win=BL2Panel,pos={872,110},size={120,25},title="Map colors",fSize=12,proc=BL2ButtonProc
    Button graph0,win=BL2Panel,pos={1000,110},size={158,25},title="Open as a graph",fSize=12,fStyle=1,fColor=(5300,28600,29600),valueColor=(2200,12000,17000),proc=BL2ButtonProc
    BL2BigNumber("cardA",12,"PROTONS, POISSON COUNTING",4626,14649,46517)
    BL2BigNumber("cardB",303,"PROTONS, DIRECT COUNTING",55769,24415,514)
    BL2BigNumber("cardC",594,"NEUTRONS, ALPHAS + TRITONS",0,35466,24158)
    BL2BigNumber("cardD",885,"NEUTRON LIFETIME",50000,6425,7196)
    SetDrawLayer/W=BL2Panel ProgBack
    SetDrawEnv/W=BL2Panel fillfgc=(55000,58800,61000),linethick=0
    DrawRect/W=BL2Panel 0,712,1180,736
    TitleBox footer,win=BL2Panel,pos={16,716},frame=0,title=" ",fSize=12,fColor=(3600,13000,18000)
    BL2ShowPage(1)
    return 0
End

// The size at which the whole panel fits on the screen, at most 1.
Function BL2ScreenScale()
    // The text ends with RECT=left,top,right,bottom.
    String text=StringByKey("SCREEN1",IgorInfo(0))
    text=text[strsearch(text,"RECT=",0)+5,Inf]
    Variable wide=str2num(StringFromList(2,text,","))-str2num(StringFromList(0,text,","))
    Variable high=str2num(StringFromList(3,text,","))-str2num(StringFromList(1,text,","))
    if(!(wide>0 && high>0))
        return 1
    endif
    // Windows draws panels larger when its screen has more than 96 dots in an inch.
    Variable unit=SelectNumber(BL2OnWindows(),1,max(1,ScreenResolution/96))
    return limit(floor(20*min((wide-30)/1180,(high-75)/736)/unit)/20,0.6,1)
End

Function BL2Caption(String name,String text,Variable x0)
    TitleBox $name,win=BL2Panel,pos={x0,7},frame=0,title=text,fSize=9,fStyle=1,fColor=(33000,48000,54000)
    return 0
End

Function BL2Card(Variable x0,Variable y0,Variable x1,Variable y1)
    SetDrawLayer/W=BL2Panel ProgBack
    SetDrawEnv/W=BL2Panel fillfgc=(65535,65535,65535),linefgc=(53000,56500,59500),linethick=1,rounding=12
    DrawRRect/W=BL2Panel x0,y0,x1,y1
    return 0
End

// A white card with a colored edge, a small title and one large number.
Function BL2BigNumber(String name,Variable x0,String text,Variable red,Variable green,Variable blue)
    Variable wide=x0<800 ? 285 : 283
    BL2Card(x0,648,x0+wide,706)
    SetDrawEnv/W=BL2Panel fillfgc=(red,green,blue),linethick=0
    DrawRect/W=BL2Panel x0+1,656,x0+6,698
    TitleBox $name,win=BL2Panel,pos={x0+16,652},frame=0,title=text,fSize=9,fStyle=1,fColor=(28000,31000,36000)
    TitleBox $(name+"2"),win=BL2Panel,pos={x0+16,664},frame=0,title="-",fSize=20,fStyle=1,fColor=(red,green,blue)
    TitleBox $(name+"3"),win=BL2Panel,pos={x0+16,690},frame=0,title=" ",fSize=10,fColor=(24000,27000,32000)
    return 0
End

Function BL2PanelSize()
    Wave Set=root:BL2:Set
    Variable percent=round(100*Set[%PanelScale])
    Prompt percent,"Size of the panel in percent, from 60 to 180"
    DoPrompt "Size of the BL2 panel",percent
    if(V_flag)
        return -1
    endif
    Set[%PanelScale]=limit(percent,60,180)/100
    if(WinType("BL2Panel"))
        ModifyPanel/W=BL2Panel expand=Set[%PanelScale]
    endif
    return 0
End

// Controls that carry the name of their setting

Function BL2Num(String key,String text,Variable x0,Variable y0,Variable wide,Variable step)
    Variable now=BL2Shown(key)
    Wave Set=root:BL2:Set
    String digits="%.6g"
    if(WhichListItem(key,"CutLow;CutHigh;EnergyBin;EnergyNear;EnergyWide;")>=0)
        digits=StringFromList(Set[%EnergyUnit],"%.5g;%.5g;%.4g;")
    endif
    SetVariable $key,win=BL2Panel,pos={x0,y0},size={wide,20},title=text,fSize=12,limits={-Inf,Inf,step},value=_NUM:now,format=digits,proc=BL2NumberProc
    return 0
End

// One click on the arrows of an energy setting: this many keV, or a round number near it
Function BL2EnergyStep(Variable inKeV)
    Wave Set=root:BL2:Set
    Variable value=BL2FromKeV(inKeV,Set[%Method])
    return Set[%EnergyUnit]==0 ? inKeV : 10^round(log(value))
End

// A text setting as the panel shows it
Function/S BL2ShownText(String key)
    Wave Set=root:BL2:Set
    Wave/T words=root:BL2:SetText
    if(GrepString(key,"^Edges_"))
        return BL2BandsShown(Set[%Method])
    endif
    return words[%$key]
End

Function BL2Txt(String key,String text,Variable x0,Variable y0,Variable wide)
    String now=BL2ShownText(key)
    SetVariable $key,win=BL2Panel,pos={x0,y0},size={wide,20},title=text,fSize=12,value=_STR:now,proc=BL2NumberProc
    return 0
End

Function BL2Pop(String key,Variable x0,Variable y0,Variable wide,String list)
    String text="\""+list+"\""
    PopupMenu $key,win=BL2Panel,pos={x0,y0},size={wide,20},bodyWidth=wide,fSize=12,value=#text,mode=BL2Shown(key)+1,proc=BL2PopupProc
    return 0
End

Function BL2Check(String key,String text,Variable x0,Variable y0)
    CheckBox $key,win=BL2Panel,pos={x0,y0},title=text,fSize=12,value=BL2Shown(key),proc=BL2CheckProc
    return 0
End

Function BL2Btn(String name,String text,Variable x0,Variable y0,Variable wide,Variable strong)
    Button $name,win=BL2Panel,pos={x0,y0},size={wide,26},title=text,fSize=12,proc=BL2ButtonProc
    if(strong)
        Button $name,win=BL2Panel,fStyle=1,fColor=(5300,28600,29600),valueColor=(2200,12000,17000)
    endif
    return 0
End

// A small heading with a line under it.
Function BL2Head(String name,String text,Variable y0)
    TitleBox $name,win=BL2Panel,pos={26,y0},frame=0,title=text,fSize=12,fStyle=1,fColor=(3000,26000,27000)
    SetDrawLayer/W=BL2Panel UserBack
    SetDrawEnv/W=BL2Panel linefgc=(46000,55000,56500),linethick=1
    DrawLine/W=BL2Panel 26,y0+17,342,y0+17
    return 0
End

Function BL2Hint(String name,String text,Variable x0,Variable y0)
    TitleBox $name,win=BL2Panel,pos={x0,y0},frame=0,title=text,fSize=11,fColor=(24000,27000,32000)
    return 0
End

// The value of a setting as the panel shows it. Windows and energy limits are stored in
// samples and digitizer counts, but the panel uses the units chosen at the top.
Function BL2Shown(String key)
    Wave Set=root:BL2:Set
    Variable m=Set[%Method]
    if(WhichListItem(key,"SigA;SigB;BkgA;BkgB;PreA;PreB;")>=0)
        return BL2TimeValue(BL2Of(key,m))
    elseif(WhichListItem(key,"CutLow;CutHigh;")>=0)
        if(BL2Of("Cut",m)==0)
            // Without a cut all energies count. The typed numbers come back with the cut.
            return cmpstr(key,"CutLow")==0 ? 0 : 65536*BL2EnergyScale(m)
        endif
        return BL2Of(key,m)*BL2EnergyScale(m)
    elseif(WhichListItem(key,"EnergyBin;EnergyNear;EnergyWide;")>=0)
        return BL2FromKeV(Set[%$key],m)
    elseif(cmpstr(key,"Cut")==0)
        return BL2Of(key,m)>0
    elseif(cmpstr(key,"CutPoisson")==0)
        return BL2Of("Cut",m)==1
    elseif(WhichListItem(key,"Bands;Scale;")>=0)
        return BL2Of(key,m)
    elseif(cmpstr(key,"Value")==0)
        return 1000*BL2Factor(m)
    elseif(cmpstr(key,"Preset")==0)
        return BL2PresetNow(m)
    elseif(cmpstr(key,"Deposit")==0)
        return Set[%Density]==39.3 ? 0 : (Set[%Density]==28.55 ? 1 : (Set[%Density]==19.9 ? 2 : 3))
    elseif(cmpstr(key,"ValueFrom")==0)
        return BL2ValueSource()
    elseif(cmpstr(key,"Event")==0)
        return Set[%Event]+1
    elseif(cmpstr(key,"FitPart")==0)
        return !Set[%FitWhole]
    endif
    return Set[%$key]
End

Function/S BL2PresetList(Variable m)
    String list="Standard analysis v0.4;Selection from 2023;"
    if(m==2)
        list+="20 µs after the door opens;"
    endif
    return list+"My own windows;"
End

// Start and end of the signal and the background window of one preset. The spec amp pulse
// has its maximum about 14 µs after the preamp step, so the trapezoid times need earlier
// windows than the other two methods.
Function BL2PresetValue(Variable m,Variable preset,Variable k)
    Variable value=str2num(StringFromList(k,StringFromList(preset,"586,906,906,1226;836,1036,1116,1656;566,816,816,1066;"),","))
    return m==2 ? value-140 : value
End

Function BL2PresetNow(Variable m)
    Variable i,last=m==2 ? 3 : 2
    for(i=0;i<last;i+=1)
        if(BL2Of("SigA",m)==BL2PresetValue(m,i,0) && BL2Of("SigB",m)==BL2PresetValue(m,i,1) && BL2Of("BkgA",m)==BL2PresetValue(m,i,2) && BL2Of("BkgB",m)==BL2PresetValue(m,i,3))
            return i
        endif
    endfor
    return last
End

// Lists for the menus at the top

Function/S BL2SeriesPopup()
    Wave/Z no=root:BL2:SerNo
    if(!WaveExists(no))
        return "no series"
    endif
    if(numpnts(no)==0)
        return "no series"
    endif
    Variable i
    String list=""
    for(i=0;i<numpnts(no);i+=1)
        // The menu font of the Mac swallows a single space after a comma.
        list+=ReplaceString(", ",BL2SeriesName(no[i]),",  ")+";"
    endfor
    return list
End

Function/S BL2MethodPopup()
    Variable i
    String list=""
    for(i=0;i<3;i+=1)
        if(BL2HasMethod(i))
            list+=BL2MethodName(i)+";"
        endif
    endfor
    if(strlen(list)==0)
        return BL2Names
    endif
    return list
End

Function/S BL2PlotPopup()
    Wave Set=root:BL2:Set
    String list=BL2PlotList(Set[%Page]),out=""
    Variable i
    for(i=0;i<ItemsInList(list);i+=1)
        out+=StringFromList(1,StringFromList(i,list),":")+";"
    endfor
    return out
End

// Pages

// The controls of a page depend on the page, the method and the units.
Function BL2PageKey()
    Wave Set=root:BL2:Set
    return 1000*Set[%Page]+100*Set[%Method]+10*Set[%EnergyUnit]+Set[%TimeUnit]
End

// Remove the controls of the old page and make those of the new one.
Function BL2ShowPage(Variable fresh)
    if(!WinType("BL2Panel"))
        return -1
    endif
    Wave Set=root:BL2:Set
    SVAR key=root:BL2:plotKey
    Variable i,page=Set[%Page]
    String list=ControlNameList("BL2Panel",";"),name
    for(i=0;i<ItemsInList(list);i+=1)
        name=StringFromList(i,list)
        if(WhichListItem(name,BL2Fixed)<0)
            KillControl/W=BL2Panel $name
        endif
    endfor
    // A panel has one layer for the things that stay (ProgBack) and one for each page.
    SetDrawLayer/W=BL2Panel/K UserBack
    SetWindow BL2Panel,userdata(page)=num2istr(BL2PageKey())
    for(i=0;i<8;i+=1)
        if(i==page)
            Button $("tab"+num2istr(i)),win=BL2Panel,fStyle=1,fColor=(5300,28600,29600),valueColor=(2200,12000,17000)
        else
            Button $("tab"+num2istr(i)),win=BL2Panel,fStyle=0,fColor=(0,0,0),valueColor=(9000,12000,17000)
        endif
    endfor
    // The colored line under the tab
    SetDrawEnv/W=BL2Panel fillfgc=(4600,43000,40000),linethick=0
    DrawRect/W=BL2Panel 12+page*145,94,153+page*145,98
    switch(page)
        case 0:
            BL2PageFiles()
            break
        case 1:
            BL2PageWaveforms()
            break
        case 2:
            BL2PageProtons()
            break
        case 3:
            BL2PageNeutrons()
            break
        case 4:
            BL2PageTrap()
            break
        case 5:
            BL2PageLifetime()
            break
        case 6:
            BL2PageDeep()
            break
        case 7:
            BL2PageSaving()
            break
    endswitch
    if(fresh && strlen(StringByKey(key,BL2PlotList(page)))==0)
        key=StringFromList(0,StringFromList(0,BL2PlotList(page)),":")
    endif
    BL2Tips()
    return BL2Refresh()
End

Function BL2PageFiles()
    DFREF f=root:BL2:Files
    DFREF g=root:BL2:Lists
    Wave Set=root:BL2:Set
    BL2Head("h1","Where the files are",112)
    BL2Pop("DataPlace",190,107,154,"This computer;External drive;Google Drive;")
    BL2Btn("folder","Choose a folder...",24,134,156,1)
    BL2Btn("files","Choose files...",188,134,156,0)
    BL2Num("ProtonType","Protons  _",26,168,92,1)
    BL2Num("NeutronType","Neutrons  _",126,168,100,1)
    BL2Pop("What",234,167,110,"Both;Protons;Neutrons;")
    BL2Hint("found","",26,192)
    Wave/Z/T a=g:seriesText
    if(!WaveExists(a))
        Make/O/D/N=0 f:fSeries,f:fRun,f:fType,f:fRecords,f:pSeries,f:pRun,f:pProton,f:pNeutron,f:pRead,f:sSeries,f:sRead
        Make/O/T/N=0 f:fPath,f:fProblem,f:pStatus
        BL2FileLists()
    endif
    Wave/T a1=g:seriesText,c=g:runText
    Wave b=g:seriesMark,e=g:runMark
    ListBox seriesList,win=BL2Panel,pos={24,210},size={320,134},listWave=a1,selWave=b,mode=2,selRow=0,widths={42,80,84,88},fSize=11,frame=2,proc=BL2ListProc
    ListBox runList,win=BL2Panel,pos={24,349},size={320,92},listWave=c,selWave=e,mode=2,selRow=0,widths={40,52,54,62,88},fSize=11,frame=2,proc=BL2ListProc
    BL2Txt("RunText","Only runs",26,447,206)
    BL2Num("MaxRuns","At most",240,447,104,10)
    BL2Head("h2","Energy and time from",473)
    BL2Check("DoSpec","Maximum",26,495)
    BL2Check("DoGauss","Gaussian fit",122,495)
    BL2Check("DoTrap","Trapezoid filter",228,495)
    BL2Check("KeepOld","Keep the series read before, and add the new ones",26,517)
    BL2Check("AutoSave","Save the analysis after reading",26,538)
    BL2Check("SaveText","all events too",238,538)
    BL2Btn("read","Read the files",24,562,196,1)
    BL2Btn("addMethod","Add a method",228,562,116,0)
    BL2Btn("example","Example data",24,598,88,0)
    BL2Btn("make","Make data...",116,598,84,0)
    BL2Btn("openAll","Open saved...",204,598,88,0)
    BL2Btn("showTable","Tables",296,598,48,0)
    return 0
End

Function BL2PageWaveforms()
    Wave Set=root:BL2:Set
    BL2Head("h1","Event",112)
    BL2Pop("EventKind",24,134,320,BL2KindList())
    BL2Num("Event","Event",26,162,130,1)
    BL2Btn("previous","Previous",164,158,86,0)
    BL2Btn("next","Next",258,158,86,0)
    BL2Head("h2","Spec amp maximum",192)
    BL2Num("SearchA","Search from",26,214,146,1)
    BL2Num("SearchB","to",180,214,72,1)
    BL2Num("Guard","Skip ±",260,214,84,10)
    BL2Head("h3","Gaussian fit",240)
    BL2Pop("FitPart",24,261,160,"Fit the whole waveform;Fit around the peak;")
    BL2Num("HalfRange","Samples ±",192,262,152,10)
    BL2Num("StartW","Width",26,286,92,5)
    BL2Num("MinW","from",124,286,80,5)
    BL2Num("MaxW","to",210,286,66,10)
    BL2Num("MaxSteps","n",282,286,62,5)
    BL2Head("h4","Trapezoid filter",312)
    BL2Num("BaseA","Baseline from",26,334,152,10)
    BL2Num("BaseB","to",186,334,80,10)
    BL2Num("ERise","Energy: rise",26,358,152,10)
    BL2Num("ETop","top",186,358,80,10)
    BL2Num("TRise","Time: rise",26,382,152,5)
    BL2Num("TTop","top",186,382,80,5)
    BL2Num("Decay","Decay",26,406,152,10)
    BL2Num("Cross","Level %",186,406,158,5)
    BL2Pop("TimeRef",272,381,72,"Step;Peak;")
    BL2Head("h5","Digitizer",432)
    BL2Num("SampleUS","Sample µs",26,454,152,0.01)
    BL2Num("Trigger","Trigger sample",186,454,158,1)
    BL2Num("RangeV","Range V",26,478,152,1)
    BL2Num("Openings","Openings",186,478,158,1000)
    BL2Btn("again","Extract again",24,504,156,1)
    BL2Btn("standard","Standard settings",188,504,156,0)
    BL2Head("h6","Try other energy filters",538)
    BL2Txt("ScanRise","Rise",26,560,318)
    BL2Txt("ScanTop","Top",26,584,200)
    BL2Num("ScanEvents","Events",234,584,110,500)
    BL2Btn("scan","Scan the energy filter",24,608,196,0)
    BL2Num("PileEvents","Pile",228,612,116,500)
    return 0
End

Function BL2PageProtons()
    Wave Set=root:BL2:Set
    Variable m=Set[%Method]
    BL2Head("h1","Time windows ("+BL2TimeShort()+")",112)
    BL2Btn("countPage","How it counts...",232,107,112,0)
    Button countPage,win=BL2Panel,size={112,20},fSize=11
    BL2Pop("Preset",24,134,320,BL2PresetList(m))
    BL2Num("SigA","Signal          from",26,162,190,BL2TimeStep())
    BL2Num("SigB","to",224,162,120,BL2TimeStep())
    BL2Num("BkgA","Background  from",26,186,190,BL2TimeStep())
    BL2Num("BkgB","to",224,186,120,BL2TimeStep())
    BL2Check("IncludeStop","Count both end samples (standard analysis)",26,211)
    BL2Head("h2","Energy cut ("+BL2EnergyShort()+")",236)
    BL2Pop("Cut",24,258,150,"No energy cut;Energy cut;")
    BL2Check("CutPoisson","also Poisson counting",186,236)
    BL2Num("CutLow","from",182,260,82,0)
    BL2Num("CutHigh","to",270,260,74,0)
    BL2Head("h3","Bands for 1, 2, 3 ... protons",288)
    BL2Btn("bandTable","Band table...",232,283,112,0)
    Button bandTable,win=BL2Panel,size={112,20},fSize=11
    BL2Pop("Bands",24,310,320,"Halfway between the peaks of this series;Halfway between the peaks of all series;My own bands;Four widths around the peak,  as in 2023;")
    BL2Num("BandLowest","Lowest edge / peak",26,338,180,0.05)
    BL2Num("BandNumber","Bands",214,338,130,1)
    BL2Txt("Edges_"+BL2Tag(m),"Bands ("+BL2EnergyShort()+")",26,362,318)
    BL2Head("h4","Energy scale",390)
    BL2Num("Gain","Gain keV/V",26,412,190,0)
    BL2Btn("americium","Am-241...",224,409,120,0)
    BL2Pop("Scale",24,438,190,"Same scale as the spec amp;Match the single-proton peak;Type the scale;")
    BL2Num("Value","eV",222,440,122,0)
    BL2Head("h5","What the plots show",468)
    BL2Num("EnergyBin","Energy bin "+BL2EnergyShort(),26,490,152,BL2EnergyStep(0.05))
    BL2Num("TimeBin","Time bin samples",186,490,158,1)
    BL2Num("EnergyNear","Counting axis to "+BL2EnergyShort(),26,514,180,BL2EnergyStep(10))
    BL2Num("EnergyWide","full to",214,514,130,BL2EnergyStep(10))
    BL2Num("MapBin","Map bin samples",26,538,152,1)
    BL2Check("LogCounts","Logarithmic counts",26,564)
    BL2Check("MapWide","Map with all energies",186,564)
    BL2Check("Labels","Names on the peaks",26,586)
    TitleBox windowA,win=BL2Panel,pos={26,608},frame=0,title=" ",fSize=11,fStyle=1,fColor=(45000,3000,21000)
    TitleBox windowB,win=BL2Panel,pos={26,624},frame=0,title=" ",fSize=11,fStyle=1,fColor=(0,24000,16000)
    return 0
End

Function BL2RunBox(Variable y0,Variable tall)
    DFREF g=root:BL2:Lists
    BL2RunLists()
    Wave/T a=g:switchText
    Wave b=g:switchMark
    ListBox switchList,win=BL2Panel,pos={24,y0},size={320,tall},listWave=a,selWave=b,mode=2,selRow=-1,widths={30,42,50,56,68,50},fSize=11,frame=2,proc=BL2ListProc
    return 0
End

Function BL2PageNeutrons()
    Wave Set=root:BL2:Set
    BL2Head("h1","Background under the alpha and triton peaks",112)
    BL2Num("PostScale","Length of the peaks / length above them",26,134,318,0.05)
    BL2Hint("tip","Alphas + tritons = c2 − (1 + this ratio) × c4",26,158)
    BL2Head("h2","Runs of this series",182)
    BL2RunBox(204,276)
    BL2Hint("tip2","The last column is (alphas − tritons) / uncertainty.",26,484)
    BL2Btn("runsOn","Use all runs",24,504,156,0)
    BL2Btn("runsFlagged","Leave out 3σ runs",188,504,156,0)
    BL2Head("h3","Rate inside one run",540)
    BL2Num("HistoryRun","Row of the list",26,562,160,1)
    BL2Hint("tip3","Click a run in the list to choose it.",26,586)
    return 0
End

Function BL2PageTrap()
    DFREF g=root:BL2:Lists
    Wave Set=root:BL2:Set
    BL2Head("h1","Trap,  lengths in mm",112)
    BL2Pop("Trap",24,134,100,"Mark II;Mark III;Other;")
    BL2Pop("LengthFrom",132,134,212,"Measured lengths;Nominal lengths;")
    BL2Num("ElectrodeMM","Nominal electrode",26,162,170,0.1)
    BL2Num("SpacerMM","Nominal spacer",204,162,140,0.1)
    BL2Num("Door","Electrodes in the door",26,186,170,1)
    BL2Num("MirrorEl","in the mirror",204,186,140,1)
    BL2Btn("lengthTable","Lengths of the trap...",24,210,146,0)
    BL2Check("Nonlinear","Correct the nonlinearity",182,216)
    BL2Head("h2","Series.  Click a cell to change it",244)
    BL2SeriesLists()
    Wave/T a=g:tableText
    Wave b=g:tableMark
    ListBox tableList,win=BL2Panel,pos={24,266},size={320,156},listWave=a,selWave=b,mode=6,selRow=-1,widths={28,42,48,32,52,48,46},fSize=11,frame=2,editStyle=1,proc=BL2ListProc
    BL2Btn("askTrap","Enter for all series...",24,428,156,0)
    BL2Btn("copyTime","First time for all",188,428,156,0)
    BL2Head("h3","Runs of the series at the top",460)
    BL2RunBox(482,116)
    BL2Btn("runsOn","Use all runs",24,604,156,0)
    BL2Btn("runsFlagged","Leave out 3σ runs",188,604,156,0)
    return 0
End

Function BL2PageLifetime()
    DFREF g=root:BL2:Lists
    Wave Set=root:BL2:Set
    BL2Head("h1","Time in each cycle beyond the trapping time (µs)",112)
    BL2Num("ExtraP","Protons",26,134,150,1)
    BL2Num("ExtraN","Neutron monitor",184,134,160,1)
    BL2Head("h2","ε0 and v0 from",162)
    BL2Pop("ValueFrom",150,159,194,"BL2 standard analysis v0.4;Nico et al. 2005;My own values;")
    BL2Pop("Deposit",24,184,130,"Deposit 40-H6;Deposit 30-H5;Deposit 20-H6;Other deposit;")
    BL2Btn("values","Constants and efficiencies...",164,183,180,0)
    BL2Hint("tip","µg/cm²",272,214)
    BL2Hint("tip2","× 10⁻³",272,238)
    BL2Num("Density","Density",26,212,150,0)
    BL2Num("DensitySD","±",184,212,80,0)
    BL2Num("Solid","Ω / 4π",26,236,150,0)
    BL2Num("SolidSD","±",184,236,80,0)
    BL2Head("h3","Systematic corrections (s).  + makes the lifetime longer",264)
    BL2CorrectionLists()
    Wave/T a=g:corrText
    Wave b=g:corrMark
    ListBox corrList,win=BL2Panel,pos={24,286},size={320,134},listWave=a,selWave=b,mode=6,selRow=-1,widths={26,182,50,38},fSize=11,frame=2,editStyle=1,proc=BL2ListProc
    BL2Head("h4","Systematic test",430)
    BL2Pop("TestX",24,452,156,"Tested setting;Trap length;Series number;Trapping time;")
    BL2Pop("TestY",188,452,156,"Rate ratio;Protons / opening;Neutrons / opening;Peak position;")
    BL2Txt("TestName","Name of the setting",26,480,318)
    BL2Head("h5","Result",508)
    BL2Hint("result",BL2LifeText(),26,530)
    return 0
End

Function BL2PageDeep()
    DFREF g=root:BL2:Lists
    Wave Set=root:BL2:Set
    BL2Head("h1","Window before the signal ("+BL2TimeShort()+")",112)
    BL2Num("PreA","from",26,134,150,BL2TimeStep())
    BL2Num("PreB","to",184,134,160,BL2TimeStep())
    BL2Head("h2","The whole count of this series",162)
    BL2DeepList()
    Wave/T a=g:deepText
    ListBox deepList,win=BL2Panel,pos={24,184},size={320,404},listWave=a,mode=0,widths={200,96},fSize=11,frame=2
    BL2Btn("report","Full report",24,600,156,1)
    BL2Btn("showTable","Tables",188,600,156,0)
    return 0
End

Function BL2PageSaving()
    Wave Set=root:BL2:Set
    BL2Head("h1","Tables",112)
    BL2TableMenu(134)
    BL2Btn("showTable","Show the table",24,162,156,1)
    BL2Btn("saveTable","Save the table...",188,162,156,0)
    BL2Hint("tip","Every column is also a wave, for your own plots and procedures.\rNames... at the top of the panel explains them.",26,194)
    BL2Head("h2","Whole analysis",232)
    BL2Check("SaveText","Text table of every event (.csv)",26,254)
    BL2Check("SaveIgor","Igor text waves (.itx)",26,276)
    BL2Txt("SaveFolder","Folder",26,300,318)
    BL2Btn("saveAll","Save the whole analysis...",24,326,196,1)
    BL2Btn("openAll","Open saved...",228,326,116,0)
    BL2Head("h3","Pictures",364)
    BL2Pop("PictureKind",24,386,100,"PNG;PDF;SVG;")
    BL2Num("PictureDPI","Dots per inch",132,387,212,100)
    BL2Pop("PictureSize",24,414,320,"Shape 3:2,  for a page;Shape 16:9,  for a slide;Square;Tall;")
    BL2Btn("savePlot","Save this plot...",24,442,156,0)
    BL2Btn("savePlots","Save all plots...",188,442,156,0)
    BL2Head("h4","Your own graphs",480)
    BL2Btn("custom","Plot any waves...",24,502,156,1)
    BL2Btn("tools","Edit the front graph...",188,502,156,0)
    BL2Btn("surface","Energy and time in 3-D",24,536,156,0)
    BL2Btn("checks","Numerical checks",188,536,156,0)
    BL2Hint("tip2","Double-click any part of a graph to change it with the\rdialogs of Igor.",26,572)
    return 0
End

// Lists

// A number for a table cell, empty when there is none.
Function/S BL2Cell(Variable value,String format)
    String text
    if(numtype(value)!=0)
        return ""
    endif
    sprintf text,format,value
    return text
End

Function BL2RunLists()
    DFREF g=root:BL2:Lists
    Wave Set=root:BL2:Set,no=root:BL2:SerNo
    Variable n=0,i,k,m=Set[%Method]
    if(numpnts(no)>0)
        DFREF sd=BL2Folder(Set[%Series])
        Wave rn=sd:run_number,ru=sd:run_use,rr=sd:run_records
        Wave/Z c=sd:$("count_"+BL2Tag(m)),mon=sd:monitor
        n=numpnts(rn)
    endif
    Make/O/T/N=(max(n,1),6) g:switchText/WAVE=a=""
    Make/O/B/N=(max(n,1),6) g:switchMark/WAVE=b=0
    BL2LabelsText(a,1,"Use;Run;Events;Protons;α + t;(α−t)/σ;")
    if(n==0)
        return 0
    endif
    Make/FREE/D/N=(n) sums=0,worst=NaN
    if(WaveExists(mon))
        for(i=0;i<DimSize(mon,0);i+=1)
            k=mon[i][%index]
            sums[k]+=mon[i][%monitor]
            if(!(abs(mon[i][%sigmas])<=abs(worst[k])))
                worst[k]=mon[i][%sigmas]
            endif
        endfor
    endif
    for(i=0;i<n;i+=1)
        b[i][0]=ru[i] ? 48 : 32
        a[i][1]=num2istr(rn[i])
        a[i][2]=num2istr(rr[i])
        if(WaveExists(c))
            a[i][3]=SelectString(c[i][%openings]>0,"",BL2Cell(c[i][%poisson],"%.1f"))
        endif
        a[i][4]=SelectString(sums[i]>0,"",BL2Cell(sums[i],"%.0f"))
        a[i][5]=BL2Cell(worst[i],"%.1f")
    endfor
    return n
End

Function BL2SeriesLists()
    DFREF base=root:BL2
    DFREF g=root:BL2:Lists
    Wave no=base:SerNo,use=base:SerUse,e=base:SerElec,ms=base:SerMS,st=base:SerSet,ff=base:SerFirst,le=base:SerLen,fa=base:SerFac
    Variable n=numpnts(no),i
    String remark
    Make/O/T/N=(max(n,1),7) g:tableText/WAVE=a=""
    Make/O/B/N=(max(n,1),7) g:tableMark/WAVE=b=0
    BL2LabelsText(a,1,"Use;Series;Central;ms;Length;Setting;First;")
    for(i=0;i<n;i+=1)
        b[i][0]=use[i] ? 48 : 32
        b[i][2,6]=2
        a[i][1]=num2istr(no[i])
        a[i][2]=BL2Cell(e[i],"%g")
        a[i][3]=BL2Cell(ms[i],"%g")
        a[i][4]=BL2Cell(BL2TrapLength(i,remark),"%.3f")
        a[i][5]=BL2Cell(st[i],"%g")
        a[i][6]=BL2Cell(ff[i],"%g")
    endfor
    // The same text again, to see later if a cell was really changed
    Duplicate/O/T a,g:tableBefore
    return n
End

StrConstant BL2NewRow="+  type a new one here"

Function BL2CorrectionLists()
    DFREF base=root:BL2
    DFREF g=root:BL2:Lists
    Wave/T name=base:CorrName
    Wave a=base:CorrSeconds,b=base:CorrSD,c=base:CorrUse
    Variable n=numpnts(name),i
    // The last line is for a new correction.
    Make/O/T/N=(n+1,4) g:corrText/WAVE=words=""
    Make/O/B/N=(n+1,4) g:corrMark/WAVE=marks=2
    marks[n][0]=0
    words[n][1]=BL2NewRow
    BL2LabelsText(words,1,"Use;Name;Seconds;±;")
    for(i=0;i<n;i+=1)
        marks[i][0]=c[i] ? 48 : 32
        words[i][1]=name[i]
        words[i][2]=BL2Cell(a[i],"%g")
        words[i][3]=BL2Cell(b[i],"%g")
    endfor
    return n
End

// The errors of the proton efficiency and the lengths, when they are switched on
Function/S BL2MoreErrors(Wave life)
    String text="",one
    if(life[%proton_eff_sd]>0)
        sprintf one,",   εp  %.2f s",life[%proton_eff_sd]
        text+=one
    endif
    if(life[%length_sd]>0)
        sprintf one,",   lengths  %.2f s",life[%length_sd]
        text+=one
    endif
    return text
End

Function/S BL2LifeText()
    DFREF res=BL2Results()
    Wave/Z life=res:life
    if(!WaveExists(life))
        return "No fit yet"
    endif
    String text,more
    if(numtype(life[%lifetime])!=0)
        return "The fit needs two trap lengths with proton and\rneutron files."
    endif
    sprintf text,"%d series\rLifetime  %.2f ± %.2f s\r   counting  %.2f s,   monitor  %.2f s%s\r",life[%series],life[%lifetime],life[%lifetime_sd],life[%counting_sd],life[%monitor_sd],BL2MoreErrors(life)
    text+="Corrections:  "+BL2CorrectionText()+"\r"
    if(life[%corrected]!=life[%lifetime] || life[%corrected_sd]!=life[%lifetime_sd])
        sprintf more,"With the table  %.2f ± %.2f s\r",life[%corrected],life[%corrected_sd]
        text+=more
    endif
    text+=BL2ChiText(life[%chi2],life[%dof])
    return text
End

// The deep count of the series and method on the screen, line by line.
Function BL2DeepList()
    DFREF g=root:BL2:Lists
    DFREF res=BL2Results()
    Wave Set=root:BL2:Set,no=root:BL2:SerNo
    Variable m=Set[%Method],series=Set[%Series],i,k=0,error,value,epsilon,epsilonSD
    Make/O/T/N=(60,2) g:deepText/WAVE=a=""
    BL2LabelsText(a,1,"Quantity;Value;")
    if(numpnts(no)==0)
        Redimension/N=(1,-1) a
        return 0
    endif
    if(BL2HasProtons(series) && BL2HasMethod(m) && strlen(BL2WindowProblem(m))==0)
        DFREF sd=BL2Folder(series)
        BL2NeedCount(m)
        BL2Audit(series,m)
        Wave/T name=res:audit_name
        Wave count=res:audit_records,total=sd:$("total_"+BL2Tag(m)),bands=sd:$("bands_"+BL2Tag(m))
        BL2DeepLine(a,k,"\\f01PROTONS","")
        BL2DeepLine(a,k,"Trap openings",BL2Big(total[%openings]))
        for(i=0;i<numpnts(count)-1;i+=1)
            if(count[i]>0)
                BL2DeepLine(a,k,name[i],BL2Big(count[i]))
            endif
        endfor
        BL2DeepLine(a,k,"Signal window, all events",BL2Big(total[%signal]))
        BL2DeepLine(a,k,"Background window, all events",BL2Big(total[%background]))
        BL2DeepLine(a,k,"Openings with protons, net",BL2PM(total[%net],total[%net_sd]))
        BL2DeepLine(a,k,"Protons, Poisson counting",BL2PM(total[%poisson],total[%poisson_sd]))
        for(i=0;i<DimSize(bands,0);i+=1)
            BL2DeepLine(a,k,num2istr(i+1)+SelectString(i>0," proton"," protons")+" at once, net",BL2PM(bands[i][%net],bands[i][%net_sd]))
        endfor
        BL2DeepLine(a,k,"Protons, direct counting",BL2PM(total[%direct],total[%direct_sd]))
        value=BL2TwoCounts(series,m,error)
        BL2DeepLine(a,k,"Direct minus Poisson",BL2PM(value,error))
        BL2DeepLine(a,k,"Protons for one opening",BL2Cell(total[%poisson]/total[%openings],"%.6f"))
        BL2Flags(series,m)
        String flagNames="All;Spec amp at the end of the range;Preamp at the end of the range;Two or more preamp steps;Two or more steps, one proton;One step, two or more protons;Trapezoid is not complete;Gaussian fit without a result;Methods see different numbers;"
        Wave flagged=res:flag_records
        BL2DeepLine(a,k,"","")
        BL2DeepLine(a,k,"\\f01EVENTS TO LOOK AT","")
        for(i=1;i<numpnts(flagged);i+=1)
            if(numtype(flagged[i])==0)
                BL2DeepLine(a,k,StringFromList(i,flagNames),BL2Big(flagged[i]))
            endif
        endfor
        BL2DeepLine(a,k,"","")
    endif
    if(BL2HasNeutrons(series))
        BL2NeutronWays(series)
        DFREF sn=BL2Folder(series)
        Wave/Z ways=sn:neutron_ways
        if(WaveExists(ways))
            BL2DeepLine(a,k,"\\f01NEUTRONS","")
            BL2DeepLine(a,k,"Alphas, c2 − c3",BL2Big(ways[4][%c2]-ways[4][%c3]))
            BL2DeepLine(a,k,"Tritons, c3 − c4",BL2Big(ways[4][%c3]-ways[4][%c4]))
            BL2DeepLine(a,k,"Above the tritons, c4",BL2Big(ways[4][%c4]))
            BL2DeepLine(a,k,"Alphas + tritons, net",BL2PM(ways[4][%both],ways[4][%both_sd]))
            BL2DeepLine(a,k,"From the alphas alone",BL2PM(ways[4][%alpha],ways[4][%alpha_sd]))
            BL2DeepLine(a,k,"From the tritons alone",BL2PM(ways[4][%triton],ways[4][%triton_sd]))
            epsilon=BL2EpsilonV(epsilonSD)/(100*Set[%V0])
            BL2DeepLine(a,k,"Monitor efficiency at "+BL2Cell(Set[%V0],"%g")+" m/s",BL2Cell(epsilon,"%.4e"))
            BL2DeepLine(a,k,"Neutrons, all taken as "+BL2Cell(Set[%V0],"%g")+" m/s",BL2Cell(ways[4][%both]/epsilon,"%.5e"))
            value=BL2InTrap(series,error)
            BL2DeepLine(a,k,"Neutrons in the trap at one time",BL2PM(value,error))
        endif
    endif
    Redimension/N=(max(k,1),-1) a
    return k
End

Function BL2DeepLine(Wave/T a,Variable &k,String name,String value)
    if(k<DimSize(a,0))
        a[k][0]=name
        a[k][1]=value
        k+=1
    endif
    return k
End

// Keep everything on the screen in step with the settings

Function BL2Update()
    Wave Set=root:BL2:Set,no=root:BL2:SerNo
    Variable i
    if(numpnts(no)>0)
        if(BL2SeriesRow(Set[%Series])<0)
            Set[%Series]=no[0]
        endif
        if(!BL2HasMethod(Set[%Method]))
            for(i=0;i<3;i+=1)
                if(BL2HasMethod(i))
                    Set[%Method]=i
                    break
                endif
            endfor
        endif
        BL2CountAll()
    endif
    return BL2Refresh()
End

// Neutrons, protons, ratio and lifetime with the present settings
Function BL2CountAll()
    Wave Set=root:BL2:Set,no=root:BL2:SerNo,state=root:BL2:neutronState
    NVAR changes=root:BL2:changes
    Variable i
    if(state[0]!=changes)
        for(i=0;i<numpnts(no);i+=1)
            BL2Neutrons(no[i])
        endfor
        state[0]=changes
    endif
    String problem=BL2WindowProblem(Set[%Method])
    if(strlen(problem))
        BL2Status(problem)
    elseif(BL2HasMethod(Set[%Method]))
        BL2Fit()
    endif
    BL2NoteAll()
    return 0
End

// Draw the panel again from the settings and the results.
Function BL2Refresh()
    if(!WinType("BL2Panel"))
        return 0
    endif
    Wave Set=root:BL2:Set,no=root:BL2:SerNo
    SVAR line=root:BL2:statusLine,key=root:BL2:plotKey
    if(str2num(GetUserData("BL2Panel","","page"))!=BL2PageKey())
        return BL2ShowPage(1)
    endif
    Variable i,row=max(0,BL2SeriesRow(Set[%Series])),m=Set[%Method],k=0
    for(i=0;i<m;i+=1)
        k+=BL2HasMethod(i)
    endfor
    if(!BL2HasMethod(m))
        k=m
    endif
    PopupMenu series0,win=BL2Panel,value=#"BL2SeriesPopup()",mode=row+1
    PopupMenu method0,win=BL2Panel,value=#"BL2MethodPopup()",mode=k+1
    PopupMenu count0,win=BL2Panel,mode=Set[%CountBy]+1
    PopupMenu energy0,win=BL2Panel,mode=Set[%EnergyUnit]+1
    PopupMenu time0,win=BL2Panel,mode=Set[%TimeUnit]+1
    String list=BL2PlotList(Set[%Page])
    for(i=0;i<ItemsInList(list);i+=1)
        if(cmpstr(StringFromList(0,StringFromList(i,list),":"),key)==0)
            PopupMenu plot0,win=BL2Panel,value=#"BL2PlotPopup()",mode=i+1
        endif
    endfor
    BL2RefreshCards()
    BL2RefreshControls()
    TitleBox footer,win=BL2Panel,title=BL2Clip(line,170)
    BL2BandFill()
    return BL2PanelPlot()
End

// 1 when a series of the fit has neither a number of electrodes nor a typed length
// 1 when a series has no electrodes, 2 when one has no trapping time, 3 when lengths are missing
Function BL2TrapMissing()
    Wave no=root:BL2:SerNo,use=root:BL2:SerUse,e=root:BL2:SerElec,len=root:BL2:SerLen,ms=root:BL2:SerMS
    Variable i
    for(i=0;i<numpnts(no);i+=1)
        if(use[i] && !(e[i]>0) && !(len[i]>0))
            return 1
        endif
    endfor
    for(i=0;i<numpnts(no);i+=1)
        if(use[i] && !(ms[i]>0))
            return 2
        endif
    endfor
    String remark
    for(i=0;i<numpnts(no);i+=1)
        if(use[i] && numtype(BL2TrapLength(i,remark))!=0)
            return 3
        endif
    endfor
    return 0
End

Function BL2RefreshCards()
    Wave Set=root:BL2:Set,no=root:BL2:SerNo,made=root:BL2:rateState
    NVAR changes=root:BL2:changes
    DFREF res=BL2Results()
    Variable m=Set[%Method],row=BL2SeriesRow(Set[%Series])
    // The large numbers always belong to the present settings, also right after an experiment
    // of an older version was opened.
    if(row>=0 && made[m]!=changes)
        BL2CountAll()
    endif
    String a="-",b="-",c="-",d="-",a3=" ",b3=" ",c3=" ",d3=" "
    if(row>=0)
        Wave/Z rate=res:$("rates_"+BL2Tag(m)),life=res:life
        if(WaveExists(rate))
            if(DimSize(rate,0)==numpnts(no))
                a=SelectString(numtype(rate[row][%protons_poisson])==0,"-",BL2PM(rate[row][%protons_poisson],rate[row][%protons_poisson_sd]))
                b=SelectString(numtype(rate[row][%protons_direct])==0,"-",BL2PM(rate[row][%protons_direct],rate[row][%protons_direct_sd]))
                c=SelectString(numtype(rate[row][%neutrons])==0,"-",BL2PM(rate[row][%neutrons],rate[row][%neutrons_sd]))
                DFREF sd=BL2Folder(no[row])
                Wave/Z total=sd:$("total_"+BL2Tag(m))
                if(WaveExists(total) && rate[row][%protons_poisson]>0)
                    a3=BL2TimingSum(total,m)
                endif
                b3=BL2EnergySum(sd,m)
                c3=num2istr(rate[row][%pairs])+" runs with both files"
            endif
        endif
        if(WaveExists(life))
            if(numtype(life[%lifetime])==0)
                sprintf d,"%.1f ± %.1f s",life[%corrected],life[%corrected_sd]
                d3=num2istr(life[%series])+" series,  "+StringFromList(Set[%CountBy],"Poisson counting;direct counting;")+",  corrections: "+SelectString(cmpstr(BL2CorrectionText(),"none")==0,"on","none")
            else
                d3=StringFromList(BL2TrapMissing(),"needs two trap lengths;type the electrodes on page 5;type the trapping time on page 5;type the lengths, or use nominal ones;")
            endif
        endif
    endif
    TitleBox cardA2,win=BL2Panel,title=a
    TitleBox cardB2,win=BL2Panel,title=b
    TitleBox cardC2,win=BL2Panel,title=c
    TitleBox cardD2,win=BL2Panel,title=d
    TitleBox cardA3,win=BL2Panel,title=a3
    TitleBox cardB3,win=BL2Panel,title=b3
    TitleBox cardC3,win=BL2Panel,title=c3
    TitleBox cardD3,win=BL2Panel,title=d3
    return 0
End

// Put the present values into the controls of the page.
Function BL2RefreshControls()
    Wave Set=root:BL2:Set
    Wave/T words=root:BL2:SetText
    String list=ControlNameList("BL2Panel",";"),name,now
    Variable i,m=Set[%Method],value
    for(i=0;i<ItemsInList(list);i+=1)
        name=StringFromList(i,list)
        if(FindDimLabel(words,0,name)>=0)
            now=BL2ShownText(name)
            SetVariable $name,win=BL2Panel,value=_STR:now
        elseif(WhichListItem(name,"SigA;SigB;BkgA;BkgB;PreA;PreB;CutLow;CutHigh;Value;Event;")>=0)
            value=BL2Shown(name)
            SetVariable $name,win=BL2Panel,value=_NUM:value
        elseif(WhichListItem(name,"DataPlace;What;EventKind;FitPart;TimeRef;Preset;Cut;Bands;Scale;Trap;LengthFrom;Deposit;ValueFrom;TestX;TestY;PictureKind;PictureSize;")>=0)
            PopupMenu $name,win=BL2Panel,mode=BL2Shown(name)+1
        elseif(WhichListItem(name,"DoSpec;DoGauss;DoTrap;AutoSave;KeepOld;SaveText;SaveIgor;IncludeStop;CutPoisson;LogCounts;MapWide;Labels;Nonlinear;")>=0)
            CheckBox $name,win=BL2Panel,value=BL2Shown(name)
        elseif(FindDimLabel(Set,0,name)>=0)
            value=BL2Shown(name)
            SetVariable $name,win=BL2Panel,value=_NUM:value
        endif
    endfor
    // Settings that have no effect at the moment are gray.
    if(Set[%Page]==2)
        BL2WindowLines()
        SetVariable CutLow,win=BL2Panel,disable=(BL2Of("Cut",m)==0 ? 2 : 0)
        SetVariable CutHigh,win=BL2Panel,disable=(BL2Of("Cut",m)==0 ? 2 : 0)
        CheckBox CutPoisson,win=BL2Panel,disable=(BL2Of("Cut",m)==0 ? 2 : 0)
        SetVariable $("Edges_"+BL2Tag(m)),win=BL2Panel,disable=(BL2Of("Bands",m)==2 ? 0 : 2)
        SetVariable BandLowest,win=BL2Panel,disable=(BL2Of("Bands",m)<2 ? 0 : 2)
        SetVariable BandNumber,win=BL2Panel,disable=(BL2Of("Bands",m)<2 ? 0 : 2)
        PopupMenu Scale,win=BL2Panel,disable=(m==0 ? 2 : 0)
        SetVariable Value,win=BL2Panel,disable=((m>0 && BL2Of("Scale",m)==2) ? 0 : 2)
        now="\""+BL2PresetList(m)+"\""
        PopupMenu Preset,win=BL2Panel,value=#now
    elseif(Set[%Page]==1)
        SetVariable HalfRange,win=BL2Panel,disable=(Set[%FitWhole] ? 2 : 0)
        Button again,win=BL2Panel,title=SelectString(BL2Stale(),"Extract again","Extract again  (changed)")
    elseif(Set[%Page]==4)
        SetVariable ElectrodeMM,win=BL2Panel,disable=(Set[%LengthFrom]==0 ? 2 : 0)
        SetVariable SpacerMM,win=BL2Panel,disable=(Set[%LengthFrom]==0 ? 2 : 0)
        BL2SeriesLists()
        BL2RunLists()
    elseif(Set[%Page]==3)
        BL2RunLists()
    elseif(Set[%Page]==5)
        TitleBox result,win=BL2Panel,title=BL2LifeText()
    elseif(Set[%Page]==6)
        BL2DeepList()
    elseif(Set[%Page]==0)
        BL2FileLists()
        BL2FoundText()
    endif
    return 0
End

Function BL2FoundText()
    DFREF f=root:BL2:Files
    Wave Set=root:BL2:Set
    Wave/Z a=f:fSeries,ss=f:sSeries
    String text="No files yet."
    if(BL2OnlyLoaded())
        text=BL2LoadedText()
    elseif(WaveExists(a))
        if(numpnts(a)>0)
            Wave chosen=BL2ChosenRuns()
            text=num2istr(numpnts(a))+" files in "+num2istr(numpnts(ss))+" series,  "+num2istr(numpnts(chosen))+" runs will be read"
        endif
    endif
    if(Set[%Page]==0)
        TitleBox found,win=BL2Panel,title=text
    endif
    return 0
End

// True when the extraction settings differ from those that made the events.
Function BL2Stale()
    Wave Set=root:BL2:Set
    Wave/Z made=root:BL2:SetRead
    if(!WaveExists(made))
        return 0
    endif
    String list="SampleUS;Trigger;SearchA;SearchB;Guard;FitWhole;HalfRange;StartW;MinW;MaxW;MaxSteps;BaseA;BaseB;Decay;ERise;ETop;TRise;TTop;Cross;TimeRef;",key
    Variable i
    for(i=0;i<ItemsInList(list);i+=1)
        key=StringFromList(i,list)
        if(Set[%$key]!=made[%$key])
            return 1
        endif
    endfor
    return 0
End

// Take the plot off the panel, so its waves can go.
Function BL2ClearView()
    if(WinType("BL2Panel#Plot"))
        KillWindow/Z BL2Panel#Plot
    endif
    KillDataFolder/Z root:BL2:View
    NewDataFolder/O root:BL2:View
    return 0
End

Function BL2PanelPlot()
    SVAR key=root:BL2:plotKey
    if(!WinType("BL2Panel"))
        return 0
    endif
    BL2ClearView()
    DFREF v=root:BL2:View
    Display/HOST=BL2Panel/N=Plot/W=(374,142,1160,632)
    String problem=BL2DrawPlot(key,"BL2Panel#Plot",v,0)
    if(strlen(problem))
        // Say in the middle of the card why there is no plot.
        KillWindow/Z BL2Panel#Plot
        Display/HOST=BL2Panel/N=Plot/W=(374,142,1160,632)
        TextBox/W=BL2Panel#Plot/C/N=message/F=0/B=1/A=MC "\\JC\\F'Arial'\\Z18\\f01"+BL2PlotTitle(key)+"\\f00\r\r\\JC\\Z14\\K(26000,28000,32000)"+problem
    endif
    SetActiveSubwindow BL2Panel
    return 0
End

Function BL2ShowPlot(String key)
    SVAR now=root:BL2:plotKey
    now=key
    return BL2Refresh()
End

Function BL2MovePlot(Variable step)
    Wave Set=root:BL2:Set
    SVAR key=root:BL2:plotKey
    String list=BL2PlotList(Set[%Page])
    Variable i,n=ItemsInList(list)
    for(i=0;i<n;i+=1)
        if(cmpstr(StringFromList(0,StringFromList(i,list),":"),key)==0)
            break
        endif
    endfor
    i=mod(i+step+n,n)
    return BL2ShowPlot(StringFromList(0,StringFromList(i,list),":"))
End

// What the controls do

Function BL2ButtonProc(ba) : ButtonControl
    STRUCT WMButtonAction &ba
    if(ba.eventCode==2)
        if(WhichListItem(ba.ctrlName,"example;openAll;")>=0)
            // These two make the page again. Igor must be done with the button before that.
            Execute/P/Q "BL2Do(\""+ba.ctrlName+"\")"
        else
            BL2Do(ba.ctrlName)
        endif
    endif
    return 0
End

Function BL2NumberProc(sva) : SetVariableControl
    STRUCT WMSetVariableAction &sva
    // Mouse, Enter key, or leaving the field after an edit
    if(sva.eventCode==1 || sva.eventCode==2 || sva.eventCode==8)
        if(sva.isStr)
            BL2Choose(sva.ctrlName,0,sva.sval)
        else
            BL2Choose(sva.ctrlName,sva.dval,"")
        endif
    endif
    return 0
End

Function BL2PopupProc(pa) : PopupMenuControl
    STRUCT WMPopupAction &pa
    if(pa.eventCode==2)
        BL2Choose(pa.ctrlName,pa.popNum-1,pa.popStr)
    endif
    return 0
End

Function BL2CheckProc(cba) : CheckBoxControl
    STRUCT WMCheckboxAction &cba
    if(cba.eventCode==2)
        BL2Choose(cba.ctrlName,cba.checked,"")
    endif
    return 0
End

Function BL2ListProc(lba) : ListBoxControl
    STRUCT WMListboxAction &lba
    // Selection, end of an edit, and a click on a check box
    if(lba.eventCode==4 || lba.eventCode==7 || lba.eventCode==13)
        BL2ListAction(lba.ctrlName,lba.eventCode,lba.row,lba.col)
    endif
    return 0
End

// Store a choice and bring everything that depends on it up to date.
Function BL2Choose(String key,Variable value,String text)
    DFREF old=GetDataFolderDFR()
    Variable code,result=0
    String reason
    try
        BL2Setup()
        SetDataFolder root:BL2
        result=BL2Accept(key,value,text)
        if(WhichListItem(key,"ValueFrom;Deposit;Density;DensitySD;Solid;SolidSD;ExtraP;ExtraN;")>=0)
            BL2ValuesAgain()
        endif
        AbortOnRTE
    catch
        code=GetRTError(0)
        reason=GetErrMessage(code,3)
        code=GetRTError(1)
        BL2ProgressClose()
        if(code)
            Print "BL2, ",key,": ",reason
            BL2Fail("This choice stopped with a message from Igor:\r"+reason)
        endif
        result=-1
    endtry
    if(DataFolderRefStatus(old)!=0)
        SetDataFolder old
    endif
    return result
End

Function BL2Accept(String key,Variable value,String text)
    DFREF base=root:BL2
    Wave Set=base:Set,no=base:SerNo
    Wave/T words=base:SetText
    SVAR plot=base:plotKey
    Variable m=Set[%Method],i,k
    String problem="",moved=""
    Duplicate/FREE Set,keep
    // The menus at the top
    strswitch(key)
        case "series0":
            if(value<numpnts(no))
                Set[%Series]=no[value]
                Set[%Event]=0
                Set[%HistoryRun]=0
            endif
            return BL2Refresh()
        case "method0":
            k=-1
            for(i=0;i<3;i+=1)
                k+=BL2HasMethod(i)
                if(k==value && BL2HasMethod(i))
                    Set[%Method]=i
                    break
                endif
            endfor
            return BL2Update()
        case "count0":
            Set[%CountBy]=value
            return BL2Update()
        case "energy0":
            Set[%EnergyUnit]=value
            return BL2Refresh()
        case "time0":
            Set[%TimeUnit]=value
            return BL2Refresh()
        case "plot0":
            return BL2ShowPlot(StringFromList(0,StringFromList(value,BL2PlotList(Set[%Page])),":"))
        case "ValueFrom":
            return BL2ChooseValues(value)
        case "Preset":
            if(value<(m==2 ? 3 : 2))
                BL2PutOf("SigA",m,BL2PresetValue(m,value,0))
                BL2PutOf("SigB",m,BL2PresetValue(m,value,1))
                BL2PutOf("BkgA",m,BL2PresetValue(m,value,2))
                BL2PutOf("BkgB",m,BL2PresetValue(m,value,3))
                BL2PutOf("PreB",m,max(1,BL2Of("SigA",m)-40))
                BL2PutOf("PreA",m,max(0,BL2Of("PreB",m)-320))
            else
                BL2Status("Type the start and the end of your own windows into the boxes under this menu.")
                return BL2Refresh()
            endif
            BL2Touch()
            return BL2Update()
        case "tableChoice":
            NVAR choice=root:BL2:Lists:tableChoice
            choice=value
            return 0
    endswitch
    // Texts
    if(FindDimLabel(words,0,key)>=0)
        if(GrepString(key,"^Edges_"))
            if(cmpstr(text,BL2BandsShown(m))==0 && strlen(text)>0)
                // Nothing new was typed.
                return 0
            endif
            problem=BL2EdgeProblem(text)
        elseif(cmpstr(key,"RunText")==0)
            problem=BL2TextProblem(text)
        elseif(GrepString(key,"^Scan") && !GrepString(ReplaceString(" ",text,""),"^[0-9]+(,[0-9]+)*$"))
            problem="Write whole numbers with commas between them."
        endif
        if(strlen(problem))
            BL2Refresh()
            return BL2Fail(problem)
        endif
        words[%$key]=text
        if(GrepString(key,"^Edges_"))
            text=ReplaceString("–",ReplaceString(" ",text,""),"-")
            words[%$key]=SelectString(Set[%EnergyUnit]==0,BL2BandsTimes(text,BL2InKeV(1,m),"%.10g"),text)
            BL2Touch()
            return BL2Update()
        endif
        return BL2Refresh()
    endif
    if(numtype(value)!=0)
        BL2Refresh()
        return BL2Fail("Enter a number.")
    endif
    // Settings with one value for each method
    if(WhichListItem(key,"SigA;SigB;BkgA;BkgB;PreA;PreB;")>=0)
        BL2PutOf(key,m,BL2TimeSample(value))
        problem=BL2WindowProblem(m)
    elseif(WhichListItem(key,"CutLow;CutHigh;")>=0)
        BL2PutOf(key,m,value/BL2EnergyScale(m))
        problem=BL2WindowProblem(m)
    elseif(cmpstr(key,"Cut")==0)
        BL2PutOf("Cut",m,value ? BL2CutKind(m) : 0)
    elseif(cmpstr(key,"CutPoisson")==0)
        BL2PutOf("Cut",m,value ? 1 : 2)
    elseif(WhichListItem(key,"Bands;Scale;")>=0)
        if(cmpstr(key,"Bands")==0 && value==2 && strlen(words[%$("Edges_"+BL2Tag(m))])==0 && numpnts(no)>0)
            // Your own bands start with the ones that are in use.
            Wave first=BL2BandsNow()
            words[%$("Edges_"+BL2Tag(m))]=BL2BandsText(first)
        endif
        BL2PutOf(key,m,value)
        if(cmpstr(key,"Scale")==0 && value==2 && !(BL2Of("Value",m)>0))
            BL2PutOf("Value",m,Set[%RangeV]/65536*Set[%Gain])
        endif
    elseif(cmpstr(key,"Value")==0)
        if(value<=0)
            problem="The scale must be positive."
        else
            BL2PutOf("Value",m,value/1000)
        endif
    elseif(cmpstr(key,"Deposit")==0)
        // Areal density of the 6LiF deposits in µg/cm².
        if(value<3)
            Set[%Density]=str2num(StringFromList(value,"39.3;28.55;19.9;"))
            Set[%DensitySD]=0.1
        endif
    elseif(cmpstr(key,"Trap")==0)
        BL2UseTrap(value)
    elseif(cmpstr(key,"Event")==0)
        Set[%Event]=max(0,round(value)-1)
    elseif(cmpstr(key,"FitPart")==0)
        Set[%FitWhole]=!value
    elseif(FindDimLabel(Set,0,key)>=0)
        if(WhichListItem(key,"EnergyBin;EnergyNear;EnergyWide;")>=0)
            // These are kept in keV.
            value=BL2InKeV(value,m)
        endif
        Set[%$key]=value
        if(cmpstr(key,"Nonlinear")==0)
            moved=BL2OnePlace(-1)
        endif
        problem=BL2ValueProblem(key,value)
        if(strlen(problem)==0)
            problem=BL2CheckSettings()
        endif
    else
        return BL2Fail("There is no setting "+key+".")
    endif
    if(strlen(problem))
        Set=keep
        BL2Refresh()
        return BL2Fail(problem)
    endif
    // What has to be done again
    if(WhichListItem(key,"ProtonType;NeutronType;")>=0)
        Wave/Z files=root:BL2:Files:fSeries
        if(WaveExists(files))
            BL2ScanDone()
        endif
        return BL2Refresh()
    elseif(cmpstr(key,"DataPlace")==0)
        BL2Status(StringFromList(value,"Press Choose a folder and pick the folder with your files.;Connect the drive, then press Choose a folder.;Press Choose a folder. The files stay on Google Drive and are fetched one by one while I read them.;"))
        return BL2Refresh()
    elseif(cmpstr(key,"What")==0)
        BL2FileLists()
        return BL2Refresh()
    elseif(WhichListItem(key,"MaxRuns;DoSpec;DoGauss;DoTrap;AutoSave;KeepOld;SaveText;SaveIgor;PictureKind;PictureDPI;PictureSize;")>=0)
        return BL2RefreshControls()
    elseif(WhichListItem(key,"Event;EventKind;")>=0)
        if(cmpstr(key,"EventKind")==0)
            BL2FirstEvent()
        endif
        if(WhichListItem(plot,"wave_spec;wave_pre;pile_spec;pile_pre;")<0)
            plot="wave_spec"
        endif
        return BL2Refresh()
    elseif(WhichListItem(key,"LogCounts;EnergyBin;EnergyWide;EnergyNear;TimeBin;MapBin;MapWide;Labels;PileEvents;HistoryRun;TestX;TestY;ScanEvents;")>=0)
        return BL2Refresh()
    endif
    // Open windows show the numbers of the trap and of the constants that are in use now.
    if(WhichListItem(key,"Trap;ElectrodeMM;SpacerMM;Door;MirrorEl;LengthFrom;")>=0 && WinType("BL2TrapValues"))
        BL2KeepTrap()
        BL2FillTrap(BL2TrapFolder(Set[%Trap]))
        BL2TrapHead()
    elseif(WhichListItem(key,"Deposit;Density;DensitySD;Solid;SolidSD;ExtraP;ExtraN;PostScale;")>=0 && WinType("BL2Values"))
        BL2FillValues(0)
    endif
    BL2Touch()
    BL2Update()
    if(strlen(moved))
        BL2Fail(moved)
    endif
    if(cmpstr(key,"Bands")==0 && value==2 && numpnts(no)>0)
        // The table is the easiest way to change them.
        BL2BandOpen()
    endif
    if(WhichListItem(key,"Cut;CutPoisson;CutLow;CutHigh;")>=0)
        BL2CutHint()
    endif
    return 0
End

// Say it when a cut takes the main peak away. The numbers are right, but they are no lifetime.
Function BL2CutHint()
    if(BL2CutMissesPeak())
        BL2Status("The energy cut leaves out the single-proton peak, so most protons are missing in the count.")
    else
        Wave Set=root:BL2:Set
        BL2Status(StringFromList(Set[%Page],BL2PageHints,"~"))
    endif
    return 0
End

// The two cards show how the protons are counted. The timing spectrum: events of the proton
// window minus the background, then the Poisson correction.
Function/S BL2TimingSum(Wave total,Variable m)
    return BL2Minus(total[%signal],total[%background],m)+" background = "+BL2Big(total[%net])+",  then Poisson"
End

// The energy spectrum: the events of each band minus the background, times 1, 2, 3 ... protons
Function/S BL2EnergySum(DFREF sd,Variable m)
    Wave/Z bands=sd:$("bands_"+BL2Tag(m))
    Variable i,n
    String text="Net  "
    if(!WaveExists(bands))
        return " "
    endif
    n=DimSize(bands,0)
    for(i=0;i<n;i+=1)
        if(numtype(bands[i][%low]+bands[i][%net])==0)
            text+=SelectString(strlen(text)>5,""," + ")+num2istr(i+1)+" x "+BL2Big(bands[i][%net])
        endif
    endfor
    if(strlen(text)>54)
        return "Net events of "+num2istr(n)+" bands x their protons"
    endif
    return SelectString(strlen(text)>5," ",text)
End

Function/S BL2ValueProblem(String key,Variable value)
    if(WhichListItem(key,"ProtonType;NeutronType;")>=0 && !BL2Whole(value,0,99))
        return "The file type is the number at the end of the file name, for example 1 in s_0900_r_000017_1.dat."
    endif
    if(WhichListItem(key,"EnergyBin;EnergyWide;EnergyNear;TimeBin;MapBin;ElectrodeMM;Gain;Density;Solid;PileEvents;ScanEvents;PictureDPI;")>=0 && value<=0)
        return "This number must be positive."
    endif
    if(WhichListItem(key,"SpacerMM;PostScale;ExtraP;ExtraN;DensitySD;SolidSD;MaxRuns;HistoryRun;")>=0 && value<0)
        return "This number cannot be negative."
    endif
    if(cmpstr(key,"BandLowest")==0 && (value<=0 || value>=1.5))
        return "The lowest edge must lie between 0 and 1.5 times the single-proton peak."
    endif
    if(cmpstr(key,"BandNumber")==0 && !BL2Whole(value,1,BL2MaxBands))
        return "Choose 1 to 8 bands."
    endif
    if(WhichListItem(key,"Door;MirrorEl;")>=0 && !BL2Whole(value,0,20))
        return "The door and the mirror have whole numbers of electrodes."
    endif
    return ""
End

Function BL2ListAction(String name,Variable event,Variable row,Variable col)
    DFREF old=GetDataFolderDFR()
    Variable code,result=0
    try
        SetDataFolder root:BL2
        result=BL2ListAccept(name,event,row,col)
        AbortOnRTE
    catch
        code=GetRTError(1)
        if(code)
            Print "BL2 list: ",GetErrMessage(code,3)
        endif
        result=-1
    endtry
    if(DataFolderRefStatus(old)!=0)
        SetDataFolder old
    endif
    return result
End

Function BL2ListAccept(String name,Variable event,Variable row,Variable col)
    DFREF base=root:BL2
    DFREF f=base:Files
    DFREF g=base:Lists
    Wave Set=base:Set,no=base:SerNo
    Variable value,k
    strswitch(name)
        case "seriesList":
            Wave su=f:sRead,sm=g:seriesMark
            NVAR shown=f:shownSeries
            if(BL2OnlyLoaded())
                if(row<0 || row>=numpnts(no))
                    return 0
                endif
                return BL2Choose("series0",row,"")
            endif
            if(row<0 || row>=numpnts(su))
                return 0
            endif
            if(event==13)
                su[row]=(sm[row][0] & 16)!=0
            endif
            shown=row
            BL2FileLists()
            return BL2FoundText()
        case "runList":
            Wave pu=f:pRead,rm=g:runMark,rows=g:runRows
            if(row<0 || row>=numpnts(rows) || event!=13)
                return 0
            endif
            pu[rows[row]]=(rm[row][0] & 16)!=0
            return BL2FoundText()
        case "switchList":
            if(numpnts(no)==0)
                return 0
            endif
            DFREF sd=BL2Folder(Set[%Series])
            Wave ru=sd:run_use,mark=g:switchMark
            if(row<0 || row>=numpnts(ru))
                return 0
            endif
            Set[%HistoryRun]=row
            if(event==13)
                ru[row]=(mark[row][0] & 16)!=0
                BL2Touch()
                return BL2Update()
            endif
            SVAR key=base:plotKey
            if(cmpstr(key,"history")==0)
                return BL2Refresh()
            endif
            return BL2RefreshControls()
        case "bandList":
            return event==7 ? BL2BandEdit(row,col) : 0
        case "tableList":
            Wave/T cell=g:tableText
            Wave tick=g:tableMark,use=base:SerUse,e=base:SerElec,ms=base:SerMS,st=base:SerSet,ff=base:SerFirst,le=base:SerLen
            if(row<0 || row>=numpnts(no))
                return 0
            endif
            if(event==13)
                use[row]=(tick[row][0] & 16)!=0
            elseif(event==7)
                Wave/T before=g:tableBefore
                if(cmpstr(cell[row][col],before[row][col])==0)
                    // A click into the cell without a new number changes nothing.
                    return 0
                endif
                value=str2num(cell[row][col])
                if(col==2)
                    e[row]=(value>0 && value==round(value)) ? value : NaN
                    le[row]=NaN
                elseif(col==3)
                    ms[row]=value>0 ? value : NaN
                elseif(col==4)
                    // A typed length replaces the one from the trap, 0 brings it back.
                    le[row]=value>0 ? value : NaN
                elseif(col==5)
                    st[row]=value
                elseif(col==6)
                    ff[row]=value>0 ? round(value) : NaN
                endif
            else
                return 0
            endif
            BL2Touch()
            return BL2Update()
        case "corrList":
            Wave/T text=g:corrText,title=base:CorrName
            Wave box=g:corrMark,a=base:CorrSeconds,b=base:CorrSD,c=base:CorrUse
            if(row<0 || row>numpnts(a) || (event!=13 && event!=7))
                return 0
            endif
            if(row==numpnts(a))
                // The line for a new correction
                String typed=TrimString(ReplaceString(BL2NewRow,text[row][col],""))
                if(event==13 || strlen(typed)==0)
                    BL2CorrectionLists()
                    return 0
                endif
                InsertPoints row,1,title,a,b,c
                title[row]="Correction "+num2istr(row+1)
                text[row][col]=typed
                a[row]=0
                b[row]=0
                c[row]=0
            endif
            if(event==13)
                c[row]=(box[row][0] & 16)!=0
            elseif(event==7)
                value=str2num(text[row][col])
                if(col==1)
                    title[row]=TrimString(text[row][col])
                    if(strlen(title[row])==0)
                        // An empty name takes the correction away.
                        DeletePoints row,1,title,a,b,c
                        row=-1
                    endif
                elseif(col==2 || col==3)
                    Wave number=$(SelectString(col==2,GetWavesDataFolder(b,2),GetWavesDataFolder(a,2)))
                    value=numtype(value)==0 ? value : 0
                    value=col==3 ? abs(value) : value
                    if(cmpstr(BL2Cell(value,"%g"),BL2Cell(number[row],"%g"))==0)
                        // A click into the cell without a new number changes nothing.
                        BL2CorrectionLists()
                        return 0
                    endif
                    number[row]=value
                    c[row]=1
                endif
            endif
            String moved=""
            if(row>=0)
                moved=BL2OnePlace(row)
            endif
            BL2CorrectionLists()
            BL2Touch()
            BL2Update()
            if(strlen(moved))
                BL2Fail(moved)
            endif
            return 0
    endswitch
    return 0
End

// Steps behind the buttons

Function BL2PickFolder()
    Wave/T words=root:BL2:SetText
    if(BL2GoToPlace()!=0)
        return -1
    endif
    NewPath/O/Q/M="Choose the folder with the BL2 .dat files. Folders inside it are searched too." BL2data
    if(V_flag)
        return -1
    endif
    words[%SourceFolder]=BL2PathFolder("BL2data")
    return BL2Look()
End

Function BL2Look()
    Wave/T words=root:BL2:SetText
    Variable n=BL2Scan(words[%SourceFolder])
    if(n==0)
        BL2Status("There are no files with names such as s_0900_r_000017_1.dat in this folder.")
    else
        BL2Status(num2istr(n)+" BL2 files found. Check the series and the runs, then press Read the files.")
    endif
    return BL2Refresh()
End

Function BL2PickFiles()
    Wave/T words=root:BL2:SetText
    Variable ref,i
    String filters="BL2 data (*.dat):.dat;All files:.*;"
    if(BL2GoToPlace()!=0)
        return -1
    endif
    Open/D/R/MULT=1/F=filters/M="Choose proton files and their neutron files" ref
    String paths=S_fileName
    if(strlen(paths)==0)
        return -1
    endif
    DFREF f=root:BL2:Files
    Make/O/D/N=0 f:fSeries,f:fRun,f:fType,f:fRecords
    Make/O/T/N=0 f:fPath,f:fProblem
    for(i=0;i<ItemsInList(paths,"\r");i+=1)
        BL2AddFile(StringFromList(i,paths,"\r"))
    endfor
    words[%SourceFolder]=ParseFilePath(1,StringFromList(0,paths,"\r"),":",1,0)
    BL2Status(num2istr(BL2ScanDone())+" BL2 files chosen.")
    return BL2Refresh()
End

Function BL2CheckAll(String what)
    DFREF f=root:BL2:Files
    Wave su=f:sRead,pu=f:pRead
    if(GrepString(what,"Series"))
        su=cmpstr(what,"allSeries")==0
    else
        pu=cmpstr(what,"allRuns")==0
    endif
    BL2FileLists()
    return BL2FoundText()
End

Function BL2AskMethod()
    Variable i,choice=1,k=0
    String list=""
    for(i=0;i<3;i+=1)
        if(!BL2HasMethod(i))
            list+=BL2MethodName(i)+";"
        endif
    endfor
    if(ItemsInList(list)==3)
        return BL2Fail("Read the files first.")
    elseif(ItemsInList(list)==0)
        return BL2Fail("The events already have all three methods.")
    endif
    Prompt choice,"Method",popup,list
    DoPrompt "Add a method to the events that are loaded",choice
    if(V_flag)
        return -1
    endif
    for(i=0;i<3;i+=1)
        if(!BL2HasMethod(i))
            k+=1
            if(k==choice)
                return BL2AddMethods(2^i)
            endif
        endif
    endfor
    return -1
End

// Repeat the extraction with the new settings and keep all other choices.
Function BL2ReadAgain()
    Wave no=root:BL2:SerNo,Set=root:BL2:Set
    Variable methods=0,i
    String problem=BL2CheckSettings()
    if(strlen(problem))
        return BL2Fail(problem)
    endif
    for(i=0;i<3;i+=1)
        methods+=BL2HasMethod(i)*2^i
    endfor
    if(methods==0)
        return BL2Fail("Read proton files first.")
    endif
    if(BL2AddMethods(methods)!=0)
        return -1
    endif
    Duplicate/O Set,root:BL2:SetRead
    BL2Status("The events were extracted again with the new settings.")
    return BL2Refresh()
End

Function BL2StandardSettings()
    Wave Set=root:BL2:Set
    String list="SampleUS;Trigger;Openings;RangeV;SearchA;SearchB;Guard;FitWhole;HalfRange;StartW;MinW;MaxW;MaxSteps;BaseA;BaseB;Decay;ERise;ETop;TRise;TTop;Cross;TimeRef;",key
    Variable i
    for(i=0;i<ItemsInList(list);i+=1)
        key=StringFromList(i,list)
        Set[%$key]=str2num(StringByKey(key,BL2SettingList(),"="))
    endfor
    BL2Touch()
    return BL2Update()
End

// Go to the first event of the chosen kind.
Function BL2FirstEvent()
    Wave Set=root:BL2:Set
    Set[%Event]=-1
    return BL2MoveEvent(1)
End

Function BL2MoveEvent(Variable step)
    Wave Set=root:BL2:Set
    SVAR key=root:BL2:plotKey
    Variable series=Set[%Series],m=Set[%Method],i,n
    if(!BL2HasProtons(series) || !BL2HasMethod(m))
        return BL2Fail("Read proton files first.")
    endif
    DFREF sd=BL2Folder(series)
    BL2NeedCount(m)
    Wave er=sd:event_run
    n=numpnts(er)
    Wave ei=sd:event_index,here=BL2FileHere(sd)
    for(i=Set[%Event]+step;i>=0 && i<n;i+=step)
        if(here[ei[i]] && BL2IsKind(sd,m,Set[%EventKind],i))
            Set[%Event]=i
            break
        endif
    endfor
    Set[%Event]=limit(Set[%Event],0,n-1)
    if(i<0 || i>=n)
        BL2Status("There is no other event of this kind in this direction.")
    else
        BL2Status(BL2EventText(series,i))
    endif
    if(WhichListItem(key,"wave_spec;wave_pre;")<0)
        key="wave_spec"
    endif
    return BL2Refresh()
End

Function BL2SwitchRuns(String what)
    Wave Set=root:BL2:Set,no=root:BL2:SerNo
    if(numpnts(no)==0)
        return BL2Fail("Read some files first.")
    endif
    DFREF sd=BL2Folder(Set[%Series])
    Wave ru=sd:run_use
    Variable i,off=0
    if(cmpstr(what,"runsOn")==0)
        ru=1
    else
        Wave/Z mon=sd:monitor
        if(!WaveExists(mon))
            return BL2Fail("This series has no neutron files.")
        endif
        for(i=0;i<DimSize(mon,0);i+=1)
            if(mon[i][%review])
                off+=ru[mon[i][%index]]
                ru[mon[i][%index]]=0
            endif
        endfor
        BL2Status(num2istr(off)+" runs with a difference of 3σ or more between alphas and tritons are left out.")
    endif
    BL2Touch()
    return BL2Update()
End

Function BL2CopyTime()
    Wave ms=root:BL2:SerMS
    if(numpnts(ms)==0)
        return BL2Fail("Read some files first.")
    endif
    Extract/FREE ms,known,ms[p]>0
    if(numpnts(known)==0)
        return BL2Fail("Type a trapping time in the column ms of the series table first.")
    endif
    ms=known[0]
    BL2Touch()
    return BL2Update()
End

// Tables. The window on the screen and the saved file come from the same waves. Every series
// has tables of its own, with its number in the name of the window and of the file. The
// summary table has one row for each series.

StrConstant BL2TableNames="Every event of this series;Runs of this series;Neutron counts of this series;Summary, one row for each series;Neutron lifetimes;Where every record goes;Count with one choice changed;Events to look at;Fits to the proton peaks;Systematic corrections;Settings;All series with every method;Lifetime with one choice changed;"
StrConstant BL2TableFiles="events;runs;neutrons;summary;lifetimes;records;variants;flags;peaks;corrections;settings;series;choices;"

Function/S BL2TableNameList()
    return BL2TableNames
End

Function BL2TableMenu(Variable y0)
    NVAR/Z choice=root:BL2:Lists:tableChoice
    if(!NVAR_Exists(choice))
        Variable/G root:BL2:Lists:tableChoice=0
    endif
    NVAR now=root:BL2:Lists:tableChoice
    PopupMenu tableChoice,win=BL2Panel,pos={24,y0},size={320,20},bodyWidth=320,fSize=12,value=#"BL2TableNameList()",mode=now+1,proc=BL2PopupProc
    return 0
End

// Does this table belong to one series?
Function BL2OneSeries(Variable kind)
    return WhichListItem(num2istr(kind),"0;1;2;5;6;7;8;")>=0
End

// The name of a table: runs_954, or summary.
Function/S BL2TableName(Variable kind,Variable series)
    String name=StringFromList(kind,BL2TableFiles)
    if(BL2OneSeries(kind))
        name+="_"+num2istr(series)
    endif
    return name
End

Function/DF BL2TableFolder(Variable kind)
    Wave Set=root:BL2:Set
    NewDataFolder/O root:BL2:Tables
    String path="root:BL2:Tables:"+BL2TableName(kind,Set[%Series])
    NewDataFolder/O $path
    DFREF d=$path
    return d
End

// Every column of a labeled matrix as a wave of its own. Returns the list of the waves.
Function/S BL2Split(Wave source,DFREF tf)
    Variable i,j,rows=DimSize(source,0)
    String name,list=""
    for(j=0;j<DimSize(source,1);j+=1)
        name=GetDimLabel(source,1,j)
        if(strlen(name)==0)
            name="column"+num2istr(j)
        endif
        Make/O/D/N=(rows) tf:$name/WAVE=w
        w=source[p][j]
        list+=GetWavesDataFolder(w,2)+";"
    endfor
    return list
End

// Make sure that the window, the proton number, keV and µs of every event exist as waves.
Function BL2EventWaves(Variable series)
    DFREF sd=BL2Folder(series)
    Wave Set=root:BL2:Set
    Variable m,factor
    String mt
    if(!BL2HasProtons(series))
        return -1
    endif
    for(m=0;m<3;m+=1)
        if(!BL2HasMethod(m))
            continue
        endif
        mt=BL2Tag(m)
        if(strlen(BL2WindowProblem(m))==0)
            BL2NeedCount(m)
        endif
        factor=BL2Factor(m)
        Wave e=sd:$(mt+"_energy"),when=sd:$(mt+"_time")
        Make/O/D/N=(numpnts(e)) sd:$(mt+"_energy_kev")/WAVE=a,sd:$(mt+"_time_us")/WAVE=b
        a=e[p]*factor
        b=(when[p]-Set[%Trigger])*Set[%SampleUS]
    endfor
    // Series, file, size of the file and number of events in it, for every event.
    Wave ei=sd:event_index,rr=sd:run_records
    Wave/T fp=sd:run_proton_file
    Variable n=numpnts(ei)
    Make/FREE/T/N=(numpnts(rr)) short=ParseFilePath(0,fp[p],":",1,0)
    Make/O/D/N=(n) sd:series/WAVE=s1=series,sd:proton_file_mb/WAVE=s2,sd:events_in_file/WAVE=s3
    Make/O/T/N=(n) sd:proton_file/WAVE=s4
    s2=rr[ei[p]]*BL2RecordBytes/1e6
    s3=rr[ei[p]]
    s4=short[ei[p]]
    return 0
End

// The same number in every row, for the first column of a table of one series.
Function/S BL2SeriesFirst(DFREF tf,Variable rows,Variable series)
    Make/O/D/N=(rows) tf:series/WAVE=w=series
    return GetWavesDataFolder(w,2)+";"
End

// Names of the columns of the event table, in their order.
Function/S BL2EventColumns(Variable series)
    DFREF sd=BL2Folder(series)
    String list="series;proton_file;proton_file_mb;events_in_file;"+BL2EventCols,out="",name,mt
    String place=BL2Base+"S"+num2istr(series)+":"
    Variable m,i
    for(m=0;m<3;m+=1)
        mt=BL2Tag(m)
        list+=mt+"_energy_kev;"+mt+"_time_us;"+mt+"_window;"+mt+"_protons;"+mt+"_class;"+BL2MethodColumns(2^m)
    endfor
    for(i=0;i<ItemsInList(list);i+=1)
        name=StringFromList(i,list)
        // The finished example has fewer columns than a new reading, so leave out what is missing.
        if(exists(place+name)==1)
            out+=name+";"
        endif
    endfor
    return out
End

// Make one table. The result is the list of its waves with their full paths, or an empty
// text when there is nothing to show.
Function/S BL2MakeTable(Variable kind)
    DFREF base=root:BL2
    DFREF res=BL2Results()
    DFREF tf=BL2TableFolder(kind)
    Wave Set=base:Set,no=base:SerNo
    Variable series=Set[%Series],m=Set[%Method],i,j,k,n
    String list="",names,path,mt
    if(kind!=9 && kind!=10 && numpnts(no)==0)
        return ""
    endif
    if(kind==0 || kind==5 || kind==6 || kind==7 || kind==8)
        if(!BL2HasProtons(series))
            return ""
        endif
    endif
    switch(kind)
        case 0:
            BL2EventWaves(series)
            path=BL2Base+"S"+num2istr(series)+":"
            names=BL2EventColumns(series)
            for(i=0;i<ItemsInList(names);i+=1)
                list+=path+StringFromList(i,names)+";"
            endfor
            return list
        case 1:
            return BL2RunTable(series,tf)
        case 2:
            DFREF sd=BL2Folder(series)
            Wave/Z mon=sd:monitor
            if(!WaveExists(mon))
                return ""
            endif
            return BL2NeutronTable(series,mon,tf)
        case 3:
            return BL2SummaryTable(tf)
        case 11:
            // One line for each series and method, first the files and then the counts.
            n=numpnts(no)
            Make/FREE/D/N=(3*n,ItemsInList(BL2RateCols)) all
            BL2Labels(all,1,BL2RateCols)
            Make/O/T/N=(3*n) tf:method/WAVE=who="",tf:remark/WAVE=remark=""
            for(i=0;i<3;i+=1)
                if(!BL2HasMethod(i))
                    continue
                endif
                BL2Rates(i)
                Wave rate=res:$("rates_"+BL2Tag(i))
                Wave/T words=res:$("remarks_"+BL2Tag(i))
                all[k,k+n-1][]=rate[p-k][q]
                who[k,k+n-1]=BL2MethodName(i)
                remark[k,k+n-1]=words[p-k]
                k+=n
            endfor
            if(k==0)
                BL2Rates(0)
                Wave only=res:rates_spec
                all[0,n-1][]=only[p][q]
                who[0,n-1]="neutrons only"
                k=n
            endif
            Redimension/N=(k,-1) all
            Redimension/N=(k) who,remark
            list=BL2Split(all,tf)
            Wave s0=tf:series
            Make/O/D/N=(k) tf:proton_files/WAVE=f1=0,tf:proton_files_mb/WAVE=f2=0,tf:events_in_files/WAVE=f3=0,tf:neutron_files/WAVE=f4=0,tf:neutron_files_mb/WAVE=f5=0
            for(i=0;i<k;i+=1)
                DFREF one=BL2Folder(s0[i])
                Wave r1=one:run_proton,r2=one:run_records,r3=one:run_neutron,r4=one:run_neutron_openings
                f1[i]=sum(r1)
                f3[i]=sum(r2)
                f2[i]=f3[i]*BL2RecordBytes/1e6
                f4[i]=sum(r3)
                f5[i]=sum(r4)*4*BL2Channels/1e6
            endfor
            names=GetWavesDataFolder(s0,2)+";"+GetWavesDataFolder(f1,2)+";"+GetWavesDataFolder(f2,2)+";"+GetWavesDataFolder(f3,2)+";"+GetWavesDataFolder(f4,2)+";"+GetWavesDataFolder(f5,2)+";"+GetWavesDataFolder(who,2)+";"
            return names+RemoveFromList(GetWavesDataFolder(s0,2),list)+GetWavesDataFolder(remark,2)+";"
        case 4:
            BL2AllLifetimes()
            Wave lives=res:lifetimes
            Wave/T label0=res:lifetime_names
            Duplicate/O/T label0,tf:count_from/WAVE=copy
            return GetWavesDataFolder(copy,2)+";"+BL2Split(lives,tf)
        case 5:
            BL2Audit(series,m)
            Wave/T audit=res:audit_name
            Wave a1=res:audit_records,a2=res:audit_percent,a3=res:audit_energy
            Duplicate/O/T audit,tf:place/WAVE=copy5
            Duplicate/O a1,tf:records/WAVE=b1
            Duplicate/O a2,tf:percent/WAVE=b2
            Duplicate/O a3,tf:average_kev/WAVE=b3
            return BL2SeriesFirst(tf,numpnts(copy5),series)+GetWavesDataFolder(copy5,2)+";"+GetWavesDataFolder(b1,2)+";"+GetWavesDataFolder(b2,2)+";"+GetWavesDataFolder(b3,2)+";"
        case 6:
            BL2Variants(series,m)
            Wave variants=res:variants
            Wave/T label1=res:variant_name
            Duplicate/O/T label1,tf:choice/WAVE=copy6
            return BL2SeriesFirst(tf,numpnts(copy6),series)+GetWavesDataFolder(copy6,2)+";"+BL2Split(variants,tf)
        case 7:
            BL2Flags(series,m)
            Wave/T label2=res:flag_name
            Wave count=res:flag_records
            Duplicate/O/T label2,tf:events/WAVE=copy7
            Duplicate/O count,tf:records/WAVE=b7
            return BL2SeriesFirst(tf,numpnts(copy7),series)+GetWavesDataFolder(copy7,2)+";"+GetWavesDataFolder(b7,2)+";"
        case 8:
            if(BL2PeakFits(series,m)<1)
                return ""
            endif
            Wave fits=res:peak_fits
            return BL2SeriesFirst(tf,DimSize(fits,0),series)+BL2Split(fits,tf)
        case 9:
            Wave/T c0=base:CorrName
            Wave c1=base:CorrSeconds,c2=base:CorrSD,c3=base:CorrUse
            Make/O/T/N=(numpnts(c0)) tf:applied/WAVE=c4=StringFromList(BL2CorrectionState(p),BL2CorrectionWords)
            return GetWavesDataFolder(c0,2)+";"+GetWavesDataFolder(c1,2)+";"+GetWavesDataFolder(c2,2)+";"+GetWavesDataFolder(c3,2)+";"+GetWavesDataFolder(c4,2)+";"
        case 12:
            if(BL2LifeChoices()<1)
                return ""
            endif
            Wave changed=res:choices
            Wave/T label3=res:choice_name
            Duplicate/O/T label3,tf:choice/WAVE=copy12
            return GetWavesDataFolder(copy12,2)+";"+BL2Split(changed,tf)
        case 10:
            Wave/T words2=base:SetText
            n=numpnts(Set)
            k=numpnts(words2)
            Make/O/T/N=(n+k) tf:setting/WAVE=s1,tf:value/WAVE=s2
            s1[0,n-1]=GetDimLabel(Set,0,p)
            s1[n,n+k-1]=GetDimLabel(words2,0,p-n)
            for(i=0;i<n;i+=1)
                sprintf path,"%.12g",Set[i]
                s2[i]=path
            endfor
            s2[n,n+k-1]=words2[p-n]
            return GetWavesDataFolder(s1,2)+";"+GetWavesDataFolder(s2,2)+";"
    endswitch
    return ""
End

// One row for each series with everything that enters the lifetime: files, trap, windows,
// protons, neutrons and their ratio. The method is the one on the top of the panel.
StrConstant BL2SummaryCols="series;proton_files;proton_files_mb;events;neutron_files;neutron_files_mb;use;runs_counted;openings;grounded_electrodes;door_electrodes;mirror_electrodes;trap_length_cm;trap_time_ms;total_trap_time_s;neutron_time_s;signal_from_us;signal_to_us;background_from_us;background_to_us;both_ends_count;energy_cut_low_kev;energy_cut_high_kev;signal_counts;signal_counts_sd;background_counts;background_counts_sd;signal_counts_in_cut;background_counts_in_cut;protons_net;protons_net_sd;protons_poisson;protons_poisson_sd;protons_direct;protons_direct_sd;protons_per_opening;alphas_tritons;alphas_tritons_sd;ratio_net;ratio_net_sd;ratio_poisson;ratio_poisson_sd;ratio_direct;ratio_direct_sd;peak_kev;peak_kev_sd;peak_sigma_kev;"

Function/S BL2SummaryTable(DFREF tf)
    DFREF base=root:BL2
    DFREF res=BL2Results()
    Wave Set=base:Set,no=base:SerNo
    Variable m=Set[%Method],n=numpnts(no),i,factor,value,sdValue
    if(n==0)
        return ""
    endif
    BL2Rates(m)
    factor=BL2Factor(m)
    Wave rate=res:$("rates_"+BL2Tag(m))
    Wave/T words=res:$("remarks_"+BL2Tag(m))
    Make/FREE/D/N=(n,ItemsInList(BL2SummaryCols)) all=NaN
    BL2Labels(all,1,BL2SummaryCols)
    all[][%series]=no[p]
    all[][%use]=rate[p][%use]
    all[][%runs_counted]=rate[p][%pairs]>0 ? rate[p][%pairs] : rate[p][%runs]
    all[][%openings]=rate[p][%openings]
    all[][%grounded_electrodes]=rate[p][%electrodes]
    all[][%door_electrodes]=Set[%Door]
    all[][%mirror_electrodes]=Set[%MirrorEl]
    all[][%trap_length_cm]=rate[p][%length_cm]
    all[][%trap_time_ms]=rate[p][%trap_ms]
    all[][%total_trap_time_s]=rate[p][%proton_s]
    all[][%neutron_time_s]=rate[p][%monitor_s]
    all[][%signal_from_us]=(BL2Of("SigA",m)-Set[%Trigger])*Set[%SampleUS]
    all[][%signal_to_us]=(BL2Of("SigB",m)-Set[%Trigger])*Set[%SampleUS]
    all[][%background_from_us]=(BL2Of("BkgA",m)-Set[%Trigger])*Set[%SampleUS]
    all[][%background_to_us]=(BL2Of("BkgB",m)-Set[%Trigger])*Set[%SampleUS]
    all[][%both_ends_count]=Set[%IncludeStop]
    if(BL2Of("Cut",m)!=0)
        all[][%energy_cut_low_kev]=BL2Of("CutLow",m)*factor
        all[][%energy_cut_high_kev]=BL2Of("CutHigh",m)*factor
    endif
    all[][%protons_poisson]=rate[p][%protons_poisson]
    all[][%protons_poisson_sd]=rate[p][%protons_poisson_sd]
    all[][%protons_direct]=rate[p][%protons_direct]
    all[][%protons_direct_sd]=rate[p][%protons_direct_sd]
    all[][%alphas_tritons]=rate[p][%neutrons]
    all[][%alphas_tritons_sd]=rate[p][%neutrons_sd]
    all[][%ratio_poisson]=rate[p][%ratio_poisson]
    all[][%ratio_poisson_sd]=rate[p][%ratio_poisson_sd]
    all[][%ratio_direct]=rate[p][%ratio_direct]
    all[][%ratio_direct_sd]=rate[p][%ratio_direct_sd]
    all[][%peak_kev]=rate[p][%peak]*factor
    all[][%peak_kev_sd]=rate[p][%peak_sd]*factor
    all[][%peak_sigma_kev]=rate[p][%peak_sigma]*factor
    Make/O/T/N=(n) tf:method/WAVE=who="",tf:remark/WAVE=remark=words[p]
    for(i=0;i<n;i+=1)
        DFREF sd=BL2Folder(no[i])
        Wave r1=sd:run_proton,r2=sd:run_records,r3=sd:run_neutron,r4=sd:run_neutron_openings
        all[i][%proton_files]=sum(r1)
        all[i][%events]=sum(r2)
        all[i][%proton_files_mb]=sum(r2)*BL2RecordBytes/1e6
        all[i][%neutron_files]=sum(r3)
        all[i][%neutron_files_mb]=sum(r4)*4*BL2Channels/1e6
        Wave/Z total=sd:$("total_"+BL2Tag(m))
        if(!WaveExists(total))
            who[i]="neutrons only"
            continue
        endif
        who[i]=BL2MethodName(m)
        all[i][%signal_counts]=total[%signal]
        all[i][%signal_counts_sd]=sqrt(total[%signal])
        all[i][%background_counts]=total[%background]
        all[i][%background_counts_sd]=sqrt(total[%background])
        all[i][%signal_counts_in_cut]=total[%signal_cut]
        all[i][%background_counts_in_cut]=total[%background_cut]
        all[i][%protons_net]=total[%net]
        all[i][%protons_net_sd]=total[%net_sd]
        all[i][%protons_per_opening]=total[%poisson]/total[%openings]
        if(rate[i][%neutrons]>0 && rate[i][%proton_s]>0)
            value=BL2Ratio(total[%net],total[%net_sd],rate[i][%neutrons],rate[i][%neutrons_sd],rate[i][%proton_s],rate[i][%monitor_s],sdValue)
            all[i][%ratio_net]=value
            all[i][%ratio_net_sd]=sdValue
        endif
    endfor
    String list=BL2Split(all,tf),place=GetDataFolder(1,tf)
    // The method stands in front of the numbers that it made.
    Variable at=WhichListItem(place+"signal_from_us",list)
    list=AddListItem(place+"method",list,";",at)
    return list+place+"remark;"
End

// Neutron counts of every run and detector, with the file that they come from.
Function/S BL2NeutronTable(Variable series,Wave mon,DFREF tf)
    DFREF sd=BL2Folder(series)
    Wave rz=sd:run_neutron_openings
    Wave/T fn=sd:run_neutron_file
    Variable n=DimSize(mon,0)
    String list=BL2Split(mon,tf),first=BL2SeriesFirst(tf,n,series)
    Make/O/T/N=(n) tf:neutron_file/WAVE=a=ParseFilePath(0,fn[mon[p][%index]],":",1,0)
    Make/O/D/N=(n) tf:neutron_file_mb/WAVE=b=rz[mon[p][%index]]*4*BL2Channels/1e6
    return first+GetWavesDataFolder(a,2)+";"+GetWavesDataFolder(b,2)+";"+list
End

// Every run with its files, its proton counts by every method and its neutrons. The size of
// a file is its number of records times the size of one, because other files are left out.
Function/S BL2RunTable(Variable series,DFREF tf)
    DFREF sd=BL2Folder(series)
    Wave rn=sd:run_number,ru=sd:run_use,rr=sd:run_records,ro=sd:run_openings,rz=sd:run_neutron_openings,rp=sd:run_proton,rq=sd:run_neutron
    Wave/T fp=sd:run_proton_file,fn=sd:run_neutron_file
    Variable n=numpnts(rn),m,j
    String list="",mt,want,name
    Make/O/D/N=(n) tf:run/WAVE=a=rn[p],tf:used/WAVE=b=ru[p],tf:events/WAVE=c=rr[p],tf:openings/WAVE=d=ro[p],tf:neutron_openings/WAVE=f=rz[p]
    Make/O/T/N=(n) tf:proton_file/WAVE=g=ParseFilePath(0,fp[p],":",1,0),tf:neutron_file/WAVE=h=ParseFilePath(0,fn[p],":",1,0)
    Make/O/D/N=(n) tf:proton_file_mb/WAVE=g2=rp[p] ? rr[p]*BL2RecordBytes/1e6 : NaN,tf:neutron_file_mb/WAVE=h2=rq[p] ? rz[p]*4*BL2Channels/1e6 : NaN
    // Series, file, size, events, and then everything else.
    list=BL2SeriesFirst(tf,n,series)+GetWavesDataFolder(g,2)+";"+GetWavesDataFolder(g2,2)+";"+GetWavesDataFolder(c,2)+";"+GetWavesDataFolder(a,2)+";"+GetWavesDataFolder(b,2)+";"+GetWavesDataFolder(d,2)+";"
    list+=GetWavesDataFolder(h,2)+";"+GetWavesDataFolder(h2,2)+";"+GetWavesDataFolder(f,2)+";"
    for(m=0;m<3;m+=1)
        mt=BL2Tag(m)
        if(!BL2HasMethod(m) || !BL2HasProtons(series) || strlen(BL2WindowProblem(m)))
            continue
        endif
        BL2Rates(m)
        Wave count=sd:$("count_"+mt),rate=sd:$("ratio_"+mt)
        want="signal;background;signal_cut;background_cut;net;net_sd;poisson;poisson_sd;direct;direct_sd;early;later;not_found;"
        for(j=0;j<ItemsInList(want);j+=1)
            name=StringFromList(j,want)
            Make/O/D/N=(n) tf:$(mt+"_"+name)/WAVE=w
            w=count[p][%$name]
            list+=GetWavesDataFolder(w,2)+";"
        endfor
        want="ratio_poisson;ratio_poisson_sd;ratio_direct;ratio_direct_sd;"
        for(j=0;j<ItemsInList(want);j+=1)
            name=StringFromList(j,want)
            Make/O/D/N=(n) tf:$(mt+"_"+name)/WAVE=w2
            w2=rate[p][%$name]
            list+=GetWavesDataFolder(w2,2)+";"
        endfor
    endfor
    Wave/Z mon=sd:monitor
    if(WaveExists(mon))
        Wave Set=root:BL2:Set
        Make/O/D/N=(n) tf:neutrons/WAVE=s1=0,tf:neutrons_sd/WAVE=s2=0
        Variable i,k,post=Set[%PostScale]
        for(i=0;i<DimSize(mon,0);i+=1)
            k=mon[i][%index]
            s1[k]+=mon[i][%c2]-(1+post)*mon[i][%c4]
            s2[k]+=mon[i][%c2]+(1+post)^2*mon[i][%c4]
        endfor
        s2=sqrt(s2)
        list+=GetWavesDataFolder(s1,2)+";"+GetWavesDataFolder(s2,2)+";"
    endif
    return list
End

Function BL2ShowTable()
    NVAR/Z choice=root:BL2:Lists:tableChoice
    Variable kind=0
    if(NVAR_Exists(choice))
        kind=choice
    endif
    Wave Set=root:BL2:Set
    if(Set[%Page]==6)
        kind=5
    endif
    return BL2TableWindow(kind)
End

Function BL2TableWindow(Variable kind)
    Wave Set=root:BL2:Set
    BL2Status("Making the table ...")
    if(BL2TableOpen(kind,Set[%Series],0))
        BL2Status(StringFromList(Set[%Page],BL2PageHints,"~"))
        return BL2Fail("There is nothing to put into this table yet.")
    endif
    BL2Status(BL2TableTitle(kind,Set[%Series])+" is open. Edit, sort or copy it like any other Igor table.")
    return 0
End

Function/S BL2TableTitle(Variable kind,Variable series)
    Wave Set=root:BL2:Set
    String title=StringFromList(kind,BL2TableNames)
    if(BL2OneSeries(kind))
        title="Series "+num2istr(series)+",  "+LowerStr(title[0])+ReplaceString(" of this series",title[1,Inf],"")
    endif
    if(kind==3 || (kind>=5 && kind<=8) || kind==12)
        title+=",  "+BL2MethodName(Set[%Method])
    endif
    return title
End

// Open the table of one series. A hidden table is in the menu Windows > Tables.
Function BL2TableOpen(Variable kind,Variable series,Variable hidden)
    Wave Set=root:BL2:Set
    NVAR changes=root:BL2:changes
    Variable keep=Set[%Series],i
    Set[%Series]=series
    String list=BL2MakeTable(kind),name="BL2Table_"+BL2TableName(kind,series),title=BL2TableTitle(kind,series),path
    if(ItemsInList(list)>0)
        BL2NoteAll()
        BL2NoteTable(kind,BL2TableFolder(kind))
    endif
    Set[%Series]=keep
    if(ItemsInList(list)==0)
        return -1
    endif
    KillWindow/Z $name
    Edit/HIDE=(hidden)/K=1/N=$name/W=(70,90,1070,560) as title
    for(i=0;i<ItemsInList(list);i+=1)
        path=StringFromList(i,list)
        if(WaveType($path,1)==2)
            Wave/T words=$path
            AppendToTable/W=$name words
        else
            Wave w=$path
            AppendToTable/W=$name w
        endif
    endfor
    ModifyTable/W=$name format(Point)=1,font="Arial",size=11
    if(!hidden)
        BL2TableWide(name)
    endif
    // Igor takes only one userdata in a command.
    SetWindow $name,userdata(kind)=num2istr(kind)
    SetWindow $name,userdata(series)=num2istr(series)
    SetWindow $name,userdata(changes)=num2istr(changes)
    SetWindow $name,hook(fresh)=BL2TableHook
    return 0
End

// Columns wide enough for the file names, but without a long wait for large tables.
Function BL2TableWide(String name)
    if(cmpstr(GetUserData(name,"","wide"),"1"))
        ModifyTable/W=$name autosize={0,0,-1,0.03,3}
        SetWindow $name,userdata(wide)="1"
    endif
    return 0
End

// A table takes the present settings when it comes to the front.
Function BL2TableHook(hs)
    STRUCT WMWinHookStruct &hs
    if(hs.eventCode==0)
        BL2TableFresh(hs.winName)
        BL2TableWide(hs.winName)
    endif
    return 0
End

Function BL2TableFresh(String name)
    Wave Set=root:BL2:Set
    NVAR changes=root:BL2:changes
    Variable kind=str2num(GetUserData(name,"","kind")),series=str2num(GetUserData(name,"","series")),keep=Set[%Series]
    if(numtype(kind)!=0 || str2num(GetUserData(name,"","changes"))==changes)
        return 0
    endif
    if(BL2OneSeries(kind) && BL2SeriesRow(series)<0)
        return 0
    endif
    Set[%Series]=series
    String list=BL2MakeTable(kind)
    DoWindow/T $name,BL2TableTitle(kind,series)
    Set[%Series]=keep
    SetWindow $name,userdata(changes)=num2istr(changes)
    return ItemsInList(list)
End

// The series of the runs that were read
Function/WAVE BL2SeriesOf(Wave chosen)
    Wave ps=root:BL2:Files:pSeries
    Make/FREE/D/N=0 list
    Variable i,n=0
    // The runs are sorted by series.
    for(i=0;i<numpnts(chosen);i+=1)
        if(i==0 || ps[chosen[i]]!=ps[chosen[max(i-1,0)]])
            Redimension/N=(n+1) list
            list[n]=ps[chosen[i]]
            n+=1
        endif
    endfor
    return list
End

// After reading, every new series gets its own tables, and the summary gets a new row.
Function BL2SeriesTables(Wave list)
    Wave no=root:BL2:SerNo
    Variable i
    for(i=0;i<numpnts(list);i+=1)
        if(BL2SeriesRow(list[i])<0)
            continue
        endif
        BL2TableOpen(1,list[i],1)
        if(BL2HasNeutrons(list[i]))
            BL2TableOpen(2,list[i],1)
        endif
        if(BL2HasProtons(list[i]))
            BL2TableOpen(0,list[i],1)
        endif
    endfor
    if(numpnts(no)>0)
        BL2TableOpen(3,no[0],1)
    endif
    return 0
End

// Tables hold on to their waves. Close them before the waves go.
Function BL2CloseTables()
    String list=WinList("BL2Table*",";","WIN:2")
    Variable i
    for(i=0;i<ItemsInList(list);i+=1)
        KillWindow/Z $(StringFromList(i,list))
    endfor
    return 0
End

Function BL2SaveTableDialog()
    NVAR choice=root:BL2:Lists:tableChoice
    Wave Set=root:BL2:Set
    String list,name=BL2TableName(choice,Set[%Series])
    Variable ref
    list=BL2MakeTable(choice)
    if(ItemsInList(list)==0)
        return BL2Fail("There is nothing to put into this table yet.")
    endif
    String filters="Comma separated table (*.csv):.csv;Igor text (*.itx):.itx;"
    Open/D/F=filters/M="Save the table" ref as name+".csv"
    String path=S_fileName
    if(strlen(path)==0)
        return -1
    endif
    BL2WriteTable(list,path)
    BL2Status("The table is saved as "+ParseFilePath(0,path,":",1,0)+".")
    return 0
End

// Write waves as columns with their names in the first line, or as an Igor text file.
Function BL2WriteTable(String list,String path)
    if(ItemsInList(list)==0)
        return -1
    endif
    if(GrepString(path,"(?i)[.]itx$"))
        Save/O/T/M="\n"/B list as path
    else
        Save/O/J/W/E=0/M="\n"/DLIM=","/B list as path
    endif
    return 0
End

// What a column means, with its unit, for axis names.
StrConstant BL2Words1="event_run:Run number;event_row:Event of the file;event_stamp:Time stamp (s);spec_energy:Spec amp height (a.u.);spec_energy_kev:Proton energy, spec amp maximum (keV);spec_time:Spec amp maximum (sample);spec_time_us:Arrival time, spec amp maximum (µs);spec_baseline:Spec amp baseline (a.u.);spec_peak:Largest spec amp sample (a.u.);spec_noise:Spec amp noise, RMS (a.u.);spec_snr:Spec amp signal to noise;spec_fwhm:Full width at half height (samples);spec_protons:Protons, spec amp maximum;"
StrConstant BL2Words2="gauss_energy:Gaussian height (a.u.);gauss_energy_kev:Proton energy, Gaussian fit (keV);gauss_time:Center of the Gaussian (sample);gauss_time_us:Arrival time, Gaussian fit (µs);gauss_width:Width of the Gaussian (samples);gauss_baseline:Baseline of the Gaussian fit (a.u.);gauss_energy_sd:Uncertainty of the height (a.u.);gauss_time_sd:Uncertainty of the center (samples);gauss_fwhm:Gaussian full width at half height (samples);gauss_area:Area of the Gaussian (a.u. samples);gauss_rmse:RMS distance from the fit (a.u.);gauss_r2:R² of the Gaussian fit;gauss_chi2_dof:χ²/dof of the Gaussian fit;gauss_steps:Steps of the fit;gauss_protons:Protons, Gaussian fit;"
StrConstant BL2Words3="trap_energy:Trapezoid height (a.u.);trap_energy_kev:Proton energy, trapezoid filter (keV);trap_time:Preamp step (sample);trap_time_us:Arrival time, trapezoid filter (µs);trap_baseline:Preamp baseline (a.u.);trap_noise:Preamp noise, RMS (a.u.);trap_filter_noise:Noise of the energy filter (a.u.);trap_snr:Trapezoid signal to noise;trap_drift:Slope of the preamp baseline (a.u. per sample);trap_undershoot:Lowest value after the pulse (a.u.);trap_pulses:Separate steps in the preamp;trap_gap:Time between two steps (samples);trap_rising:Slope of the rising leg;trap_falling:Slope of the falling leg;trap_flat:Slope of the flat top;trap_protons:Protons, trapezoid filter;"
StrConstant BL2Words4="run:Run number;events:Events in the run;openings:Trap openings;neutrons:Alphas + tritons;electrodes:Central electrodes;length_cm:Trap length (cm);trap_ms:Trapping time (ms);protons_poisson:Protons, Poisson counting;protons_direct:Protons, direct counting;ratio_poisson:Proton rate / neutron rate;ratio_direct:Proton rate / neutron rate, direct counting;detector:Detector;ratio:Alphas / tritons;sigmas:(Alphas − tritons) / uncertainty;monitor:Alphas + tritons;proton_file_mb:Size of the proton file (MB);neutron_file_mb:Size of the neutron file (MB);events_in_file:Events in the proton file;proton_files_mb:Size of the proton files (MB);neutron_files_mb:Size of the neutron files (MB);peak:Single-proton peak (a.u.);series:Series number;poisson:Protons, Poisson counting;direct:Protons, direct counting;net:Signal minus background;signal:Events in the signal window;background:Events in the background window;"

StrConstant BL2Words5="grounded_electrodes:Grounded electrodes;trap_length_cm:Trap length (cm);trap_time_ms:Trapping time (ms);total_trap_time_s:Total trapping time (s);neutron_time_s:Neutron counting time (s);signal_counts:Events in the signal window;background_counts:Events in the background window;protons_net:Signal minus background;protons_per_opening:Protons for one opening;alphas_tritons:Alphas + tritons;ratio_net:Proton rate / neutron rate, not Poisson corrected;peak_kev:Single-proton peak (keV);peak_sigma_kev:Width σ of the proton peak (keV);runs_counted:Runs in the count;"

Function/S BL2ColumnText(String name)
    String text=StringByKey(name,BL2Words1)
    if(strlen(text)==0)
        text=StringByKey(name,BL2Words2)
    endif
    if(strlen(text)==0)
        text=StringByKey(name,BL2Words3)
    endif
    if(strlen(text)==0)
        text=StringByKey(name,BL2Words4)
    endif
    if(strlen(text)==0 && GrepString(name,"^(spec|gauss|trap)_"))
        // A count of one method in the table of the runs.
        String mt=StringFromList(0,name,"_"),rest=name[strlen(mt)+1,strlen(name)-1]
        text=StringByKey(rest,BL2Words4)
        if(strlen(text))
            return text+",  "+BL2MethodWord(WhichListItem(mt,BL2Tags))
        endif
    endif
    if(strlen(text)==0)
        text=ReplaceString("_",name," ")
        text=UpperStr(text[0])+text[1,strlen(text)-1]
    endif
    return text
End

// Figures of your own

// Open the plot of the panel as a graph. The graph has its own copy of the waves, so it
// stays as it is when the analysis changes.
Function BL2NewGraph(String key)
    SVAR now=root:BL2:plotKey
    if(strlen(key)==0)
        key=now
    endif
    BL2CleanFigures()
    Variable wide,high
    BL2PictureShape(wide,high)
    String name=BL2FreeFigure()
    DFREF v=BL2FigureFolder(name)
    Variable shift=20*mod(ItemsInList(WinList("BL2Fig*",";","WIN:1")),12)
    Display/K=1/N=$name/W=(120+shift,60+shift,120+shift+wide,60+shift+high) as BL2PlotTitle(key)
    String problem=BL2DrawPlot(key,name,v,1)
    if(strlen(problem))
        KillWindow/Z $name
        return BL2Fail(problem)
    endif
    SetWindow $name,userdata(bl2)=key
    BL2Status("The graph "+name+" is ready. Double-click any part of it, or use BL2 > Edit the front graph.")
    return 0
End

Function/S BL2FreeFigure()
    NVAR count=root:BL2:plotCount
    String name
    do
        count+=1
        name="BL2Fig"+num2istr(count)
    while(WinType(name)!=0 || DataFolderExists("root:BL2:Figures:"+name))
    return name
End

Function/DF BL2FigureFolder(String name)
    NewDataFolder/O root:BL2:Figures
    NewDataFolder/O $("root:BL2:Figures:"+name)
    DFREF v=$("root:BL2:Figures:"+name)
    return v
End

// Waves of graphs that were closed.
Function BL2CleanFigures()
    if(!DataFolderExists("root:BL2:Figures"))
        return 0
    endif
    DFREF d=root:BL2:Figures
    Variable i
    String name
    for(i=CountObjectsDFR(d,4)-1;i>=0;i-=1)
        name=GetIndexedObjNameDFR(d,4,i)
        if(WinType(name)==0)
            KillDataFolder/Z $("root:BL2:Figures:"+name)
        endif
    endfor
    return 0
End

// Width and height in points of the shape chosen on the last page.
Function BL2PictureShape(Variable &wide,Variable &high)
    Wave Set=root:BL2:Set
    wide=str2num(StringFromList(Set[%PictureSize],"820;960;640;600;"))
    high=str2num(StringFromList(Set[%PictureSize],"560;540;620;760;"))
    return 0
End

// Pictures

Function BL2SaveGraph(String g,String path)
    Wave Set=root:BL2:Set
    switch(Set[%PictureKind])
        case 0:
            SavePICT/O/WIN=$g/E=-5/RES=(Set[%PictureDPI]) as path
            break
        case 1:
            SavePICT/O/WIN=$g/E=-8 as path
            break
        case 2:
            SavePICT/O/WIN=$g/E=-9 as path
            break
    endswitch
    return V_flag
End

Function/S BL2PictureEnding()
    Wave Set=root:BL2:Set
    return StringFromList(Set[%PictureKind],".png;.pdf;.svg;")
End

// Draw one plot in a graph of its own, save it, and close the graph.
Function BL2PlotToFile(String key,String path)
    Variable wide,high,failed=1
    BL2PictureShape(wide,high)
    String name="BL2Picture"
    KillWindow/Z $name
    DFREF v=BL2FigureFolder(name)
    Display/K=1/N=$name/W=(120,60,120+wide,60+high)
    if(strlen(BL2DrawPlot(key,name,v,1))==0)
        DoUpdate/W=$name
        failed=BL2SaveGraph(name,path)
    endif
    KillWindow/Z $name
    KillDataFolder/Z root:BL2:Figures:BL2Picture
    return failed
End

Function BL2SavePlotDialog()
    SVAR key=root:BL2:plotKey
    Wave Set=root:BL2:Set
    Variable ref
    String filters="Pictures (*.png,*.pdf,*.svg):.png,.pdf,.svg;"
    Open/D/F=filters/M="Save this plot" ref as "BL2_"+num2istr(Set[%Series])+"_"+key+BL2PictureEnding()
    String path=S_fileName
    if(strlen(path)==0)
        return -1
    endif
    if(BL2PlotToFile(key,path))
        return BL2Fail("This plot could not be saved. The panel shows the reason if it cannot be drawn.")
    endif
    BL2Status("Saved "+ParseFilePath(0,path,":",1,0)+".")
    return 0
End

Function BL2SavePlotsDialog()
    Wave no=root:BL2:SerNo
    if(numpnts(no)==0)
        return BL2Fail("Read some files first.")
    endif
    NewPath/O/Q/M="Folder for the pictures" BL2pictures
    if(V_flag)
        return -1
    endif
    return BL2SavePlots(BL2PathFolder("BL2pictures"))
End

// All plots that the loaded data allow.
Function BL2SavePlots(String folder)
    Wave Set=root:BL2:Set
    String list=BL2AllPlots(),key,name
    Variable i,n=ItemsInList(list),done=0
    BL2ProgressOpen("Saving the plots")
    try
        for(i=0;i<n;i+=1)
            key=StringFromList(i,list)
            BL2ProgressStep(i/n,BL2PlotTitle(key))
            sprintf name,"%02d_%s_%d",i+1,key,Set[%Series]
            done+=BL2PlotToFile(key,folder+name+BL2PictureEnding())==0
        endfor
        AbortOnRTE
    catch
        Variable code=GetRTError(1)
        if(code)
            Print "BL2, plots: ",GetErrMessage(code,3)
        endif
    endtry
    BL2ProgressClose()
    BL2Status(num2istr(done)+" plots are saved in "+folder)
    return done
End

// Edit the front graph

Function/S BL2FrontGraph()
    return StringFromList(0,WinList("*",";","WIN:1"))
End

Function/S BL2ToolTraces()
    String g=BL2FrontGraph()
    if(strlen(g)==0)
        return "no graph;"
    endif
    String list=TraceNameList(g,";",1)
    return SelectString(strlen(list)>0,"no curve;",list)
End

Function BL2ToolsOpen()
    if(strlen(BL2FrontGraph())==0)
        return BL2Fail("Open a plot as a graph first.")
    endif
    DoWindow/F BL2Tools
    if(V_flag)
        return BL2ToolsFill()
    endif
    NewPanel/K=1/N=BL2Tools/W=(980,60,1340,730) as "BL2   |   Edit the front graph"
    DefaultGUIFont/W=BL2Tools all={"Arial",12,0},panel={"Arial",12,0}
    ModifyPanel/W=BL2Tools fixedSize=1,cbRGB=(60500,62200,63800)
    SetDrawLayer/W=BL2Tools UserBack
    SetDrawEnv/W=BL2Tools fillfgc=(3600,8800,15400),linethick=0
    DrawRect/W=BL2Tools 0,0,360,40
    SetDrawEnv/W=BL2Tools fillfgc=(4600,43000,40000),linethick=0
    DrawRect/W=BL2Tools 0,0,6,40
    TitleBox which,win=BL2Tools,pos={16,11},frame=0,title="Graph",fSize=14,fStyle=1,fColor=(65535,65535,65535)
    BL2ToolCard("words","Title and axis names",48,196)
    BL2ToolText("title1","Title",70)
    BL2ToolText("title2","Second line",94)
    BL2ToolText("left1","Left axis",118)
    BL2ToolText("bottom1","Bottom axis",142)
    BL2ToolButton("useWords","Use these names",186,166,160)
    BL2ToolCard("range","Axes",202,302)
    BL2ToolNumber("x1","Bottom from",16,224,150)
    BL2ToolNumber("x2","to",174,224,90)
    CheckBox logX,win=BL2Tools,pos={280,226},title="log",fSize=12,value=0
    BL2ToolNumber("y1","Left     from",16,248,150)
    BL2ToolNumber("y2","to",174,248,90)
    CheckBox logY,win=BL2Tools,pos={280,250},title="log",fSize=12,value=0
    CheckBox grid1,win=BL2Tools,pos={16,277},title="Grid",fSize=12,value=0
    BL2ToolButton("autoRange","Full range",80,272,96)
    BL2ToolButton("useRange","Use these axes",186,272,160)
    BL2ToolCard("curve","One curve",308,408)
    PopupMenu trace1,win=BL2Tools,pos={16,330},size={330,20},bodyWidth=330,fSize=12,value=#"BL2ToolTraces()",mode=1
    PopupMenu color1,win=BL2Tools,pos={16,356},size={60,20},bodyWidth=60,fSize=12,value=#"\"*COLORPOP*\"",popColor=(4626,14649,46517)
    PopupMenu look1,win=BL2Tools,pos={84,356},size={132,20},bodyWidth=132,fSize=12,value=#"\"As it is;Line;Markers;Line and markers;Steps;\"",mode=1
    BL2ToolNumber("thick1","Thickness",224,357,122)
    BL2ToolNumber("marker1","Marker",16,382,100)
    BL2ToolNumber("msize1","Size",124,382,74)
    SetVariable thick1,win=BL2Tools,value=_NUM:2,limits={0,10,0.5}
    SetVariable marker1,win=BL2Tools,value=_NUM:19,limits={0,62,1}
    SetVariable msize1,win=BL2Tools,value=_NUM:3,limits={0,20,0.5}
    BL2ToolButton("useCurve","Change it",246,379,100)
    BL2ToolCard("area","Highlight an area or a line",414,516)
    PopupMenu along,win=BL2Tools,pos={16,436},size={110,20},bodyWidth=110,fSize=12,value=#"\"Bottom axis;Left axis;\"",mode=1
    BL2ToolNumber("from1","from",134,437,104)
    BL2ToolNumber("to1","to",246,437,100)
    PopupMenu color2,win=BL2Tools,pos={16,462},size={60,20},bodyWidth=60,fSize=12,value=#"\"*COLORPOP*\"",popColor=(0,35466,24158)
    BL2ToolNumber("strength","Strength %",84,463,130)
    SetVariable strength,win=BL2Tools,value=_NUM:20,limits={1,100,5}
    SetVariable name1,win=BL2Tools,pos={222,463},size={124,20},title="Name",fSize=12,value=_STR:""
    BL2ToolButton("addArea","Color the area",16,488,120)
    BL2ToolButton("addLine","Line at the start",142,488,120)
    BL2ToolButton("noAreas","Clear",268,488,78)
    BL2ToolCard("note1","Text and key",522,604)
    SetVariable text1,win=BL2Tools,pos={16,544},size={250,20},title="Text",fSize=12,value=_STR:""
    BL2ToolNumber("size1","Size",272,544,74)
    SetVariable size1,win=BL2Tools,value=_NUM:14,limits={6,60,1}
    PopupMenu place1,win=BL2Tools,pos={16,570},size={120,20},bodyWidth=120,fSize=12,value=#"\"Top left;Top right;Bottom left;Bottom right;Middle;\"",mode=1
    BL2ToolButton("addText","Write it",142,568,80)
    BL2ToolButton("addKey","Key here",228,568,118)
    BL2ToolButton("shape","Shape of the last page",16,612,164)
    BL2ToolButton("picture","Save as a picture...",186,612,160)
    TitleBox hint,win=BL2Tools,pos={16,644},frame=0,fSize=11,fColor=(24000,27000,32000),title="Double-click any part of the graph for all of Igor's options."
    return BL2ToolsFill()
End

Function BL2ToolCard(String name,String text,Variable y0,Variable y1)
    SetDrawLayer/W=BL2Tools UserBack
    SetDrawEnv/W=BL2Tools fillfgc=(65535,65535,65535),linefgc=(53000,56500,59500),linethick=1,rounding=10
    DrawRRect/W=BL2Tools 8,y0,352,y1
    TitleBox $name,win=BL2Tools,pos={16,y0+4},frame=0,title=text,fSize=11,fStyle=1,fColor=(3000,26000,27000)
    return 0
End

Function BL2ToolText(String name,String text,Variable y0)
    SetVariable $name,win=BL2Tools,pos={16,y0},size={330,20},bodyWidth=250,title=text,fSize=12,value=_STR:""
    return 0
End

Function BL2ToolNumber(String name,String text,Variable x0,Variable y0,Variable wide)
    SetVariable $name,win=BL2Tools,pos={x0,y0},size={wide,20},title=text,fSize=12,limits={-Inf,Inf,0},value=_NUM:0,format="%.6g"
    return 0
End

Function BL2ToolButton(String name,String text,Variable x0,Variable y0,Variable wide)
    Button $name,win=BL2Tools,pos={x0,y0},size={wide,24},title=text,fSize=12,proc=BL2ToolProc
    return 0
End

Function BL2ToolValue(String name)
    ControlInfo/W=BL2Tools $name
    return V_Value
End

Function/S BL2ToolString(String name)
    ControlInfo/W=BL2Tools $name
    return S_Value
End

// Put what the front graph has now into the fields.
Function BL2ToolsFill()
    String g=BL2FrontGraph(),axes=AxisList(g)
    TitleBox which,win=BL2Tools,title="Graph  "+g
    if(WhichListItem("bottom",axes)>=0)
        GetAxis/W=$g/Q bottom
        SetVariable x1,win=BL2Tools,value=_NUM:V_min
        SetVariable x2,win=BL2Tools,value=_NUM:V_max
        CheckBox logX,win=BL2Tools,value=NumberByKey("log(x)",AxisInfo(g,"bottom"),"=")==1
    endif
    if(WhichListItem("left",axes)>=0)
        GetAxis/W=$g/Q left
        SetVariable y1,win=BL2Tools,value=_NUM:V_min
        SetVariable y2,win=BL2Tools,value=_NUM:V_max
        CheckBox logY,win=BL2Tools,value=NumberByKey("log(x)",AxisInfo(g,"left"),"=")==1
    endif
    PopupMenu trace1,win=BL2Tools,value=#"BL2ToolTraces()",mode=1
    return 0
End

Function BL2ToolProc(ba) : ButtonControl
    STRUCT WMButtonAction &ba
    if(ba.eventCode!=2)
        return 0
    endif
    String g=BL2FrontGraph()
    if(strlen(g)==0)
        return BL2Fail("Open a plot as a graph first.")
    endif
    return BL2ToolUse(ba.ctrlName,g)
End

Function BL2ToolUse(String what,String g)
    String axes=AxisList(g),text,axis,tn
    Variable a,b,c,d,red,green,blue
    strswitch(what)
        case "useWords":
            text=BL2ToolString("title1")
            if(strlen(text)+strlen(BL2ToolString("title2")))
                TextBox/W=$g/C/N=title/F=0/B=1/E/A=MT "\\JC\\F'Arial'\\Z18\\f01"+text+"\\f00\r\\JC\\Z13\\K(26000,28000,32000)"+BL2ToolString("title2")
            endif
            text=BL2ToolString("left1")
            if(strlen(text) && WhichListItem("left",axes)>=0)
                Label/W=$g left "\\F'Arial'"+text
            endif
            text=BL2ToolString("bottom1")
            if(strlen(text) && WhichListItem("bottom",axes)>=0)
                Label/W=$g bottom "\\F'Arial'"+text
            endif
            break
        case "useRange":
            if(WhichListItem("bottom",axes)>=0)
                a=BL2ToolValue("x1")
                b=BL2ToolValue("x2")
                c=BL2ToolValue("logX")
                if(a==b || (c && min(a,b)<=0))
                    return BL2Fail("A logarithmic axis needs numbers above zero, and the two ends must differ.")
                endif
                ModifyGraph/W=$g log(bottom)=c,grid(bottom)=2*BL2ToolValue("grid1"),gridRGB(bottom)=(52000,54000,57000)
                SetAxis/W=$g bottom a,b
            endif
            if(WhichListItem("left",axes)>=0)
                a=BL2ToolValue("y1")
                b=BL2ToolValue("y2")
                c=BL2ToolValue("logY")
                if(a==b || (c && min(a,b)<=0))
                    return BL2Fail("A logarithmic axis needs numbers above zero, and the two ends must differ.")
                endif
                ModifyGraph/W=$g log(left)=c,grid(left)=2*BL2ToolValue("grid1"),gridRGB(left)=(52000,54000,57000)
                SetAxis/W=$g left a,b
            endif
            break
        case "autoRange":
            SetAxis/W=$g/A
            DoUpdate/W=$g
            return BL2ToolsFill()
        case "useCurve":
            tn=BL2ToolString("trace1")
            if(WhichListItem(tn,TraceNameList(g,";",1))<0)
                return BL2Fail("Choose a curve of the front graph.")
            endif
            ControlInfo/W=BL2Tools color1
            red=V_Red
            green=V_Green
            blue=V_Blue
            ModifyGraph/W=$g rgb($tn)=(red,green,blue),lsize($tn)=limit(BL2ToolValue("thick1"),0,10),marker($tn)=BL2ToolValue("marker1"),msize($tn)=BL2ToolValue("msize1")
            a=BL2ToolValue("look1")
            if(a>1)
                ModifyGraph/W=$g mode($tn)=str2num(StringFromList(a-2,"0;3;4;6;"))
            endif
            break
        case "addArea":
        case "addLine":
            axis=SelectString(BL2ToolValue("along")==1,"left","bottom")
            if(WhichListItem(axis,axes)<0)
                return BL2Fail("The graph has no "+axis+" axis.")
            endif
            ControlInfo/W=BL2Tools color2
            red=V_Red
            green=V_Green
            blue=V_Blue
            BL2Highlight(g,axis,BL2ToolValue("from1"),BL2ToolValue("to1"),red,green,blue,BL2ToolValue("strength")/100,BL2ToolString("name1"),cmpstr(what,"addLine")==0)
            break
        case "noAreas":
            SetDrawLayer/W=$g/K UserAxes
            SetDrawLayer/W=$g UserFront
            break
        case "addText":
            text=BL2ToolString("text1")
            if(strlen(text)==0)
                return BL2Fail("Write the text first.")
            endif
            sprintf tn,"%02d",limit(BL2ToolValue("size1"),6,60)
            TextBox/W=$g/F=0/B=1/A=$(StringFromList(BL2ToolValue("place1")-1,"LT;RT;LB;RB;MC;"))/X=4/Y=4 "\\F'Arial'\\Z"+tn+text
            break
        case "addKey":
            Legend/W=$g/C/N=key/J/F=0/B=1/A=$(StringFromList(BL2ToolValue("place1")-1,"LT;RT;LB;RB;MC;"))/X=4/Y=4 BL2KeyText(g)
            break
        case "shape":
            BL2PictureShape(a,b)
            GetWindow $g,wsize
            MoveWindow/W=$g V_left,V_top,V_left+a,V_top+b
            break
        case "picture":
            Variable ref
            String filters="Pictures (*.png,*.pdf,*.svg):.png,.pdf,.svg;"
            Open/D/F=filters/M="Save this graph" ref as g+BL2PictureEnding()
            if(strlen(S_fileName))
                BL2SaveGraph(g,S_fileName)
            endif
            break
    endswitch
    return 0
End

// One line of the key for every curve, without the fills under the steps.
Function/S BL2KeyText(String g)
    String list=TraceNameList(g,";",1),tn,text=""
    Variable i
    for(i=0;i<ItemsInList(list);i+=1)
        tn=StringFromList(i,list)
        if(GrepString(tn,"_fill$"))
            continue
        endif
        text+=SelectString(strlen(text)>0,"","\r")+"\\s("+tn+") "+UpperStr(tn[0])+ReplaceString("_",tn[1,strlen(tn)-1]," ")
    endfor
    return text
End

// Areas and lines of your own go to the layer UserAxes, so they can be cleared without
// touching the windows and bands that the plot has already.
Function BL2Highlight(String g,String axis,Variable a,Variable b,Variable red,Variable green,Variable blue,Variable part,String text,Variable line)
    Variable across=cmpstr(axis,"bottom")==0
    SetDrawLayer/W=$g UserAxes
    if(across)
        SetDrawEnv/W=$g xcoord=bottom,ycoord=prel,fillfgc=(red,green,blue,65535*limit(part,0,1)),linefgc=(red,green,blue),linethick=2*line,dash=3*line
        if(line)
            DrawLine/W=$g a,0,a,1
        else
            DrawRect/W=$g a,0,b,1
        endif
    else
        SetDrawEnv/W=$g xcoord=prel,ycoord=left,fillfgc=(red,green,blue,65535*limit(part,0,1)),linefgc=(red,green,blue),linethick=2*line,dash=3*line
        if(line)
            DrawLine/W=$g 0,a,1,a
        else
            DrawRect/W=$g 0,a,1,b
        endif
    endif
    if(strlen(text))
        Variable at=line ? a : (a+b)/2
        if(across)
            SetDrawEnv/W=$g xcoord=bottom,ycoord=prel,textxjust=(line ? 0 : 1),textyjust=2,fname="Arial",fsize=13,textrgb=(red,green,blue)
            DrawText/W=$g at,0.02,SelectString(line,"","  ")+text
        else
            SetDrawEnv/W=$g xcoord=prel,ycoord=left,textxjust=0,textyjust=(line ? 0 : 1),fname="Arial",fsize=13,textrgb=(red,green,blue)
            DrawText/W=$g 0.02,at,text
        endif
    endif
    SetDrawLayer/W=$g UserFront
    return 0
End

// The menu of the box that you draw in a graph with the mouse

Function BL2FromBox(String what)
    GetMarquee/Z
    String g=S_marqueeWin,key
    if(V_flag==0 || strlen(g)==0)
        return 0
    endif
    String axes=AxisList(g)
    if(WhichListItem("bottom",axes)<0 || WhichListItem("left",axes)<0)
        return BL2Fail("Draw the box in a graph with a left and a bottom axis.")
    endif
    GetMarquee/K/W=$g left,bottom
    Variable x1=min(V_left,V_right),x2=max(V_left,V_right),y1=min(V_top,V_bottom),y2=max(V_top,V_bottom)
    if(GrepString(g,"^BL2Panel"))
        SVAR now=root:BL2:plotKey
        key=now
    else
        key=GetUserData(g,"","bl2")
    endif
    return BL2UseBox(what,g,key,x1,x2,y1,y2)
End

Function BL2UseBox(String what,String g,String key,Variable x1,Variable x2,Variable y1,Variable y2)
    Wave Set=root:BL2:Set
    Variable m=Set[%Method],red=0,green=35466,blue=24158
    String problem="",text=""
    strswitch(what)
        case "signal":
        case "background":
            Variable a=x1,b=x2
            if(GrepString(key,"^map"))
                a=y1
                b=y2
            elseif(cmpstr(key,"timing")!=0)
                return BL2Fail("Draw the box in the arrival time spectrum or in the map of time against energy.")
            endif
            Duplicate/FREE Set,keep
            if(cmpstr(what,"signal")==0)
                BL2PutOf("SigA",m,round(BL2TimeSample(a)))
                BL2PutOf("SigB",m,round(BL2TimeSample(b)))
            else
                BL2PutOf("BkgA",m,round(BL2TimeSample(a)))
                BL2PutOf("BkgB",m,round(BL2TimeSample(b)))
            endif
            problem=BL2WindowProblem(m)
            if(strlen(problem))
                Set=keep
                return BL2Fail(problem)
            endif
            BL2Touch()
            return BL2Update()
        case "cut":
            if(WhichListItem(key,"map;map_side;energy;net;")<0)
                return BL2Fail("Draw the box in an energy spectrum or in the map of time against energy.")
            endif
            // Four digits are enough for a box that is drawn by hand.
            String digits=StringFromList(Set[%EnergyUnit],"%.4g;%.0f;%.4g;")
            BL2PutOf("CutLow",m,max(0,str2num(BL2Cell(x1,digits)))/BL2EnergyScale(m))
            BL2PutOf("CutHigh",m,str2num(BL2Cell(x2,digits))/BL2EnergyScale(m))
            BL2PutOf("Cut",m,BL2CutKind(m))
            BL2Touch()
            BL2Update()
            return BL2CutHint()
        case "band":
            if(WhichListItem(key,"map;map_side;energy;net;")<0)
                return BL2Fail("Draw the box in an energy spectrum or in the map of time against energy.")
            endif
            Variable number=1
            x1=max(0,str2num(BL2Cell(x1,BL2EnergyFormat())))
            x2=str2num(BL2Cell(x2,BL2EnergyFormat()))
            Prompt number,"Number of protons in this band",popup,"1;2;3;4;5;6;7;8;"
            DoPrompt "Energies from "+BL2Cell(x1,BL2EnergyFormat())+" to "+BL2Cell(x2,BL2EnergyFormat())+" "+BL2EnergyShort(),number
            if(V_flag)
                return -1
            endif
            BL2SetBand(number,BL2InKeV(x1,m),BL2InKeV(x2,m))
            return BL2BandOpen()
        case "list":
            return BL2ListBox(key,x1,x2,y1,y2)
        case "area":
        case "tall":
        case "text":
            if(GrepString(g,"^BL2Panel"))
                return BL2Fail("Press Open as a graph first. The plot in the panel is drawn again after every change.")
            endif
            Prompt text,"Text on the graph"
            Variable choice=3
            Prompt choice,"Color",popup,"blue;red;green;orange;purple;brown;pink;gray;"
            DoPrompt "BL2",text,choice
            if(V_flag)
                return -1
            endif
            BL2Rgb(StringFromList(choice-1,"blue;red;green;orange;purple;brown;pink;gray;"),red,green,blue)
            if(cmpstr(what,"tall")==0)
                return BL2Highlight(g,"bottom",x1,x2,red,green,blue,0.2,text,0)
            endif
            SetDrawLayer/W=$g UserAxes
            if(cmpstr(what,"area")==0)
                SetDrawEnv/W=$g xcoord=bottom,ycoord=left,fillfgc=(red,green,blue,13000),linefgc=(red,green,blue),linethick=1.5
                DrawRect/W=$g x1,y2,x2,y1
            endif
            if(strlen(text))
                SetDrawEnv/W=$g xcoord=bottom,ycoord=left,textxjust=0,textyjust=0,fname="Arial",fsize=14,textrgb=(red,green,blue)
                DrawText/W=$g x1,y2,text
            endif
            SetDrawLayer/W=$g UserFront
            return 0
    endswitch
    return 0
End

// Table of the events inside the box. The first one opens on the Waveforms page.
Function BL2ListBox(String key,Variable x1,Variable x2,Variable y1,Variable y2)
    Wave Set=root:BL2:Set
    Variable series=Set[%Series],m=Set[%Method],scale=BL2EnergyScale(m)
    if(WhichListItem(key,"map;map_side;timing;energy;net;")<0 || !BL2HasProtons(series))
        return BL2Fail("Draw the box in the map, in the arrival time spectrum or in an energy spectrum.")
    endif
    BL2NeedCount(m)
    BL2EventWaves(series)
    DFREF sd=BL2Folder(series)
    String mt=BL2Tag(m)
    Wave e=sd:$(mt+"_energy"),when=sd:$(mt+"_time"),kev=sd:$(mt+"_energy_kev"),us=sd:$(mt+"_time_us"),band=sd:$(mt+"_protons"),win=sd:$(mt+"_window"),er=sd:event_run,ew=sd:event_row,ei=sd:event_index,rc=sd:run_counted
    Variable e1=-Inf,e2=Inf,t1=-Inf,t2=Inf,n=numpnts(e)
    if(GrepString(key,"^map"))
        t1=BL2TimeSample(y1)
        t2=BL2TimeSample(y2)
    endif
    if(cmpstr(key,"timing")==0)
        t1=BL2TimeSample(x1)
        t2=BL2TimeSample(x2)
    else
        e1=x1/scale
        e2=x2/scale
    endif
    Make/FREE/D/N=(n) row=p
    Extract/FREE row,mine,rc[ei[p]] && e[p]>=e1 && e[p]<=e2 && when[p]>=t1 && when[p]<=t2
    if(numpnts(mine)==0)
        return BL2Fail("There is no event in this box.")
    endif
    KillWindow/Z BL2TableBox
    DFREF tf=BL2TableFolder(0)
    Make/O/D/N=(numpnts(mine)) tf:event/WAVE=a=mine[p]+1,tf:run/WAVE=b=er[mine[p]],tf:row/WAVE=c=ew[mine[p]]+1,tf:energy_kev/WAVE=d=kev[mine[p]],tf:energy_au/WAVE=d2=e[mine[p]],tf:time_us/WAVE=f=us[mine[p]],tf:time_sample/WAVE=f2=when[mine[p]],tf:protons/WAVE=g=band[mine[p]],tf:in_window/WAVE=h=win[mine[p]]
    Edit/K=1/N=BL2TableBox/W=(120,120,920,520) a,b,c,d,d2,f,f2,g,h as num2istr(numpnts(mine))+" events in the box"
    Set[%Event]=mine[0]
    BL2RefreshControls()
    BL2Status(num2istr(numpnts(mine))+" events are in the box. The Waveforms page starts with the first of them.")
    return numpnts(mine)
End

// Plot any waves of the analysis

StrConstant BL2Sources="Every event of this series;Runs of this series;Neutron counts of this series;Summary, one row for each series;"

Function/S BL2SourceList()
    return BL2Sources
End

Function BL2CustomSource()
    ControlInfo/W=BL2Custom source
    return V_Value-1
End

// Numeric columns of the chosen table.
Function/S BL2CustomColumns()
    Variable kind=BL2CustomSource(),i
    String list=BL2MakeTable(kind),out="",last="",path,name
    for(i=0;i<ItemsInList(list);i+=1)
        path=StringFromList(i,list)
        name=ParseFilePath(0,path,":",1,0)
        if(WaveType($path,1)!=1 || (kind<3 && cmpstr(name,"series")==0))
            continue
        endif
        // The numbers about the files come after the numbers about protons and neutrons.
        if(GrepString(name,"_mb$|^events_in_|_files$"))
            last+=name+";"
        else
            out+=name+";"
        endif
    endfor
    out+=last
    return SelectString(strlen(out)>0,"no column;",out)
End

Function/S BL2CustomColumnsX()
    return "position in the table;"+BL2CustomColumns()
End

Function/S BL2CustomColumnsE()
    return "none;"+BL2CustomColumns()
End

Function BL2CustomOpen()
    Wave no=root:BL2:SerNo
    if(numpnts(no)==0)
        return BL2Fail("Read some files first.")
    endif
    DoWindow/F BL2Custom
    if(V_flag)
        return 0
    endif
    NewPanel/K=1/N=BL2Custom/W=(200,120,620,560) as "BL2   |   Plot any waves"
    DefaultGUIFont/W=BL2Custom all={"Arial",12,0},panel={"Arial",12,0}
    ModifyPanel/W=BL2Custom fixedSize=1,cbRGB=(60500,62200,63800)
    SetDrawLayer/W=BL2Custom UserBack
    SetDrawEnv/W=BL2Custom fillfgc=(3600,8800,15400),linethick=0
    DrawRect/W=BL2Custom 0,0,420,40
    SetDrawEnv/W=BL2Custom fillfgc=(4600,43000,40000),linethick=0
    DrawRect/W=BL2Custom 0,0,6,40
    SetDrawEnv/W=BL2Custom fillfgc=(65535,65535,65535),linefgc=(53000,56500,59500),linethick=1,rounding=12
    DrawRRect/W=BL2Custom 10,50,410,392
    TitleBox head,win=BL2Custom,pos={18,11},frame=0,title="Plot any waves of the analysis",fSize=14,fStyle=1,fColor=(65535,65535,65535)
    PopupMenu source,win=BL2Custom,pos={24,62},size={372,20},bodyWidth=290,title="Data",fSize=12,value=#"BL2SourceList()",mode=1,proc=BL2CustomPopup
    PopupMenu look,win=BL2Custom,pos={24,90},size={372,20},bodyWidth=290,title="Plot",fSize=12,value=#"\"Histogram of one column;Points;Line;Line with points;Map of two columns;\"",mode=1
    PopupMenu columnY,win=BL2Custom,pos={24,118},size={372,20},bodyWidth=290,title="Column",fSize=12,value=#"BL2CustomColumns()",mode=1
    PopupMenu columnX,win=BL2Custom,pos={24,146},size={372,20},bodyWidth=290,title="Against",fSize=12,value=#"BL2CustomColumnsX()",mode=1
    PopupMenu columnE,win=BL2Custom,pos={24,174},size={372,20},bodyWidth=290,title="Errors",fSize=12,value=#"BL2CustomColumnsE()",mode=1
    PopupMenu only,win=BL2Custom,pos={24,202},size={372,20},bodyWidth=290,title="Events",fSize=12,value=#"BL2KindList()",mode=1
    SetVariable low,win=BL2Custom,pos={24,234},size={150,20},title="From",fSize=12,value=_NUM:NaN,limits={-Inf,Inf,0}
    SetVariable high,win=BL2Custom,pos={182,234},size={100,20},title="to",fSize=12,value=_NUM:NaN,limits={-Inf,Inf,0}
    SetVariable bins,win=BL2Custom,pos={290,234},size={106,20},title="Bins",fSize=12,value=_NUM:200,limits={2,5000,10}
    TitleBox hint,win=BL2Custom,pos={24,256},frame=0,fSize=11,fColor=(24000,27000,32000),title="NaN lets the data choose the range."
    PopupMenu color,win=BL2Custom,pos={24,280},size={150,20},bodyWidth=100,title="Color",fSize=12,value=#"\"blue;red;green;orange;purple;brown;pink;gray;\"",mode=1
    CheckBox logY,win=BL2Custom,pos={196,283},title="Logarithmic counts",fSize=12,value=0
    SetVariable title1,win=BL2Custom,pos={24,310},size={372,20},title="Title",fSize=12,value=_STR:""
    Button makeGraph,win=BL2Custom,pos={24,350},size={178,28},title="New graph",fSize=13,fStyle=1,fColor=(5300,28600,29600),valueColor=(2200,12000,17000),proc=BL2CustomButton
    Button addGraph,win=BL2Custom,pos={212,350},size={184,28},title="Add to the front graph",fSize=12,proc=BL2CustomButton
    TitleBox tip,win=BL2Custom,pos={18,402},frame=0,fSize=11,fColor=(24000,27000,32000),title="The waves are in root:BL2 of the Data Browser. Every graph keeps its own copy."
    return 0
End

Function BL2CustomPopup(pa) : PopupMenuControl
    STRUCT WMPopupAction &pa
    if(pa.eventCode==2)
        PopupMenu columnY,win=BL2Custom,value=#"BL2CustomColumns()",mode=1
        PopupMenu columnX,win=BL2Custom,value=#"BL2CustomColumnsX()",mode=1
        PopupMenu columnE,win=BL2Custom,value=#"BL2CustomColumnsE()",mode=1
        PopupMenu only,win=BL2Custom,disable=(pa.popNum==1 ? 0 : 2)
    endif
    return 0
End

Function BL2CustomButton(ba) : ButtonControl
    STRUCT WMButtonAction &ba
    if(ba.eventCode==2)
        BL2CustomPlot(cmpstr(ba.ctrlName,"addGraph")==0)
    endif
    return 0
End

Function BL2CustomNumber(String name)
    ControlInfo/W=BL2Custom $name
    return V_Value
End

Function/S BL2CustomText(String name)
    ControlInfo/W=BL2Custom $name
    return S_Value
End

Function/S BL2Short(Variable value)
    if(abs(value)>=10000)
        return BL2Big(value)
    endif
    return BL2Cell(value,"%.5g")
End

Function BL2CustomPlot(Variable add)
    Wave Set=root:BL2:Set
    Variable kind=BL2CustomSource(),look=BL2CustomNumber("look"),only=BL2CustomNumber("only")-1,i
    String nameY=BL2CustomText("columnY"),nameX=BL2CustomText("columnX"),nameE=BL2CustomText("columnE"),color=BL2CustomText("color"),title=BL2CustomText("title1")
    String list=BL2MakeTable(kind),folder=ParseFilePath(1,StringFromList(0,list),":",1,0),g,problem
    Wave/Z y0=$(folder+nameY)
    if(!WaveExists(y0))
        return BL2Fail("Choose a column.")
    endif
    if(look==5 && BL2CustomNumber("columnX")==1)
        return BL2Fail("A map needs a second column. Choose it in the menu Against.")
    endif
    if(add)
        g=BL2FrontGraph()
        if(strlen(g)==0 || look==5)
            return BL2Fail("Choose a graph with curves, or make a new graph.")
        endif
    else
        BL2CleanFigures()
        g=BL2FreeFigure()
    endif
    // Rows to use
    Variable n=numpnts(y0),low=BL2CustomNumber("low"),high=BL2CustomNumber("high"),bins=limit(round(BL2CustomNumber("bins")),2,5000)
    Make/FREE/D/N=(n) row=p,good=numtype(y0[p])==0
    if(kind==0 && only>0)
        DFREF sd=BL2Folder(Set[%Series])
        BL2NeedCount(Set[%Method])
        good=good[p] && BL2IsKind(sd,Set[%Method],only,p)
    endif
    Extract/FREE row,use,good[p]
    if(numpnts(use)==0)
        return BL2Fail("No row of this column fits the choices.")
    endif
    Make/FREE/D/N=(numpnts(use)) yy=y0[use[p]],xx=use[p]+1
    if(BL2CustomNumber("columnX")>1)
        Wave x0=$(folder+nameX)
        xx=x0[use[p]]
    endif
    // Without numbers, the range leaves out the last thousandth on each side.
    Variable a9=BL2Quantile(yy,0.001),b9=BL2Quantile(yy,0.999)
    if(numtype(low)!=0)
        low=max(WaveMin(yy),a9-0.15*(b9-a9))
    endif
    if(numtype(high)!=0)
        high=min(WaveMax(yy),b9+0.15*(b9-a9))
    endif
    if(high<=low)
        high=low+1
    endif
    NVAR count=root:BL2:plotCount
    String tn=CleanupName(nameY,0)
    if(add)
        // Keep the new waves next to those of the graph.
        tn=tn+"_"+num2istr(ItemsInList(TraceNameList(g,";",1)))
    else
        Variable wide,tall
        BL2PictureShape(wide,tall)
        Display/K=1/N=$g/W=(200,90,200+wide,90+tall) as "BL2, "+nameY
    endif
    DFREF v=BL2FigureFolder(g)
    String textY=BL2ColumnText(nameY),textX=SelectString(BL2CustomNumber("columnX")>1,"Position in the table",BL2ColumnText(nameX)),second
    second=StringFromList(kind,BL2Sources)
    if(kind<3)
        second=BL2SeriesName(Set[%Series])+",  "+LowerStr(second[0])+second[1,strlen(second)-1]
    endif
    if(kind==0 && only>0)
        second=BL2SeriesName(Set[%Series])+",  "+StringFromList(only,BL2KindList())
    endif
    if(look==1)
        Make/O/D/N=(bins) v:$tn/WAVE=h
        Histogram/B={low,(high-low)/bins,bins} yy,h
        if(BL2CustomNumber("logY"))
            h=h[p]>0 ? h[p] : NaN
        endif
        BL2Steps(g,h,tn,color,add ? 0 : 0.18,2,0)
        if(!add)
            if(BL2CustomNumber("logY"))
                ModifyGraph/W=$g log(left)=1
            else
                SetAxis/W=$g left 0,1.25*WaveMax(h)
            endif
            BL2AxisText(g,"left","Counts")
            BL2AxisText(g,"bottom",textY)
        endif
    elseif(look==5)
        Variable a0=WaveMin(xx),a1=WaveMax(xx),nb=min(bins,400)
        if(a1<=a0)
            a1=a0+1
        endif
        Variable top=BL2Hist2D(v,"CustomMap",xx,yy,a0,(a1-a0)/nb,nb,low,(high-low)/nb,nb)
        Wave image=v:CustomMap
        BL2Image(g,image,top,1,"Counts")
        BL2AxisText(g,"left",textY)
        BL2AxisText(g,"bottom",textX)
    else
        Duplicate/O yy,v:$tn/WAVE=y2
        Duplicate/O xx,v:$(tn+"_x")/WAVE=x2
        if(look==2)
            if(BL2CustomNumber("columnE")>1)
                Wave e0=$(folder+nameE)
                Make/O/D/N=(numpnts(use)) v:$(tn+"_e")/WAVE=e3=e0[use[p]]
                BL2Points(g,y2,x2,e3,tn,color,19,numpnts(use)>2000 ? 1 : 3)
            else
                BL2Points(g,y2,x2,$"",tn,color,19,numpnts(use)>2000 ? 1 : 3)
            endif
        else
            BL2Curve(g,y2,x2,tn,color,1.8,0)
            if(look==4)
                ModifyGraph/W=$g mode($tn)=4,marker($tn)=19,msize($tn)=3
            endif
        endif
        if(!add)
            SetAxis/W=$g/A/N=2 left
            SetAxis/W=$g/A/N=2 bottom
            BL2AxisText(g,"left",textY)
            BL2AxisText(g,"bottom",textX)
        endif
    endif
    if(add)
        Legend/W=$g/C/N=key/J/F=0/B=1/A=LT/X=3/Y=4 BL2KeyText(g)
    else
        if(strlen(title)==0)
            title=textY
            i=strsearch(title," (",0)
            if(i>0)
                title=title[0,i-1]
            endif
        endif
        BL2Frame(g,1,title,second)
        BL2Note(g,"RT",3,4,1,BL2Big(numpnts(yy))+" entries\rAverage "+BL2Cell(mean(yy),"%.5g")+"\rRMS "+BL2Cell(sqrt(variance(yy)),"%.4g"))
        SetWindow $g,userdata(bl2)="custom"
    endif
    return 0
End

// The map of time and energy as a surface that turns with the mouse. The commands go
// through Execute, so an Igor without 3-D graphics only gives a message here.
Function BL2Surface()
    Wave Set=root:BL2:Set
    Variable series=Set[%Series],m=Set[%Method]
    if(!BL2HasProtons(series) || !BL2HasMethod(m))
        return BL2Fail("Read proton files first.")
    endif
    String problem=BL2WindowProblem(m)
    if(strlen(problem))
        return BL2Fail(problem)
    endif
    DFREF sd=BL2Folder(series)
    Wave e=sd:$(BL2Tag(m)+"_energy"),when=sd:$(BL2Tag(m)+"_time")
    NewDataFolder/O root:BL2:Surface
    DFREF v=root:BL2:Surface
    KillWindow/Z BL2Surface3D
    // Cells of 1 keV and 10 samples with the usual settings.
    Variable a=BL2Of("SigA",m)-60,b=BL2Of("BkgB",m),scale=BL2EnergyScale(m),i,missed=0
    Variable wide=BL2FromKeV(Set[%EnergyNear]/100,m),tall=BL2TimeValue(10)-BL2TimeValue(0),rows=max(8,ceil((b-a)/10))
    Duplicate/FREE e,e1
    Duplicate/FREE when,t1
    e1=e[p]*scale
    t1=BL2TimeValue(when[p])
    BL2Hist2D(v,"SurfaceCounts",e1,t1,0,wide,65,BL2TimeValue(a),tall,rows)
    Wave cells=v:SurfaceCounts
    // One empty row of cells around the map closes the surface at its edges.
    Make/FREE/D/N=(67,rows+2) z0=0
    z0[1,65][1,rows]=numtype(cells[p-1][q-1])==0 ? log(cells[p-1][q-1]+1) : 0
    Variable high=max(WaveMax(z0),log(2))
    BL2SurfaceColors(v,z0,high)
    // The height is log(counts + 1). The ticks sit at 0, 1, 3, 10, 30 ... counts.
    Make/FREE/D/N=12 counts=p==0 ? 0 : 10^floor((p-1)/2)*(mod(p-1,2) ? 3 : 1)
    Extract/FREE counts,shown,log(counts[p]+1)<=high
    Variable n=numpnts(shown)
    Make/O/D/N=(n) v:HeightAt/WAVE=at=log(shown[p]+1)
    Make/O/T/N=(n) v:HeightText/WAVE=words=SelectString(shown[p]>0,"0",BL2Big(shown[p]))
    Variable x0=DimOffset(cells,0)-wide,x1=x0+66*wide,y0=DimOffset(cells,1)-tall,y1=y0+(rows+1)*tall
    Wave fine=v:Surface
    SetScale/I x,x0,x1,"",fine
    SetScale/I y,y0,y1,"",fine
    Wave xAt=BL2SurfaceTicks(v,"Energy",x0,x1)
    Wave yAt=BL2SurfaceTicks(v,"Time",y0,y1)
    BL2SurfaceGrid(v,xAt,yAt,at,x0,x1,y0,y1,high)
    Execute/Q/Z "NewGizmo/K=1/N=BL2Surface3D/W=(120,60,1000,780)"
    if(V_flag)
        return BL2Fail("Igor could not open a 3-D window on this computer.")
    endif
    String title="Protons in energy and arrival time",here="root:BL2:Surface:",g="ModifyGizmo/N=BL2Surface3D ",item
    String axes=g+"ModifyObject=axes0,objectType=Axes,property={",face=g+"ModifyObject=surface0,objectType=surface,property={",net=g+"ModifyObject=grid0,objectType=path,property={"
    DoWindow/T BL2Surface3D,"BL2   |   "+title+",  series "+num2istr(series)
    missed+=BL2Gizmo("AppendToGizmo/N=BL2Surface3D Surface="+here+"Surface,name=surface0")
    missed+=BL2Gizmo(face+"surfaceColorType,3}")
    missed+=BL2Gizmo(face+"surfaceColorWave,"+here+"SurfaceColor}")
    missed+=BL2Gizmo("AppendToGizmo/N=BL2Surface3D Path="+here+"Grid,name=grid0")
    missed+=BL2Gizmo(net+"pathColorType,1}")
    missed+=BL2Gizmo(net+"pathColor,0.79,0.81,0.84,1}")
    missed+=BL2Gizmo("AppendToGizmo/N=BL2Surface3D Axes=boxAxes,name=axes0")
    missed+=BL2Gizmo(g+"setDisplayList=0,object=grid0")
    missed+=BL2Gizmo(g+"setDisplayList=1,object=surface0")
    missed+=BL2Gizmo(g+"setDisplayList=2,object=axes0")
    // The box has the axes 0 to 11. The edges 2, 6 and 11 would stand in front of the peak.
    missed+=BL2Gizmo(axes+"-1,axisColor,0.55,0.58,0.62,1}")
    for(i=0;i<3;i+=1)
        missed+=BL2Gizmo(axes+StringFromList(i,"2;6;11;")+",visible,0}")
    endfor
    // Energy in front, time on the left and the counts on the left edge at the back.
    for(i=0;i<3;i+=1)
        item=axes+StringFromList(i,"0;1;3;")
        missed+=BL2Gizmo(item+",axisColor,0.1,0.1,0.12,1}")
        missed+=BL2Gizmo(item+",ticks,3}")
        missed+=BL2Gizmo(item+",tickLevelWave,"+here+StringFromList(i,"Energy;Time;Height;")+"At}")
        missed+=BL2Gizmo(item+",tickLabelWave,"+here+StringFromList(i,"Energy;Time;Height;")+"Text}")
        missed+=BL2Gizmo(item+",tickMarkType,3}")
        missed+=BL2Gizmo(item+",fontScaleFactor,1.3}")
        if(i<2)
            missed+=BL2Gizmo(item+",axisLabel,1}")
            missed+=BL2Gizmo(item+",axisLabelRGBA,0,0,0,1}")
            missed+=BL2Gizmo(item+",axisLabelDistance,0.12}")
            missed+=BL2Gizmo(item+",axisLabelText,\""+SelectString(i,BL2EnergyLabel(),BL2TimeLabel())+"\"}")
        endif
    endfor
    missed+=BL2SurfaceTurn(25,-41)
    missed+=BL2Gizmo(g+"zoomFactor=1.06")
    String second=BL2Subtitle(series,m)
    missed+=BL2Gizmo("TextBox/W=BL2Surface3D/C/N=title/F=0/B=1/A=MT/X=0/Y=2 \"\\\\JC\\\\F'Arial'\\\\Z18\\\\f01"+title+"\\\\f00\\r\\\\JC\\\\Z13"+second+"\"")
    sprintf item,"ColorScale/W=BL2Surface3D/C/N=bar/F=0/B=1/A=RC/X=2/Y=0 ctab={0,%.4f,Turbo,0},height=330,width=16,fsize=13,userTicks={%sHeightAt,%sHeightText},\"\\\\F'Arial'Counts in one cell\"",high,here,here
    missed+=BL2Gizmo(item)
    BL2Status("Drag the surface to turn it. The height is logarithmic, and one cell is "+BL2Cell(wide,"%.3g")+" "+BL2EnergyShort()+" by "+BL2Cell(tall,"%.3g")+" "+BL2TimeShort()+"."+SelectString(missed>0,"","  The history window names a part that Igor could not draw."))
    return 0
End

// The surface with four steps in every cell, so the colors follow the height on steep sides
// too. The colors are the table Turbo by height, with a soft light from the left that shows
// the shape of the peaks and brightens the floor.
Function BL2SurfaceColors(DFREF v,Wave z0,Variable high)
    DFREF back=GetDataFolderDFR()
    SetDataFolder v
    ColorTab2Wave Turbo
    SetDataFolder back
    Wave table=v:M_colors
    Variable nx=DimSize(z0,0),ny=DimSize(z0,1),last=DimSize(table,0)-1,fx=4*(nx-1)+1,fy=4*(ny-1)+1
    Make/FREE/D/N=(nx,ny) dx=(z0[min(p+1,nx-1)][q]-z0[max(p-1,0)][q])*(nx-1)/(2*high)
    Make/FREE/D/N=(nx,ny) dy=(z0[p][min(q+1,ny-1)]-z0[p][max(q-1,0)])*(ny-1)/(2*high)
    // How flat a cell is, and how much it looks towards the light.
    Make/FREE/D/N=(nx,ny) flat=1/(1+dx^2+dy^2)
    Make/FREE/D/N=(nx,ny) light=max(0,(0.42*dx+0.40*dy+0.81)*sqrt(flat[p][q]))
    Make/O/D/N=(fx,fy) v:Surface/WAVE=fine
    Make/FREE/D/N=(fx,fy) shade,glow
    fine=BL2SurfaceBetween(z0,p,q,nx,ny)
    shade=0.78+0.27*BL2SurfaceBetween(light,p,q,nx,ny)
    glow=0.18*BL2SurfaceBetween(flat,p,q,nx,ny)
    Make/O/D/N=(fx,fy,4) v:SurfaceColor/WAVE=c
    c=r==3 ? 1 : min(1,table[round(last*fine[p][q]/high)][min(r,2)]/65535*shade[p][q]+glow[p][q])
    return 0
End

// The value between the four cells around a step of the fine surface.
Function BL2SurfaceBetween(Wave w,Variable i,Variable j,Variable nx,Variable ny)
    Variable a=min(floor(i/4),nx-2),b=min(floor(j/4),ny-2),u=i/4-a,t=j/4-b
    return (1-u)*(1-t)*w[a][b]+u*(1-t)*w[a+1][b]+(1-u)*t*w[a][b+1]+u*t*w[a+1][b+1]
End

// Round numbers for the ticks between two ends, with their text.
Function/WAVE BL2SurfaceTicks(DFREF v,String name,Variable low,Variable high)
    Variable rough=(high-low)/8,power=10^floor(log(rough)),step=power*(rough/power<=1 ? 1 : (rough/power<=2 ? 2 : (rough/power<=5 ? 5 : 10)))
    Variable first=ceil(low/step-1e-6),n=max(1,floor(high/step+1e-6)-first+1)
    Make/O/D/N=(n) v:$(name+"At")/WAVE=at=(first+p)*step
    Make/O/T/N=(n) v:$(name+"Text")/WAVE=words
    words=BL2Cell(at[p],"%.10g")
    return at
End

// Lines on the two walls behind the surface, as one path that never leaves the walls.
Function BL2SurfaceGrid(DFREF v,Wave xAt,Wave yAt,Wave zAt,Variable x0,Variable x1,Variable y0,Variable y1,Variable high)
    Variable nx=numpnts(xAt),ny=numpnts(yAt),nz=numpnts(zAt),i,k=0
    Make/O/D/N=(3*nz+2*nx+2*ny+4,3) v:Grid/WAVE=g=0
    // Along both walls at the height of every tick, back and forth.
    for(i=0;i<nz;i+=1)
        k=BL2SurfacePoint(g,k,mod(i,2) ? x1 : x0,mod(i,2) ? y0 : y1,zAt[i])
        k=BL2SurfacePoint(g,k,x1,y1,zAt[i])
        k=BL2SurfacePoint(g,k,mod(i,2) ? x0 : x1,mod(i,2) ? y1 : y0,zAt[i])
    endfor
    // Up to the top edge and over to the left end, then up and down at every tick.
    if(mod(nz,2))
        k=BL2SurfacePoint(g,k,x1,y0,high)
        k=BL2SurfacePoint(g,k,x1,y1,high)
    endif
    k=BL2SurfacePoint(g,k,x0,y1,high)
    for(i=0;i<nx;i+=1)
        k=BL2SurfacePoint(g,k,xAt[i],y1,mod(i,2) ? 0 : high)
        k=BL2SurfacePoint(g,k,xAt[i],y1,mod(i,2) ? high : 0)
    endfor
    k=BL2SurfacePoint(g,k,x1,y1,mod(nx,2) ? 0 : high)
    for(i=0;i<ny;i+=1)
        k=BL2SurfacePoint(g,k,x1,yAt[ny-1-i],mod(nx+i,2) ? 0 : high)
        k=BL2SurfacePoint(g,k,x1,yAt[ny-1-i],mod(nx+i,2) ? high : 0)
    endfor
    Redimension/N=(k,3) g
    return k
End

Function BL2SurfacePoint(Wave g,Variable k,Variable x1,Variable y1,Variable z1)
    g[k][0]=x1
    g[k][1]=y1
    g[k][2]=z1
    return k+1
End

// Look at the surface from a height and a side, both in degrees.
Function BL2SurfaceTurn(Variable height,Variable side)
    Variable t=(90-height)*pi/360,a=side*pi/360
    String command
    sprintf command,"ModifyGizmo/N=BL2Surface3D setQuaternion={%.4f,%.4f,%.4f,%.4f}",sin(t)*cos(a),sin(t)*sin(a),cos(t)*sin(a),cos(t)*cos(a)
    return BL2Gizmo(command)
End

// One command for the 3-D window. A command that fails is written into the history.
Function BL2Gizmo(String command)
    Execute/Q/Z command
    Variable code=V_flag
    if(code)
        Print "BL2, 3-D window: ",command,"  ",GetErrMessage(code,3)
    endif
    return code!=0
End

// Am-241 calibration of the gain. A text file with the pulse height in mV and the counts.
Function BL2AskAmericium()
    Variable ref
    String filters="Text (*.csv,*.txt,*.dat):.csv,.txt,.dat;All files:.*;"
    Open/D/R/F=filters/M="Two columns: pulse height in mV and counts" ref
    String path=S_fileName
    if(strlen(path)==0)
        return -1
    endif
    NewDataFolder/O root:BL2:Calibration
    DFREF v=root:BL2:Calibration
    DFREF old=GetDataFolderDFR()
    KillWindow/Z BL2Am241
    SetDataFolder v
    LoadWave/Q/O/J/D/N=am/K=1 path
    SetDataFolder old
    Wave/Z mv=v:am0,counts=v:am1
    if(!WaveExists(mv) || !WaveExists(counts))
        return BL2Fail("The file needs two columns of numbers, the pulse height in mV and the counts.")
    endif
    WaveStats/Q mv
    Extract/O counts,v:AmCounts,numtype(mv[p]+counts[p])==0
    Extract/FREE mv,m2,numtype(mv[p]+counts[p])==0
    Wave c=v:AmCounts
    if(numpnts(c)<20)
        return BL2Fail("The histogram needs at least 20 bins.")
    endif
    SetScale/P x,m2[0],(m2[numpnts(m2)-1]-m2[0])/(numpnts(m2)-1),"",c
    Wave Set=root:BL2:Set
    // Look for the 59.54 keV line around the place that the present gain gives.
    Variable place=1000*BL2AmKeV/Set[%Gain],low=0.93*place,high=1.07*place
    Prompt low,"Fit from (mV)"
    Prompt high,"to (mV)"
    DoPrompt "Fit the 59.54 keV line of Am-241",low,high
    if(V_flag)
        return -1
    endif
    Make/O/D/N=9 v:AmFit/WAVE=out
    if(BL2FitAmericium(c,low,high,out)!=0)
        return BL2Fail("There is no peak in this range. Try other limits.")
    endif
    return BL2DrawAmericium(low,high)
End

Function BL2DrawAmericium(Variable low,Variable high)
    DFREF v=root:BL2:Calibration
    Wave Set=root:BL2:Set,c=v:AmCounts,out=v:AmFit
    Display/K=1/N=BL2Am241/W=(160,80,980,620) as "Am-241 calibration"
    BL2Steps("BL2Am241",c,"counts","blue",0.18,1.8,0)
    Make/O/D/N=300 v:AmCurve/WAVE=y1
    SetScale/I x,low,high,"",y1
    y1=out[0]+out[1]*exp(-((x-out[2])/out[3])^2)
    AppendToGraph/W=BL2Am241 y1/TN=fit
    ModifyGraph/W=BL2Am241 rgb(fit)=(55255,6425,7196),lsize(fit)=2.4
    BL2AxisText("BL2Am241","left","Counts")
    BL2AxisText("BL2Am241","bottom","Pulse height (mV)")
    SetAxis/W=BL2Am241 left 0,1.25*WaveMax(c)
    BL2Shade("BL2Am241",low,high,0,35466,24158,6500,"Fit range")
    BL2Frame("BL2Am241",1,"Energy calibration with Am-241","59.54 keV line")
    String text
    sprintf text,"Center  %.2f ± %.2f mV\rσ  %.2f mV\rGain  %.4f ± %.4f keV/V\rχ²/dof  %.2f",out[%center],out[%center_sd],out[%sigma],out[%gain],out[%gain_sd],out[%chi2]
    BL2Note("BL2Am241","LT",3,5,1,text)
    DoAlert/T="BL2" 1,"The gain from this fit is "+BL2Cell(out[%gain],"%.4f")+" keV/V. Use it for the energy scale of the spec amp?"
    if(V_flag==1)
        Set[%Gain]=out[%gain]
        BL2Touch()
        BL2Update()
    endif
    return 0
End

// Save the whole analysis, open it again, and write the report

// The folder for the results: the one on the last page, or "BL2 analysis" next to the data.
Function/S BL2SavePlace()
    Wave/T words=root:BL2:SetText
    String place=words[%SaveFolder]
    if(strlen(place)==0)
        if(strlen(words[%SourceFolder])==0)
            return ""
        endif
        place=words[%SourceFolder]+"BL2 analysis"
        // A Drive can be shared with other people, so the results stay on this computer.
        if(BL2IsCloud(place))
            place=SpecialDirPath("Documents",0,0,0)+"BL2 analysis "+ParseFilePath(0,words[%SourceFolder],":",1,0)
        endif
    endif
    if(!GrepString(place,":$"))
        place+=":"
    endif
    return place
End

Function BL2SaveAllDialog()
    Wave no=root:BL2:SerNo
    Wave/T words=root:BL2:SetText
    if(numpnts(no)==0)
        return BL2Fail("Read some files first.")
    endif
    if(strlen(words[%SaveFolder])==0)
        NewPath/O/Q/C/M="Folder for the results" BL2save
        if(V_flag)
            return -1
        endif
        words[%SaveFolder]=BL2PathFolder("BL2save")
    endif
    return BL2SaveAnalysis(BL2SavePlace())
End

// Everything about the analysis in one folder. The .pxp file brings it all back into Igor,
// and the .csv files open in any other program.
Function BL2SaveAnalysis(String place)
    DFREF base=root:BL2
    Wave Set=base:Set,no=base:SerNo
    Variable i,series=Set[%Series],n=numpnts(no),code
    String name,list,ending
    if(n==0 || strlen(place)==0)
        return -1
    endif
    NewPath/O/Q/C/Z BL2save,place
    if(V_flag)
        return BL2Fail("The folder "+place+" cannot be made. Choose another one on the page Tables and saving.")
    endif
    BL2ProgressOpen("Saving the analysis")
    DFREF old=GetDataFolderDFR()
    try
        for(i=0;i<n;i+=1)
            BL2ProgressStep(i/(n+1),"Series "+num2istr(no[i]))
            Set[%Series]=no[i]
            name="_"+num2istr(no[i])
            BL2SaveOne(1,place+"runs"+name+".csv")
            if(BL2HasNeutrons(no[i]))
                BL2SaveOne(2,place+"neutrons"+name+".csv")
            endif
            if(BL2HasProtons(no[i]) && strlen(BL2WindowProblem(Set[%Method]))==0)
                BL2SaveOne(5,place+"records"+name+".csv")
                BL2SaveOne(7,place+"flags"+name+".csv")
                BL2SaveOne(8,place+"peaks"+name+".csv")
                list=BL2MakeTable(0)
                if(Set[%SaveText])
                    BL2WriteTable(list,place+"events"+name+".csv")
                endif
                if(Set[%SaveIgor])
                    BL2WriteTable(list,place+"events"+name+".itx")
                endif
            endif
        endfor
        Set[%Series]=series
        BL2ProgressStep(n/(n+1),"Tables of all series")
        BL2SaveOne(3,place+"summary.csv")
        BL2SaveOne(11,place+"series.csv")
        BL2SaveOne(4,place+"lifetimes.csv")
        BL2SaveOne(12,place+"choices.csv")
        BL2SaveOne(9,place+"corrections.csv")
        BL2SaveOne(10,place+"settings.csv")
        BL2WriteText(place+"report.txt",BL2ReportText())
        // The Igor file with all waves, settings and results.
        BL2ClearView()
        SetDataFolder base
        SaveData/O/Q/R place+"BL2 analysis.pxp"
        AbortOnRTE
    catch
        code=GetRTError(0)
        name=GetErrMessage(code,3)
        code=GetRTError(1)
        Set[%Series]=series
    endtry
    SetDataFolder old
    BL2ProgressClose()
    BL2PanelPlot()
    if(code)
        Print "BL2, saving: ",name
        return BL2Fail("The analysis could not be saved in "+place+"\r"+name)
    endif
    BL2Status("Everything is saved in "+place)
    return 0
End

Function BL2SaveOne(Variable kind,String path)
    return BL2WriteTable(BL2MakeTable(kind),path)
End

Function BL2WriteText(String path,String text)
    Variable ref,i,n=ItemsInList(text,"\r")
    Open ref as path
    for(i=0;i<n;i+=1)
        fprintf ref,"%s\n",StringFromList(i,text,"\r")
    endfor
    Close ref
    return 0
End

// Bring a saved analysis back.
Function BL2OpenAnalysis(String path)
    Variable ref,found
    String filters="Saved analysis (*.pxp):.pxp;"
    if(strlen(path)==0)
        Open/D/R/F=filters/M="Open BL2 analysis.pxp" ref
        path=S_fileName
        if(strlen(path)==0)
            return -1
        endif
    endif
    DFREF base=root:BL2
    // Look into the file before anything is replaced.
    NewDataFolder/O root:BL2:Results:look
    DFREF look=root:BL2:Results:look
    DFREF old=GetDataFolderDFR()
    SetDataFolder look
    LoadData/O/Q/L=1/J="SerNo;Set;SetText;" path
    found=V_flag
    SetDataFolder old
    KillDataFolder/Z look
    if(found<3)
        return BL2Fail("This file does not hold a BL2 analysis from version 7.")
    endif
    BL2Busy("Opening the saved analysis","Loading "+ParseFilePath(0,path,":",1,0)+" ...")
    BL2Forget()
    KillDataFolder/Z root:BL2:Tables
    KillDataFolder/Z root:BL2:Traps
    NVAR changes=root:BL2:changes,plots=root:BL2:plotCount
    Variable c=changes,k=plots
    SetDataFolder base
    Variable/G exampleData=0
    LoadData/O/Q/R path
    SetDataFolder old
    BL2Complete()
    NVAR changes2=root:BL2:changes,plots2=root:BL2:plotCount
    changes2=max(changes2,c)+1
    plots2=max(plots2,k)
    BL2NoScan()
    BL2Update()
    Wave all=root:BL2:SerNo
    BL2SeriesTables(all)
    BL2ProgressClose()
    BL2ShowPage(1)
    BL2Status("The analysis in "+ParseFilePath(0,path,":",1,0)+" is open.")
    return 0
End

// A file from an older 7.x version may lack a setting. It gets the standard value.
Function BL2Complete()
    DFREF base=root:BL2
    Wave Set=base:Set
    Wave/T words=base:SetText
    String list=BL2SettingList(),item,key
    Variable i,n
    // Versions 7.0 to 7.3 left out the last sample of each window. The standard analysis and
    // the comparison tables count it.
    if(FindDimLabel(Set,0,"EndRule")<0 && Set[%IncludeStop]==0)
        Set[%IncludeStop]=1
        Print "BL2: both end samples of the windows count now, as in the standard analysis. The checkbox on the Protons page changes it."
    endif
    // Before version 9.3 the cut that is switched off had 1000 and 60000 a.u. in it.
    for(i=0;i<3;i+=1)
        if(FindDimLabel(Set,0,"CutRule")<0 && FindDimLabel(Set,0,"Cut_"+BL2Tag(i))>=0)
            if(BL2Of("Cut",i)==0 && BL2Of("CutLow",i)==1000 && BL2Of("CutHigh",i)==60000)
                BL2PutOf("CutLow",i,0)
                BL2PutOf("CutHigh",i,65536)
            endif
        endif
    endfor
    // Before version 8.3 the mirror always had as many electrodes as the door.
    Variable sameAsDoor=FindDimLabel(Set,0,"MirrorEl")<0
    for(i=0;i<ItemsInList(list);i+=1)
        item=StringFromList(i,list)
        key=StringFromList(0,item,"=")
        if(FindDimLabel(Set,0,key)<0)
            n=numpnts(Set)
            Redimension/N=(n+1) Set
            SetDimLabel 0,n,$key,Set
            Set[n]=str2num(StringFromList(1,item,"="))
        endif
    endfor
    if(sameAsDoor)
        Set[%MirrorEl]=Set[%Door]
        // The old lengths of the other traps were the nominal ones, so they do not count as measured.
        KillDataFolder/Z root:BL2:Traps
        if(Set[%Trap]!=0 && Set[%LengthFrom]==1)
            Wave oldE=base:Electrode_mm,oldS=base:Spacer_mm
            oldE=NaN
            oldS=NaN
        endif
    endif
    list=BL2TextList()
    for(i=0;i<ItemsInList(list,"~");i+=1)
        item=StringFromList(i,list,"~")
        key=StringFromList(0,item,"=")
        if(FindDimLabel(words,0,key)<0)
            n=numpnts(words)
            Redimension/N=(n+1) words
            SetDimLabel 0,n,$key,words
            words[n]=StringFromList(1,item,"=")
        endif
    endfor
    return 0
End

// The report

Function/S BL2Pad(String name,String value)
    Variable k=max(1,52-strlen(name))
    return "  "+name+PadString("",k,0x20)+value+"\r"
End

// The whole count as plain text: settings, then every series, then the lifetime.
Function/S BL2ReportText()
    DFREF base=root:BL2
    DFREF res=BL2Results()
    Wave Set=base:Set,no=base:SerNo,use=base:SerUse
    Variable m=Set[%Method],i,j,n=numpnts(no),error,value,factor=BL2Factor(m),protons=0,protonsVar=0,direct=0,directVar=0,neutrons=0,neutronsVar=0,opened=0,series=Set[%Series]
    String text="",line,problem=BL2WindowProblem(m)
    text+="BL2 PROTON AND NEUTRON COUNT\r"
    text+=date()+"   "+time()+"\r\r"
    text+="HOW THE EVENTS WERE COUNTED\r"
    text+=BL2Pad("Energy and time from",BL2MethodName(m))
    text+=BL2Pad("Protons of the lifetime fit from",StringFromList(Set[%CountBy],"Poisson counting, from the timing spectrum;direct counting, from the energy spectrum;"))
    sprintf line,"%g to %g samples, %.1f to %.1f µs after the trigger",BL2Of("SigA",m),BL2Of("SigB",m),(BL2Of("SigA",m)-Set[%Trigger])*Set[%SampleUS],(BL2Of("SigB",m)-Set[%Trigger])*Set[%SampleUS]
    text+=BL2Pad("Signal window",line)
    sprintf line,"%g to %g samples, %.1f to %.1f µs after the trigger",BL2Of("BkgA",m),BL2Of("BkgB",m),(BL2Of("BkgA",m)-Set[%Trigger])*Set[%SampleUS],(BL2Of("BkgB",m)-Set[%Trigger])*Set[%SampleUS]
    text+=BL2Pad("Background window",line)
    text+=BL2Pad("Samples at the ends of a window",SelectString(Set[%IncludeStop],"the first counts, the last does not","both count, as in the standard BL2 analysis"))
    if(BL2Of("Cut",m)==0)
        line="none"
    else
        sprintf line,"%.2f to %.2f keV, %.0f to %.0f a.u., for %s",BL2Of("CutLow",m)*factor,BL2Of("CutHigh",m)*factor,BL2Of("CutLow",m),BL2Of("CutHigh",m),SelectString(BL2Of("Cut",m)==1,"direct counting","both ways of counting")
    endif
    text+=BL2Pad("Energy cut",line)
    text+=BL2Pad("Bands for 1, 2, 3 ... protons",StringFromList(BL2Of("Bands",m),"halfway between the peaks of each series;halfway between the peaks of all series;your own ranges;four widths around the peak;"))
    text+=BL2Pad("Energy scale",BL2Cell(1000*factor,"%.5f")+" eV for one digitizer count")
    text+="\r"
    SVAR/Z lost=root:BL2:leftOut
    if(SVAR_Exists(lost))
        if(strlen(lost))
            text+="RUNS THAT WERE LEFT OUT\r"+lost+"\r"
        endif
    endif
    for(i=0;i<n;i+=1)
        text+=UpperStr(BL2SeriesName(no[i]))+SelectString(use[i],"   (not in the lifetime fit)","")+"\r"
        DFREF sd=BL2Folder(no[i])
        Wave ru=sd:run_use
        text+=BL2Pad("Runs in use",num2istr(sum(ru))+" of "+num2istr(numpnts(ru)))
        if(BL2HasProtons(no[i]) && strlen(problem)==0)
            text+=BL2ReportProtons(no[i],m)
            Wave total=sd:$("total_"+BL2Tag(m))
            protons+=total[%poisson]
            protonsVar+=total[%poisson_sd]^2
            direct+=total[%direct]
            directVar+=total[%direct_sd]^2
            opened+=total[%openings]
        endif
        if(BL2HasNeutrons(no[i]))
            text+=BL2ReportNeutrons(no[i])
            Variable a,b,c
            BL2NeutronTotal(no[i],a,b,c)
            if(numtype(a)==0)
                neutrons+=a
                neutronsVar+=b^2
            endif
        endif
        text+="\r"
    endfor
    text+="ALL SERIES TOGETHER\r"
    if(protons>0)
        text+=BL2Pad("Trap openings",BL2Big(opened))
        text+=BL2Pad("Protons, Poisson counting",BL2PM(protons,sqrt(protonsVar)))
        text+=BL2Pad("Protons, direct counting",BL2PM(direct,sqrt(directVar)))
    endif
    if(neutrons>0)
        value=BL2EpsilonV(error)/(100*Set[%V0])
        text+=BL2Pad("Alphas + tritons, background subtracted",BL2PM(neutrons,sqrt(neutronsVar)))
        text+=BL2Pad("Neutrons, all taken as "+BL2Cell(Set[%V0],"%g")+" m/s",BL2Cell(neutrons/value,"%.5e"))
    endif
    text+="\r"
    if(protons>0 && neutrons>0)
        BL2AllLifetimes()
        Wave lives=res:lifetimes
        Wave/T who=res:lifetime_names
        text+="NEUTRON LIFETIME, before and after the corrections that are switched on\r"
        for(j=0;j<DimSize(lives,0);j+=1)
            if(numtype(lives[j][%lifetime])!=0)
                continue
            endif
            sprintf line,"%.2f ± %.2f s    %.2f ± %.2f s    χ² %.2f / %d",lives[j][%lifetime],lives[j][%lifetime_sd],lives[j][%corrected],lives[j][%corrected_sd],lives[j][%chi2],lives[j][%dof]
            text+=BL2Pad(who[j],line)
        endfor
        text+="\rCORRECTIONS OF THE LIFETIME, each one counts once\r"
        text+=BL2Pad("Nonlinearity factors for each trap length",SelectString(Set[%Nonlinear],"off","on"))
        Wave/T effect=base:CorrName
        Wave c1=base:CorrSeconds,c2=base:CorrSD
        for(j=0;j<numpnts(effect);j+=1)
            text+=BL2Pad(effect[j],BL2Cell(c1[j],"%g")+" ± "+BL2Cell(c2[j],"%g")+" s,  "+StringFromList(BL2CorrectionState(j),BL2CorrectionWords))
        endfor
        text+="\rVALUES THAT TURN THE SLOPE INTO THE LIFETIME\r"
        text+=BL2Pad("ε0 and v0 from",StringFromList(BL2ValueSource(),BL2ValueSets))
        text+=BL2Pad("Trap",StringFromList(Set[%Trap],BL2TrapNames)+", "+StringFromList(Set[%LengthFrom],"measured lengths;nominal lengths;")+", "+num2istr(Set[%Door])+" door and "+num2istr(Set[%MirrorEl])+" mirror electrodes")
        for(j=0;j<ItemsInList(BL2ValueRows);j+=1)
            line=StringFromList(j,BL2ValueRows)
            String shown=BL2Cell(Set[%$(StringFromList(0,line,","))],"%.12g")
            if(strlen(StringFromList(1,line,",")))
                shown+=" ± "+BL2Cell(Set[%$(StringFromList(1,line,","))],"%.6g")
            endif
            text+=BL2Pad(StringFromList(2,line,","),shown+" "+StringFromList(3,line,","))
        endfor
    endif
    Set[%Series]=series
    return text
End

Function/S BL2ReportProtons(Variable series,Variable m)
    DFREF res=BL2Results()
    DFREF sd=BL2Folder(series)
    Variable i,wrong,value,error,low=Inf,high=-Inf
    String text="",line
    BL2NeedCount(m)
    Wave total=sd:$("total_"+BL2Tag(m)),bands=sd:$("bands_"+BL2Tag(m)),edges=sd:$("edges_"+BL2Tag(m))
    text+=BL2Pad("Trap openings",BL2Big(total[%openings]))
    wrong=BL2Audit(series,m)
    Wave/T name=res:audit_name
    Wave count=res:audit_records
    for(i=0;i<numpnts(count);i+=1)
        if(count[i]>0)
            text+=BL2Pad(SelectString(i<numpnts(count)-2,"","   ")+name[i],BL2Big(count[i]))
        endif
    endfor
    text+=BL2Pad("Every record is in exactly one of these lines",SelectString(wrong==0,"NO, "+num2istr(wrong)+" records differ","yes"))
    text+=BL2Pad("Signal window, all events",BL2PM(total[%signal],sqrt(total[%signal])))
    text+=BL2Pad("Background window, all events",BL2PM(total[%background],sqrt(total[%background])))
    if(BL2Of("Cut",m)==2)
        text+=BL2Pad("Signal window, inside the energy cut",BL2Big(total[%signal_cut]))
        text+=BL2Pad("Background window, inside the energy cut",BL2Big(total[%background_cut]))
    endif
    text+=BL2Pad("Signal minus background",BL2PM(total[%net],total[%net_sd]))
    text+=BL2Pad("Protons, Poisson counting",BL2PM(total[%poisson],total[%poisson_sd]))
    for(i=0;i<DimSize(bands,0);i+=1)
        if(numtype(bands[i][%low])!=0)
            continue
        endif
        sprintf line,"%.2f to %.2f keV,  %.0f to %.0f a.u.",bands[i][%low]*BL2Factor(m),bands[i][%high]*BL2Factor(m),bands[i][%low],bands[i][%high]
        text+=BL2Pad("   "+num2istr(i+1)+SelectString(i>0," proton"," protons")+" at once",BL2PM(bands[i][%net],bands[i][%net_sd])+" openings,  "+line)
    endfor
    text+=BL2Pad("Protons, direct counting",BL2PM(total[%direct],total[%direct_sd]))
    value=BL2TwoCounts(series,m,error)
    text+=BL2Pad("Direct minus Poisson counting",BL2PM(value,error))
    text+=BL2Pad("Protons for one opening",BL2Cell(total[%poisson]/total[%openings],"%.6f"))
    // How far the count moves when one choice changes.
    BL2Variants(series,m)
    Wave out=res:variants
    Wave/T choice=res:variant_name
    text+="  Change of the count with one other choice, Poisson and direct counting\r"
    for(i=1;i<DimSize(out,0);i+=1)
        text+=BL2Pad("   "+choice[i],BL2PM(out[i][%poisson_change],out[i][%poisson_change_sd])+"     "+BL2PM(out[i][%direct_change],out[i][%direct_change_sd]))
    endfor
    BL2Flags(series,m)
    Wave/T flag=res:flag_name
    Wave flagged=res:flag_records
    text+="  Events in the signal window that need a second look\r"
    for(i=1;i<numpnts(flagged);i+=1)
        if(numtype(flagged[i])==0)
            text+=BL2Pad("   "+flag[i],BL2Big(flagged[i]))
        endif
    endfor
    return text
End

Function/S BL2ReportNeutrons(Variable series)
    DFREF sd=BL2Folder(series)
    BL2NeutronWays(series)
    Wave ways=sd:neutron_ways,mon=sd:monitor
    Wave Set=root:BL2:Set
    Variable epsilon,epsilonSD,value,error,i,review=0,v0=Set[%V0]
    String text=""
    for(i=0;i<DimSize(mon,0);i+=1)
        review+=mon[i][%review]
    endfor
    text+=BL2Pad("Neutron monitor, counts above threshold 1",BL2Big(ways[4][%c1]))
    text+=BL2Pad("   Alphas, c2 - c3",BL2Big(ways[4][%c2]-ways[4][%c3]))
    text+=BL2Pad("   Tritons, c3 - c4",BL2Big(ways[4][%c3]-ways[4][%c4]))
    text+=BL2Pad("   Above the tritons, c4",BL2Big(ways[4][%c4]))
    text+=BL2Pad("Alphas + tritons, background subtracted",BL2PM(ways[4][%both],ways[4][%both_sd]))
    text+=BL2Pad("   from the alphas alone",BL2PM(ways[4][%alpha],ways[4][%alpha_sd]))
    text+=BL2Pad("   from the tritons alone",BL2PM(ways[4][%triton],ways[4][%triton_sd]))
    text+=BL2Pad("Rows with alphas and tritons 3 sigma apart",num2istr(review)+" of "+num2istr(DimSize(mon,0)))
    epsilon=BL2EpsilonV(epsilonSD)/(100*v0)
    text+=BL2Pad("Neutrons, all taken as "+BL2Cell(v0,"%g")+" m/s",BL2Cell(ways[4][%both]/epsilon,"%.5e"))
    value=BL2InTrap(series,error)
    text+=BL2Pad("Neutrons in the trap at one time, on average",BL2PM(value,error))
    return text
End

Function BL2Report()
    Wave no=root:BL2:SerNo,Set=root:BL2:Set
    if(numpnts(no)==0)
        return BL2Fail("Read some files first.")
    endif
    BL2Status("Writing the report ...")
    String text=BL2ReportText(),plots="map_side;net;timing;ways;life;",key
    Variable i,n=ItemsInList(text,"\r")
    KillWindow/Z BL2Report0
    NewNotebook/F=1/K=1/N=BL2Report0/W=(120,60,900,780) as "BL2 report"
    Notebook BL2Report0 font="Menlo",fSize=11,textRGB=(4400,6200,10000)
    for(i=0;i<n;i+=1)
        String line=StringFromList(i,text,"\r")
        // Headings start at the left edge.
        if(strlen(line)>0 && !GrepString(line,"^ "))
            Notebook BL2Report0 fStyle=1,textRGB=(3000,26000,27000),text=line+"\r",fStyle=0,textRGB=(4400,6200,10000)
        else
            Notebook BL2Report0 text=line+"\r"
        endif
    endfor
    // The main plots of the series on the screen.
    for(i=0;i<ItemsInList(plots);i+=1)
        key=StringFromList(i,plots)
        KillWindow/Z BL2Picture
        DFREF v=BL2FigureFolder("BL2Picture")
        Display/K=1/N=BL2Picture/W=(120,60,820,540)
        if(strlen(BL2DrawPlot(key,"BL2Picture",v,0))==0)
            DoUpdate/W=BL2Picture
            Notebook BL2Report0 text="\r",picture={BL2Picture,-5,1},text="\r"
        endif
        KillWindow/Z BL2Picture
        KillDataFolder/Z root:BL2:Figures:BL2Picture
    endfor
    Notebook BL2Report0 selection={startOfFile,startOfFile},findText={"",1}
    DoWindow/F BL2Report0
    BL2Refresh()
    BL2Status("The report is open. File > Save Notebook As keeps it with its pictures.")
    return 0
End

// The example data and the numerical checks

// Folder of this procedure file, or an empty text when it was pasted into the experiment.
Function/S BL2Home()
    String path=FunctionPath("BL2Setup")
    if(strlen(path)<3)
        return ""
    endif
    return ParseFilePath(1,path,":",1,0)
End

// The folder example_data for a place: the place itself, a folder inside it, or the one
// around it. The result is empty when it is not there.
Function/S BL2ExampleAt(String place)
    Variable i
    String tries,item
    if(strlen(place)<3)
        return ""
    endif
    place=RemoveEnding(place,":")+":"
    tries=place+";"+place+"example_data:;"+ParseFilePath(1,RemoveEnding(place,":"),":",1,0)+";"
    for(i=0;i<3;i+=1)
        item=StringFromList(i,tries)
        if(strlen(item)>0)
            // The example of the Python version looks the same, but it has no Igor files.
            GetFileFolderInfo/Q/Z item+"analysis:runs_9101.ibw"
            if(V_flag==0 && V_isFile && BL2IsFolder(item+"files:"))
                return item
            endif
        endif
    endfor
    return ""
End

// Look next to the program, in the two folders above it, next to the experiment, and where
// the data were the last time.
Function/S BL2FindExample()
    String home=BL2Home(),up=ParseFilePath(1,RemoveEnding(home,":"),":",1,0),found
    Variable i
    String places=home+";"+up+";"+ParseFilePath(1,RemoveEnding(up,":"),":",1,0)+";"+BL2PathFolder("home")+";"+BL2Remembered()+";"
    for(i=0;i<5;i+=1)
        found=BL2ExampleAt(StringFromList(i,places))
        if(strlen(found))
            return found
        endif
    endfor
    return ""
End

// The place of the example data is kept in a small text file with the settings of Igor, so
// that it has to be chosen only once.
Function/S BL2Remembered()
    String place="",folder=SpecialDirPath("Packages",0,0,0)
    Variable ref
    if(strlen(folder)==0 || !BL2IsFolder(folder+"BL2:"))
        return ""
    endif
    Open/R/Z=1 ref as folder+"BL2:example_data.txt"
    if(V_flag!=0)
        return ""
    endif
    FReadLine ref,place
    Close ref
    return RemoveEnding(RemoveEnding(place,"\n"),"\r")
End

Function BL2Remember(String place)
    String folder=SpecialDirPath("Packages",0,0,1)
    Variable ref
    if(strlen(folder)==0)
        return -1
    endif
    NewPath/C/O/Q/Z BL2settings,folder+"BL2:"
    if(V_flag!=0)
        return -1
    endif
    Open/Z=1 ref as folder+"BL2:example_data.txt"
    if(V_flag!=0)
        return -1
    endif
    fprintf ref,"%s\r",place
    Close ref
    return 0
End

// Ask for the folder until it fits or the user gives up.
Function/S BL2AskExample()
    String found
    do
        NewPath/O/Q/M="Find the folder example_data that came with BL2" BL2example
        if(V_flag)
            return ""
        endif
        found=BL2ExampleAt(BL2PathFolder("BL2example"))
        if(strlen(found))
            BL2Remember(found)
            return found
        endif
        DoAlert/T="BL2" 1,"The example data of the Igor version are not in this folder. The folder example_data has the folders analysis, with runs_9101.ibw, and files.\r\rLook in another folder?"
    while(V_flag==1)
    return ""
End

Function BL2OpenExample()
    Wave no=root:BL2:SerNo
    String folder=BL2FindExample()
    Variable choice=1
    if(strlen(folder)==0)
        if(strlen(BL2Home())>0 && BL2WholeZip(BL2Home()+"example_data.zip"))
            return BL2Download()
        endif
        Prompt choice,"The folder example_data is not next to the program",popup,"Find the folder on this computer;Download it from GitHub  -  53 MB;Make new data on this computer;"
        DoPrompt "Synthetic data",choice
        if(V_flag)
            return -1
        elseif(choice==2)
            return BL2Download()
        elseif(choice==3)
            return BL2MakeDialog()
        endif
        folder=BL2AskExample()
        if(strlen(folder)==0)
            return -1
        endif
    endif
    Variable what=1
    Prompt what,"Example",popup,"Finished analysis of 700 runs;Read 14 runs with all three methods;"
    DoPrompt "Example data"+SelectString(numpnts(no)>0,"",".  It replaces the series that are loaded"),what
    if(V_flag)
        return -1
    endif
    return BL2LoadExample(folder,what)
End

Function BL2LoadExample(String folder,Variable choice)
    Wave Set=root:BL2:Set
    Wave/T words=root:BL2:SetText
    Set[%ProtonType]=1
    Set[%NeutronType]=6
    Set[%What]=0
    Set[%MaxRuns]=0
    Set[%DataPlace]=0
    words[%RunText]=""
    BL2UseTrap(0)
    if(choice==2)
        words[%SourceFolder]=folder+"files:"
        Variable n=BL2Scan(folder+"files:")
        if(n==0)
            return BL2Fail("The folder example_data has no files.")
        endif
        Set[%DoSpec]=1
        Set[%DoGauss]=1
        Set[%DoTrap]=1
        Variable keep=Set[%AutoSave],keepOld=Set[%KeepOld],result
        Set[%AutoSave]=0
        Set[%KeepOld]=0
        result=BL2ReadChosen()
        Set[%AutoSave]=keep
        Set[%KeepOld]=keepOld
        Variable/G root:BL2:exampleData=1
        BL2ShowPage(1)
        return result
    endif
    return BL2LoadFinished(folder)
End

// The finished example analysis has two Igor binary waves for each series, one with a row
// for every event and one with a row for every run. Their column names are the wave names
// that the extraction makes.
Function BL2LoadFinished(String folder)
    Wave no=root:BL2:SerNo,Set=root:BL2:Set
    Wave/T words=root:BL2:SetText
    DFREF old=GetDataFolderDFR()
    DFREF res=BL2Results()
    String place=folder+"analysis:",list,file,name,label0
    Variable i,j,k,series,n,rows,total=0,d
    NewPath/O/Q/Z BL2example,place
    list=SortList(IndexedFile(BL2example,-1,".ibw"))
    list=GrepList(list,"^runs_")
    n=ItemsInList(list)
    if(V_flag || n==0)
        return BL2Fail("The folder "+place+" has no example analysis.")
    endif
    BL2Forget()
    BL2ProgressOpen("Loading the example analysis")
    for(i=0;i<n;i+=1)
        file=StringFromList(i,list)
        series=str2num(StringFromList(1,ParseFilePath(3,file,":",0,0),"_"))
        BL2ProgressStep(i/n,"Series "+num2istr(series))
        SetDataFolder res
        LoadWave/H/O/Q place+file
        LoadWave/H/O/Q place+"events_"+num2istr(series)+".ibw"
        SetDataFolder old
        Wave runs=res:$("runs_"+num2istr(series)),events=res:$("events_"+num2istr(series))
        NewDataFolder/O $(BL2Base+"S"+num2istr(series))
        DFREF sd=BL2Folder(series)
        BL2AddSeries(series)
        k=DimSize(runs,0)
        rows=DimSize(events,0)
        Make/O/D/N=(k) sd:run_number/WAVE=rn=runs[p][%run],sd:run_use/WAVE=ru=1,sd:run_records/WAVE=rr=runs[p][%records],sd:run_openings/WAVE=ro=runs[p][%openings],sd:run_first/WAVE=rf=0
        Make/O/D/N=(k) sd:run_proton/WAVE=rp=1,sd:run_neutron/WAVE=rq=1,sd:run_neutron_openings/WAVE=rz=runs[p][%neutron_openings]
        Make/O/T/N=(k) sd:run_proton_file/WAVE=fp,sd:run_neutron_file/WAVE=fn
        Make/O/D/N=(k,BL2Channels) sd:run_counters/WAVE=rc=NaN
        for(j=0;j<k;j+=1)
            rf[j]=j>0 ? rf[j-1]+rr[j-1] : 0
            sprintf name,"%sfiles:%d:s_%04d_r_%06d_",folder,series,series,rn[j]
            fp[j]=name+"1.dat"
            fn[j]=name+"6.dat"
        endfor
        for(d=0;d<16;d+=1)
            rc[][d]=runs[p][%$("channel_"+num2istr(d))]
        endfor
        for(j=0;j<DimSize(events,1);j+=1)
            label0=GetDimLabel(events,1,j)
            Make/O/D/N=(rows) sd:$label0/WAVE=w
            w=events[p][j]
        endfor
        Variable/G sd:methods=7
        total+=rows
        KillWaves/Z runs,events
    endfor
    BL2Busy("Almost ready","Counting the protons and neutrons, and making the tables ...")
    words[%SourceFolder]=folder+"files:"
    BL2ReadSeriesFile()
    BL2NoScan()
    Set[%Series]=no[n-1]
    Set[%Event]=0
    Duplicate/O Set,root:BL2:SetRead
    BL2Touch()
    BL2MoveToFile()
    SVAR key=root:BL2:plotKey
    Set[%Page]=2
    key="map_side"
    BL2Update()
    BL2SeriesTables(no)
    BL2ProgressClose()
    Variable/G root:BL2:exampleData=1
    BL2ShowPage(1)
    BL2Status(BL2Big(total)+" events of "+num2istr(n)+" series are loaded. The waveforms of 2 runs of each series are in the folder files.  BL2 > First tour explains the main plots.")
    return 0
End

// Start the Waveforms page with an event whose file is on this computer.
Function BL2MoveToFile()
    Wave Set=root:BL2:Set
    DFREF sd=BL2Folder(Set[%Series])
    Wave here=BL2FileHere(sd),first=sd:run_first
    Variable i
    for(i=0;i<numpnts(here);i+=1)
        if(here[i])
            Set[%Event]=first[i]
            return 0
        endif
    endfor
    return -1
End

// Numerical checks. They use made-up pulses and counts with known answers, and do not touch
// the data that are loaded.

Function BL2Test(Variable passed,String text)
    NVAR good=root:BL2:Results:checksGood,bad=root:BL2:Results:checksBad
    if(passed)
        good+=1
    else
        bad+=1
        Print "FAILED   "+text
    endif
    return passed
End

Function BL2Near(Variable a,Variable b,Variable part)
    return abs(a-b)<=part*max(abs(b),1e-300)
End

Function BL2Checks()
    DFREF res=BL2Results()
    Wave Set=root:BL2:Set
    Duplicate/FREE Set,keep
    Variable/G res:checksGood=0,res:checksBad=0
    NVAR good=res:checksGood,bad=res:checksBad
    DFREF old=GetDataFolderDFR()
    Variable code,i
    String message,key
    Print "BL2 numerical checks"
    try
        NewDataFolder/O/S root:BL2:Results:defaults
        BL2Defaults()
        Wave cfg=Set
        SetDataFolder old
        BL2CheckPulses(cfg)
        BL2CheckCounts()
        BL2CheckLines()
        // The panel uses the global settings, so these checks borrow them for a moment.
        for(i=0;i<numpnts(Set);i+=1)
            key=GetDimLabel(Set,0,i)
            Set[i]=cfg[%$key]
        endfor
        BL2CheckUnits()
        AbortOnRTE
    catch
        code=GetRTError(1)
        BL2Test(0,"The checks stopped: "+GetErrMessage(code,3))
    endtry
    Set=keep
    SetDataFolder old
    KillDataFolder/Z root:BL2:Results:defaults
    BL2Touch()
    BL2CheckLoaded()
    sprintf message,"%d of %d numerical checks passed.",good,good+bad
    Print message
    BL2Status(message)
    Wave no=root:BL2:SerNo
    if(numpnts(no)==0)
        message+="\rWith the finished example analysis there are more checks."
    endif
    DoAlert/T="BL2" 0,message+SelectString(bad>0,"","  The history window names the others.")
    BL2Refresh()
    return bad
End

Function BL2CheckPulses(Wave cfg)
    Variable i
    // Spec amp: one sample above a flat baseline at the edge and inside.
    Make/FREE/D/N=(BL2Samples) spec=-16,pre
    spec[0]=84
    Wave a=BL2Maximum(spec,cfg)
    BL2Test(a[0]==100 && a[1]==0,"Spec amp maximum in the first sample")
    spec=-16
    spec[BL2Samples-1]=84
    Wave b=BL2Maximum(spec,cfg)
    BL2Test(b[0]==100 && b[1]==BL2Samples-1,"Spec amp maximum in the last sample")
    spec=-16
    spec[686]=84
    Wave c=BL2Maximum(spec,cfg)
    BL2Test(c[0]==100 && c[1]==686 && c[2]==-16,"Spec amp maximum inside the waveform")
    // A Gaussian without noise comes back with its own parameters.
    spec=-28000+6500*exp(-((p-725.3)/88)^2)
    Wave d=BL2Maximum(spec,cfg)
    Wave g=BL2Gauss(spec,d,cfg)
    BL2Test(g[20]==1,"The Gaussian fit converges")
    BL2Test(BL2Near(g[0],6500,1e-5),"Height of the Gaussian")
    BL2Test(BL2Near(g[1],725.3,1e-6),"Center of the Gaussian")
    BL2Test(BL2Near(g[2],88,1e-5),"Width of the Gaussian")
    BL2Test(BL2Near(g[3],-28000,1e-6),"Baseline of the Gaussian")
    // A preamp step with an exponential decay turns into a trapezoid of nearly the same height.
    // The difference is one part in 2M for a decay time of M samples.
    pre=-9000+(p>=586 ? 1500*exp(-(p-586)/cfg[%Decay]) : 0)
    Wave h=BL2Trapezoid(pre,cfg)
    BL2Test(BL2Near(h[0],1500,2e-3),"Height of the trapezoid")
    BL2Test(abs(h[1]-586)<=1.5,"Start of the preamp step")
    BL2Test(BL2Near(h[2],-9000,1e-9),"Baseline of the preamp")
    BL2Test(h[18]==1,"One step is seen as one")
    BL2Test(h[23]==1,"The trapezoid is complete")
    BL2Test(abs(h[20]-1)<0.02 && abs(h[21]+1)<0.02 && abs(h[22])<0.02,"Slopes of a clean trapezoid")
    // Twice the step, twice the height.
    pre=-9000+(p>=586 ? 3000*exp(-(p-586)/cfg[%Decay]) : 0)
    Wave twice=BL2Trapezoid(pre,cfg)
    BL2Test(BL2Near(twice[0],2*h[0],1e-9),"The filter is linear")
    // Two protons 30 µs apart.
    pre=-9000+(p>=586 ? 1500*exp(-(p-586)/cfg[%Decay]) : 0)+(p>=886 ? 1500*exp(-(p-886)/cfg[%Decay]) : 0)
    Wave two=BL2Trapezoid(pre,cfg)
    BL2Test(two[18]==2,"Two steps are seen as two")
    BL2Test(abs(two[19]-300)<=3,"Time between the two steps")
    // The recursive filter against its definition, a difference of two sums.
    Make/FREE/D/N=(BL2Samples) signal=p>=700 ? 1000*exp(-(p-700)/cfg[%Decay]) : 0
    Wave f=BL2Filter(signal,60,20,cfg[%Decay])
    BL2Test(BL2Near(f[700+70],1000,2e-3),"Flat top of the short filter")
    BL2Test(abs(f[699])<1e-6 && abs(f[700+60+20+60+5])<1,"The filter returns to zero")
    return 0
End

Function BL2CheckCounts()
    BL2Test(BL2Near(BL2Poisson(100,10000),100.5033585350145,1e-12),"Poisson correction")
    BL2Test(numtype(BL2Poisson(10000,10000))!=0,"No correction when every opening has a proton")
    Make/FREE/D/N=5 v={5,1,4,2,3}
    BL2Test(BL2Quantile(v,0.5)==3 && BL2Quantile(v,0)==1 && BL2Quantile(v,1)==5,"Quantiles")
    BL2Test(BL2Near(BL2Quantile(v,0.625),3.5,1e-12),"Quantile between two points")
    BL2Test(BL2Near(BL2PValue(1,1),0.31731050786,1e-8),"Probability of chi squared")
    BL2Test(cmpstr(BL2Big(-1234567),"-1,234,567")==0,"Commas")
    BL2Test(cmpstr(BL2PM(887.654,2.345),"887.7 ± 2.3")==0,"Digits of a value and its error")
    BL2Test(BL2InText(7,"1-5, 7, 9-12") && !BL2InText(8,"1-5, 7, 9-12") && BL2InText(8,""),"Choice of runs")
    BL2Test(strlen(BL2TextProblem("1-50, 60"))==0 && strlen(BL2TextProblem("1 to 5"))>0,"Text for the choice of runs")
    BL2Test(strlen(BL2EdgeProblem("6, 30, 50, 70"))==0 && strlen(BL2EdgeProblem("30, 20"))>0,"Text for the band edges")
    return 0
End

Function BL2CheckLines()
    Make/FREE/D/N=3 length={1,2,3},ratio={0.0002,0.00036,0.00052},error={1e-5,2e-5,1e-5}
    Make/FREE/D/N=(ItemsInList(BL2LifeCols)) line=NaN
    BL2Test(BL2Line(length,ratio,error,line)==0,"Straight line")
    BL2Test(BL2Near(line[1],0.00016,1e-9) && BL2Near(line[0],0.00004,1e-9),"Slope and intercept")
    BL2Test(BL2Near(line[3],1e-5/sqrt(2),1e-9),"Error of the slope")
    length=1
    BL2Test(BL2Line(length,ratio,error,line)!=0,"No line through one length")
    Variable spread,chi2
    Make/FREE/D/N=2 a={10,14},b={1,1}
    BL2Test(BL2Near(BL2WeightedMean(a,b,spread,chi2),12,1e-12) && BL2Near(chi2,8,1e-12) && BL2Near(spread,sqrt(0.5),1e-12),"Weighted average")
    Variable sdRatio,known=BL2Ratio(100.5033585350145,0,98000,0,100.94,102,sdRatio)
    BL2Test(BL2Near(known,0.00103631401262535,1e-11),"Rate ratio of version 6.2")
    return 0
End

Function BL2CheckUnits()
    Wave Set=root:BL2:Set
    Variable j,unit,wrong=0,error
    for(unit=0;unit<3;unit+=1)
        Set[%TimeUnit]=unit
        for(j=0;j<=BL2Samples;j+=1)
            wrong+=BL2TimeSample(BL2TimeValue(j))!=j
        endfor
    endfor
    BL2Test(wrong==0,"Every sample in µs, bins and samples and back")
    Set[%TimeUnit]=0
    BL2Test(BL2Near(BL2TimeValue(586),33,1e-12) && BL2Near(BL2TimeValue(906),65,1e-12) && BL2Near(BL2TimeValue(1226),97,1e-12),"Windows of version 0.4 in µs")
    BL2Test(BL2TimeValue(256)==0,"The trigger is at zero")
    BL2Test(BL2PresetNow(0)==0 && BL2PresetNow(1)==0 && BL2PresetNow(2)==0,"Standard windows of the three methods")
    // The 59.54 keV line of Am-241 sits at 1.1819 V, and 65536 counts span 4 V.
    BL2Test(BL2Near(1.1819*65536/4*BL2Factor(0),BL2AmKeV,1e-9),"Digitizer counts to keV")
    BL2Test(BL2Near(BL2EpsilonV(error),2*0.004196*938.5e-24*39.3e-6*BL2Avogadro*220000/6.01512289,1e-12),"Efficiency of the neutron monitor")
    // With these numbers version 6.2 gave the same lifetime.
    BL2Test(BL2Near(1/(0.00016*BL2EpsilonV(error)),916.7662908992341,1e-8),"Lifetime from a slope")
    Variable a,b,c
    a=BL2WindowProblem2(0,586,906,906,1226)
    b=BL2WindowProblem2(0,586,906,905,1226)
    c=BL2WindowProblem2(0,586,906,906,2049)
    BL2Test(a==0 && b==1 && c==1,"Windows that overlap or leave the waveform are refused")
    return 0
End

Function BL2WindowProblem2(Variable m,Variable a,Variable b,Variable c,Variable d)
    BL2PutOf("SigA",m,a)
    BL2PutOf("SigB",m,b)
    BL2PutOf("BkgA",m,c)
    BL2PutOf("BkgB",m,d)
    return strlen(BL2WindowProblem(m))>0
End

// Identities that every loaded series has to fulfil, whatever the settings are.
Function BL2CheckLoaded()
    Wave no=root:BL2:SerNo,Set=root:BL2:Set
    Variable i,j,m,lost,sumRuns,sumBands
    String text
    for(i=0;i<numpnts(no);i+=1)
        DFREF sd=BL2Folder(no[i])
        for(m=0;m<3;m+=1)
            if(!BL2HasMethod(m) || !BL2HasProtons(no[i]) || strlen(BL2WindowProblem(m)))
                continue
            endif
            text="Series "+num2istr(no[i])+", "+BL2MethodWord(m)+": "
            BL2NeedCount(m)
            lost=BL2Audit(no[i],m)
            BL2Test(lost==0,text+"every record is counted exactly once")
            Wave total=sd:$("total_"+BL2Tag(m)),count=sd:$("count_"+BL2Tag(m)),bands=sd:$("bands_"+BL2Tag(m)),tw=sd:$(BL2Tag(m)+"_timing"),dw=sd:$(BL2Tag(m)+"_direct")
            Make/FREE/D/N=(DimSize(count,0)) one=numtype(count[p][%signal])==0 ? count[p][%signal] : 0
            BL2Test(sum(one)==total[%signal],text+"the runs add up to the series")
            BL2Test(abs(sum(tw)-total[%net])<1e-6*max(1,abs(total[%net])),text+"the event weights give the timing count")
            BL2Test(abs(sum(dw)-total[%direct])<1e-6*max(1,abs(total[%direct])),text+"the event weights give the direct count")
            Make/FREE/D/N=(DimSize(bands,0)) part=bands[p][%protons]*bands[p][%net]
            BL2Test(abs(sum(part)-total[%direct])<1e-6*max(1,abs(total[%direct])),text+"the bands give the direct count")
        endfor
        if(BL2HasNeutrons(no[i]))
            BL2NeutronWays(no[i])
            Wave ways=sd:neutron_ways
            BL2Test(BL2Near(ways[4][%both],(ways[4][%alpha]+ways[4][%triton])/2,1e-9),"Series "+num2istr(no[i])+": alphas and tritons give their sum")
        endif
    endfor
    return 0
End

// The pictures of the README, drawn from the finished example. The first name is the plot, the
// second one the file in docs/images, and the number is the color table of the map.
StrConstant BL2GuideList="map_side:energy_time_map:0;map:energy_time_map_alone:1;timing:timing_spectrum:0;energy:energy_spectrum:0;net:proton_counting:0;multiplicity:protons_per_opening:0;three_methods:three_methods:0;wave_spec:spec_amp_waveform:0;wave_pre:preamp_waveform:0;pile_spec:spec_amp_pile:1;pile_pre:preamp_pile:1;audit:every_record:0;variants:other_choices:0;scan_end:scan_window_end:0;alpha_triton:alpha_triton:0;regions:monitor_regions:0;ways:neutron_ways:0;by_length:spectra_by_length:0;life:lifetime_fit:0;all_lives:lifetime_by_method:0;choices:lifetime_choices:0;trap:trap:0;"
// Page, file and plot of each picture of the panel.
StrConstant BL2GuidePages="2:overview:map_side;0:files:map_side;1:waveforms:wave_spec;2:protons:net;3:neutrons:alpha_triton;4:trap:trap;5:lifetime:life;6:deep_count:audit;7:tables:timing;"

Function BL2GuidePictures()
    Wave no=root:BL2:SerNo
    NVAR/Z finished=root:BL2:exampleData
    Variable ready=0
    if(numpnts(no)==7 && NVAR_Exists(finished) && finished==1)
        DFREF sd=BL2Folder(no[0])
        Wave runs=sd:run_number
        ready=numpnts(runs)==100
    endif
    if(!ready)
        return BL2Fail("Open the example data first and choose the finished analysis of 700 runs.")
    endif
    String folder=BL2Home()+"docs:images:"
    if(strlen(BL2Home())==0 || !BL2IsFolder(folder))
        NewPath/O/Q/M="Choose a folder for the pictures" BL2pictures
        if(V_flag)
            return -1
        endif
        folder=BL2PathFolder("BL2pictures")
    endif
    return BL2SaveGuide(folder)
End

Function BL2SaveGuide(String folder)
    Wave Set=root:BL2:Set
    SVAR key=root:BL2:plotKey
    Duplicate/FREE Set,keep
    String item,name,missing="",keepKey=key
    Variable i,done=0,n=ItemsInList(BL2GuideList),all=n+ItemsInList(BL2GuidePages)+1
    Set[%PictureKind]=0
    Set[%PictureDPI]=200
    Set[%PictureSize]=0
    Set[%EventKind]=2
    Set[%PileEvents]=1000
    BL2MoveToFile()
    BL2FirstEvent()
    // One graph after the other.
    BL2ProgressOpen("Saving the pictures of the guide")
    for(i=0;i<n;i+=1)
        item=StringFromList(i,BL2GuideList)
        name=StringFromList(1,item,":")
        Set[%Colors]=str2num(StringFromList(2,item,":"))
        ValDisplay bar,win=BL2Progress,value=_NUM:i/all
        TitleBox left,win=BL2Progress,title=name
        DoUpdate/W=BL2Progress
        if(BL2PlotToFile(StringFromList(0,item,":"),folder+name+".png")==0)
            done+=1
        else
            missing+=name+"  "
        endif
    endfor
    BL2ProgressClose()
    Set[%Colors]=0
    // The surface in 3-D. Some computers cannot draw it.
    BL2Surface()
    DoUpdate
    BL2Gizmo("ModifyGizmo/N=BL2Surface3D outputResFactor=4")
    BL2Gizmo("SavePICT/O/WIN=BL2Surface3D/E=-5/RES=200 as \""+folder+"energy_time_surface.png\"")
    // The same surface while it turns, for a moving picture.
    NewPath/C/O/Q/Z BL2pictures,folder+"turning:"
    if(V_flag==0)
        for(i=0;i<24;i+=1)
            BL2SurfaceTurn(25,-45+25*cos(2*pi*i/24))
            DoUpdate
            sprintf name,"SavePICT/O/WIN=BL2Surface3D/E=-5/RES=200 as \"%sturning:view_%02d.png\"",folder,i
            if(BL2Gizmo(name))
                break
            endif
        endfor
    endif
    GetFileFolderInfo/Q/Z folder+"energy_time_surface.png"
    if(V_flag==0)
        done+=1
    else
        missing+="energy_time_surface  "
    endif
    KillWindow/Z BL2Surface3D
    // The panel with a plot that belongs to each page.
    DoWindow/F BL2Panel
    for(i=0;i<ItemsInList(BL2GuidePages);i+=1)
        item=StringFromList(i,BL2GuidePages)
        name="panel_"+StringFromList(1,item,":")
        Set[%Page]=str2num(StringFromList(0,item,":"))
        key=StringFromList(2,item,":")
        BL2ShowPage(1)
        BL2Status("Synthetic data, 700 runs in seven series")
        DoUpdate/W=BL2Panel
        SavePICT/O/Z/WIN=BL2Panel/SNAP=1/E=-5 as folder+name+".png"
        if(V_flag==0)
            done+=1
        else
            missing+=name+"  "
        endif
    endfor
    Set=keep
    key=keepKey
    BL2ShowPage(1)
    String message=num2istr(done)+" of "+num2istr(all)+" pictures are saved in "+folder
    if(strlen(missing))
        message+="   Missing: "+missing
    endif
    BL2Status(message)
    Print message
    DoAlert/T="BL2" 0,message
    return done
End
// Synthetic data: made on this computer, or downloaded

StrConstant BL2DataFile="https://github.com/ripan711/bl2-data-analysis-igor/releases/download/v9.8/example_data.zip"
Constant BL2DataBytes=53000000

// What goes into the made data. The pulses have the shape and the noise of the electronics,
// and the numbers of protons, alphas and tritons follow from the lifetime that is put in.
Constant BL2MakeDecay=700        // decay of the preamp in samples
Constant BL2MakeTau=27           // time constant of the five shaper stages in samples
Constant BL2MakeSpec=6500        // height of one proton in the spec amp, digitizer counts
Constant BL2MakePre=5400         // height of one proton in the preamp, digitizer counts
Constant BL2MakeLead=1200        // samples before the record, where the filtered noise settles
Constant BL2MakeEnds=1.8         // extra trap length from the two end regions, cm
Constant BL2MakeRate=700         // alphas and tritons for each second in all four detectors
Constant BL2MakeThreshold=1750   // threshold of the data acquisition, digitizer counts

// Ask what to make, write the files and analyze them like measured ones.
Function BL2MakeDialog()
    Wave no=root:BL2:SerNo
    Variable choice=2,life=887.7,ms=20
    Prompt choice,"Runs for each trap length",popup,"2 runs, 55 MB on the disk;5 runs, 135 MB;10 runs, 270 MB;25 runs, 670 MB;100 runs, 2.7 GB;"
    Prompt life,"Neutron lifetime to put in (s)"
    Prompt ms,"Trapping time (ms)"
    DoPrompt "Make synthetic data"+SelectString(numpnts(no)>0,"",".  They replace the series that are loaded"),choice,life,ms
    if(V_flag)
        return -1
    endif
    if(!(life>=500 && life<=1500) || !(ms>=1 && ms<=200))
        return BL2Fail("Use a lifetime between 500 and 1500 s and a trapping time between 1 and 200 ms.")
    endif
    String folder=BL2MakeFolder()
    if(strlen(folder)==0)
        return -1
    endif
    return BL2MakeData(folder,str2num(StringFromList(choice-1,"2;5;10;25;100;")),life,ms)
End

// The folder synthetic_data next to the program, or another one when that is not possible.
Function/S BL2MakeFolder()
    String folder=BL2Home()+"synthetic_data:"
    if(strlen(BL2Home())>0)
        NewPath/C/O/Q/Z BL2made,folder
        if(V_flag==0 && BL2IsFolder(folder))
            return folder
        endif
    endif
    NewPath/O/Q/M="Choose an empty folder for the synthetic data" BL2made
    if(V_flag)
        return ""
    endif
    folder=BL2PathFolder("BL2made")
    if(strlen(IndexedFile(BL2made,0,".dat")) || (strlen(IndexedDir(BL2made,0,0)) && !BL2MadeBefore(folder)))
        BL2Fail("This folder has other things in it. Choose an empty folder, so that nothing gets mixed up.")
        return ""
    endif
    return folder
End

Function BL2MadeBefore(String folder)
    GetFileFolderInfo/Q/Z folder+"made_by_BL2.txt"
    return V_flag==0
End

// Seven series with 3 to 9 electrodes. The run numbers are mixed between the series, as in a
// measurement that goes back and forth between the trap lengths.
Function BL2MakeData(String folder,Variable runs,Variable life,Variable ms)
    Wave Set=root:BL2:Set
    Wave/T words=root:BL2:SetText
    Variable i,k,n=7,total=n*runs,ref,events=0,error,series
    Variable effective=BL2EpsilonV(error)
    BL2UseTrap(0)
    // The data follow the lengths and constants in use, so the analysis can find the lifetime again.
    if(numtype(effective+BL2MakeLength(3)+BL2MakeLength(9))!=0)
        return BL2Fail("The lengths of the Mark II trap or the constants of page 6 are not complete.")
    endif
    BL2MakeClean(folder)
    Make/FREE/D/N=(total) order=enoise(1),number=p+1
    Sort order,number
    BL2ProgressOpen("Making "+num2istr(total)+" runs")
    for(i=0;i<n;i+=1)
        series=9201+i
        NewPath/C/O/Q/Z BL2made,folder+num2istr(series)+":"
        if(V_flag)
            BL2ProgressClose()
            return BL2Fail("The folder for series "+num2istr(series)+" could not be made in "+folder)
        endif
        for(k=0;k<runs;k+=1)
            BL2ProgressStep((i*runs+k)/total,"Series "+num2istr(series)+", run "+num2istr(k+1)+" of "+num2istr(runs))
            events+=BL2MakeRun(folder+num2istr(series)+":",series,number[i*runs+k],3+i,life,ms,effective)
        endfor
    endfor
    BL2ProgressClose()
    Open ref as folder+"series.csv"
    fprintf ref,"series,electrodes,trap_ms\n"
    for(i=0;i<n;i+=1)
        fprintf ref,"%d,%d,%g\n",9201+i,3+i,ms
    endfor
    Close ref
    Open ref as folder+"made_by_BL2.txt"
    fprintf ref,"Synthetic data made by the BL2 panel in Igor Pro. They are not measurements.\n\nNeutron lifetime put in: %g s\nExtra trap length of the two ends: %g cm\nTrapping time: %g ms\nRuns for each trap length: %d\n",life,BL2MakeEnds,ms,runs
    Close ref
    // Read them with all three methods, like files of the experiment.
    Set[%ProtonType]=1
    Set[%NeutronType]=6
    Set[%What]=0
    Set[%MaxRuns]=0
    Set[%DataPlace]=0
    Set[%DoSpec]=1
    Set[%DoGauss]=1
    Set[%DoTrap]=1
    Set[%Nonlinear]=0
    words[%RunText]=""
    BL2StandardSettings()
    words[%SourceFolder]=folder
    if(BL2Scan(folder)==0)
        return BL2Fail("The synthetic files could not be found in "+folder)
    endif
    Variable keep=Set[%AutoSave],keepOld=Set[%KeepOld],result
    Set[%AutoSave]=0
    Set[%KeepOld]=0
    result=BL2ReadChosen()
    Set[%AutoSave]=keep
    Set[%KeepOld]=keepOld
    if(result<0)
        return result
    endif
    Variable/G root:BL2:exampleData=1
    SVAR key=root:BL2:plotKey
    Wave no=root:BL2:SerNo
    Set[%Series]=no[numpnts(no)-1]
    Set[%Event]=0
    Set[%Page]=5
    key="life"
    BL2Update()
    BL2ShowPage(1)
    Make/FREE/D/N=(ItemsInList(BL2LifeCols)) out
    BL2FitLife(Set[%Method],Set[%CountBy],-1,out)
    String message=BL2Big(events)+" events in "+num2istr(total)+" runs are ready. Lifetime put in: "+num2str(life)+" s. The analysis gives back "+BL2PM(out[%lifetime],out[%lifetime_sd])+" s."
    BL2Status(message)
    Print "BL2: "+message
    return 0
End

// Take away the files that this function made before. Other files stay.
Function BL2MakeClean(String folder)
    Variable i,j
    String place,list,name
    if(!BL2MadeBefore(folder))
        return 0
    endif
    for(i=9201;i<=9207;i+=1)
        place=folder+num2istr(i)+":"
        if(!BL2IsFolder(place))
            continue
        endif
        NewPath/O/Q/Z BL2made,place
        list=IndexedFile(BL2made,-1,".dat")
        for(j=0;j<ItemsInList(list);j+=1)
            name=StringFromList(j,list)
            if(StringMatch(name,"s_"+num2istr(i)+"_r_*.dat"))
                DeleteFile/Z place+name
            endif
        endfor
    endfor
    return 0
End

// One run with 10,000 trap openings: a proton file and a neutron file. The result is the
// number of events above the threshold.
Function BL2MakeRun(String folder,Variable series,Variable run,Variable electrodes,Variable life,Variable ms,Variable effective)
    Variable openings=10000,flux=BL2MakeRate*(1+gnoise(0.015)),i,j,k,n,count,ref,energy
    Wave Set=root:BL2:Set
    Variable protonTime=ms*1e-3+Set[%ExtraP]*1e-6,neutronTime=ms*1e-3+Set[%ExtraN]*1e-6
    Variable mean0=Set[%EffP]*(BL2MakeLength(electrodes)+BL2MakeEnds)/(life*effective)*flux*protonTime
    // Trapped protons, low energy triggers, protons that decay in flight while the door is
    // open, other pulses, and pulses above the range of the digitizer.
    Make/FREE/D/N=(openings,5) many
    many[][0]=poissonNoise(mean0)
    many[][1]=poissonNoise(0.0012)
    many[][2]=poissonNoise(0.0008)
    many[][3]=poissonNoise(0.0002)
    many[][4]=poissonNoise(0.0003)
    // A row for each pulse: event, sample of its start, energy in protons
    Make/FREE/D/N=(sum(many),3) pulses
    Make/FREE/D/N=(openings) opening=0,first=0
    for(i=0;i<openings;i+=1)
        if(many[i][0]+many[i][1]+many[i][2]+many[i][3]+many[i][4]==0)
            continue
        endif
        opening[n]=i
        first[n]=k
        for(j=0;j<5;j+=1)
            for(count=0;count<many[i][j];count+=1)
                pulses[k][0]=n
                pulses[k][1]=j==0 ? BL2MakeArrival() : 910+enoise(1040)
                switch(j)
                    case 0:
                    case 2:
                        energy=BL2MakeEnergy()
                        break
                    case 1:
                        energy=0.25+expNoise(0.03)
                        break
                    case 3:
                        energy=4.95+enoise(3.55)
                        break
                    case 4:
                        energy=20+enoise(10)
                        break
                endswitch
                pulses[k][2]=energy
                k+=1
            endfor
        endfor
        n+=1
    endfor
    Variable length=BL2Samples+BL2MakeLead,at,m,written=0
    String name
    sprintf name,"%ss_%04d_r_%06d_",folder,series,run
    Open ref as name+"1.dat"
    for(at=0;at<n;at+=m)
        m=min(128,n-at)
        Make/FREE/N=(length,m) white=gnoise(1350),drift=gnoise(20)
        Make/FREE/N=(BL2Samples,m) hiss=gnoise(45)
        Make/FREE/D/N=(m) baseA=-28700+gnoise(25),baseB=-1500+gnoise(350),stamp=opening[at+p]*neutronTime
        // The eight bytes of each time stamp as four words
        Redimension/E=1/W/N=(4,m) stamp
        Make/FREE/WAVE/N=(m) made
        MultiThread made=BL2MakeRecord(pulses,at+p,first[at+p],white,drift,hiss,p,baseA[p],baseB[p],stamp)
        for(i=0;i<m;i+=1)
            Wave record=made[i]
            if(numpnts(record)==BL2Words)
                FBinWrite/B=3/F=2 ref,record
                written+=1
            endif
        endfor
    endfor
    Close ref
    BL2MakeNeutrons(name+"6.dat",openings,flux*neutronTime)
    return written
End

// Length of the central electrodes behind the door, measured or nominal, in cm.
Function BL2MakeLength(Variable electrodes)
    Wave Set=root:BL2:Set,mm=root:BL2:Electrode_mm,gap=root:BL2:Spacer_mm
    Variable a=Set[%Door],b=a+electrodes-1
    if(Set[%LengthFrom]==1)
        return electrodes*(Set[%ElectrodeMM]+Set[%SpacerMM])/10
    endif
    return b<numpnts(mm) ? (sum(mm,a,b)+sum(gap,a,b))/10 : NaN
End

// The door opens 22 µs after the trigger at sample 256. Most protons follow within a few
// microseconds and the last ones within about 12 µs.
Function BL2MakeArrival()
    Variable a=gammaNoise(1.6,1),b=gammaNoise(3.8,1)
    return 256+10*(22.3+12*a/(a+b))
End

// Energy of one proton. A few lose more of it in the dead layer of the detector.
Function BL2MakeEnergy()
    Variable energy=1+gnoise(0.035)
    if(0.5+enoise(0.5)<0.035)
        energy*=1-0.65*(1-(0.5+enoise(0.5))^(1/1.4))
    endif
    return energy
End

// One record of the digitizer with both waveforms, or an empty wave when the pulse stays
// below the threshold. The preamp turns each proton into a step that decays slowly. The spec
// amp takes the decay out and shapes the step into a smooth peak with the form t^5 exp(-t).
ThreadSafe Function/WAVE BL2MakeRecord(Wave pulses,Variable event,Variable row,Wave white,Wave drift,Wave hiss,Variable col,Variable baseA,Variable baseB,Wave stamp)
    Variable lead=BL2MakeLead,length=DimSize(white,0),i,keep=exp(-1/BL2MakeDecay),a=exp(-1/BL2MakeTau)
    Variable now,before=0,slow=0,u1=0,u2=0,u3=0,u4=0,u5=0,y1=0,y2=0,y3=0,y4=0,y5=0,y6=0,rows=DimSize(pulses,0)
    // The largest value of (n/tau)^5 exp(-n/tau) is 5^5 exp(-5), at n = 5 tau.
    Variable scale=BL2MakeSpec/BL2MakePre/(BL2MakeTau^5*5^5*exp(-5))
    Variable c1=a*scale,c2=26*a^2*scale,c3=66*a^3*scale,c4=26*a^4*scale,c5=a^5*scale
    Make/FREE/D/N=(length) steps=0
    do
        if(row>=rows)
            break
        endif
        if(pulses[row][0]!=event)
            break
        endif
        i=ceil(pulses[row][1])+lead
        if(i<length)
            steps[i,length-1]+=BL2MakePre*pulses[row][2]*exp(-(p-lead-pulses[row][1])/BL2MakeDecay)
        endif
        row+=1
    while(1)
    Make/FREE/D/N=(BL2Samples) spec,pre
    for(i=0;i<length;i+=1)
        slow=keep*slow+drift[i][col]
        now=steps[i]+white[i][col]+slow
        y1=a*y1+c1*u1+c2*u2+c3*u3+c4*u4+c5*u5
        y2=a*y2+y1
        y3=a*y3+y2
        y4=a*y4+y3
        y5=a*y5+y4
        y6=a*y6+y5
        u5=u4
        u4=u3
        u3=u2
        u2=u1
        u1=now-keep*before
        before=now
        if(i>=lead)
            spec[i-lead]=y6+baseA+hiss[i-lead][col]
            pre[i-lead]=now+baseB
        endif
    endfor
    // The digitizer stores 12 bits at the left of a 16-bit word.
    spec=limit(16*round(spec[p]/16),-32768,32752)
    pre=limit(16*round(pre[p]/16),-32768,32752)
    if(WaveMax(spec)-baseA<=BL2MakeThreshold)
        Make/FREE/W/N=0 none
        return none
    endif
    Make/FREE/W/N=(BL2Words) record
    record[0,3]=stamp[p][col]
    record[4,BL2Samples+3]=spec[p-4]
    record[BL2Samples+4,BL2Samples+7]=stamp[p-BL2Samples-4][col]
    record[BL2Samples+8,BL2Words-1]=pre[p-BL2Samples-8]
    return record
End

// The neutron file has 22 running counts. Each detector uses four of them, one for every
// threshold: everything, alphas and tritons, tritons, and what lies above the tritons.
Function BL2MakeNeutrons(String path,Variable openings,Variable perOpening)
    Variable d,i,half,s1,s2,s3,s4,ref
    Make/FREE/I/N=(openings,BL2Channels) counts=0
    Make/FREE/D/N=4 share={0.2515,0.249,0.252,0.2475}
    for(d=0;d<4;d+=1)
        half=0.5*perOpening*share[d]
        Make/FREE/D/N=(openings,4) one
        one[][0]=poissonNoise(0.02*half)
        one[][1]=poissonNoise(1.002*half)
        one[][2]=poissonNoise(1.002*half)
        one[][3]=poissonNoise(0.004*half)
        s1=0
        s2=0
        s3=0
        s4=0
        for(i=0;i<openings;i+=1)
            s4+=one[i][3]
            s3+=one[i][3]+one[i][2]
            s2+=one[i][3]+one[i][2]+one[i][1]
            s1+=one[i][3]+one[i][2]+one[i][1]+one[i][0]
            counts[i][4*d]=s1
            counts[i][4*d+1]=s2
            counts[i][4*d+2]=s3
            counts[i][4*d+3]=s4
        endfor
    endfor
    Open ref as path
    FBinWrite/B=3/F=3 ref,counts
    Close ref
    return 0
End

// Get the finished synthetic data from the page of the program and unpack them.
Function BL2Download()
    String home=BL2Home(),packed
    if(strlen(home)==0)
        NewPath/O/Q/M="Choose the folder where the synthetic data should go" BL2example
        if(V_flag)
            return -1
        endif
        home=BL2PathFolder("BL2example")
    endif
    // A file that somebody has put here already is used and stays.
    packed=home+"example_data.zip"
    Variable failed=0,answer=200,here=BL2WholeZip(packed)
    if(here)
        BL2Busy("Unpacking the synthetic data","This takes a few seconds.")
    else
        packed=home+"BL2_download.zip"
        BL2Busy("Downloading 53 MB of synthetic data","This takes a minute or two. Igor does not react until they are here.")
        URLRequest/O/Z/TIME=1800/FILE=packed url=BL2DataFile
        answer=V_flag==0 ? V_responseCode : 0
        failed=answer!=200
        failed=failed || !BL2WholeZip(packed)
    endif
    if(!failed)
        BL2Unzip(packed,home)
        failed=!BL2IsFolder(home+"example_data:analysis:")
    endif
    if(!here)
        DeleteFile/Z packed
    endif
    BL2ProgressClose()
    if(failed)
        if(here)
            return BL2Fail("The file example_data.zip next to the program could not be unpacked. Unpack it yourself, or delete it and try again.")
        endif
        BL2Status("The download did not work.")
        // 404 is the answer of GitHub for a file that is not there.
        DoAlert/T="BL2" 1,SelectString(answer==404,"The synthetic data could not be downloaded. Is this computer online?","The synthetic data are not on GitHub at the moment.")+"\r\rIs the folder example_data already on this computer? Press Yes to find it."
        if(V_flag!=1)
            return -1
        endif
        String found=BL2AskExample()
        if(strlen(found)==0)
            return -1
        endif
        return BL2LoadExample(found,1)
    endif
    BL2Remember(home+"example_data:")
    return BL2LoadExample(home+"example_data:",1)
End

Function BL2WholeZip(String path)
    GetFileFolderInfo/Q/Z path
    if(V_flag!=0)
        return 0
    endif
    return V_isFile && V_logEOF>=0.9*BL2DataBytes
End

// Unpack a zip file with the tools of the computer.
Function BL2Unzip(String packed,String folder)
    String script,from,into
    if(BL2OnWindows())
        from=ParseFilePath(5,packed,"\\",0,0)
        into=ParseFilePath(5,folder,"\\",0,0)
        sprintf script,"powershell.exe -NoProfile -Command \"Expand-Archive -Force -LiteralPath '%s' -DestinationPath '%s'\"",from,into
        ExecuteScriptText/B/W=600/Z script
    else
        from=ParseFilePath(5,packed,"/",0,0)
        into=ParseFilePath(5,folder,"/",0,0)
        sprintf script,"do shell script \"/usr/bin/unzip -oq \" & quoted form of \"%s\" & \" -d \" & quoted form of \"%s\"",from,into
        ExecuteScriptText/Z script
    endif
    return V_flag
End
// The trap lengths and the constants of the lifetime, with a window for each of them. A window
// works on copies, and the button "Use these values" puts them into the analysis.

StrConstant BL2TrapNames="Mark II;Mark III;Other;"
Constant BL2TrapNumbers=6    // ElectrodeMM, SpacerMM, Door, MirrorEl, LengthFrom, LengthSD
StrConstant BL2TrapKeys="ElectrodeMM;SpacerMM;Door;MirrorEl;LengthFrom;LengthSD;"

// Each trap keeps its own lengths and factors in root:BL2:Traps:T0, T1 and T2. The waves
// Electrode_mm, Spacer_mm, Nonlinearity and NonlinearitySD in root:BL2 belong to the trap in use.
Function/DF BL2TrapFolder(Variable kind)
    NewDataFolder/O root:BL2:Traps
    String path="root:BL2:Traps:T"+num2istr(kind)
    if(!DataFolderExists(path))
        NewDataFolder $path
        DFREF fresh=$path
        BL2StandardTrap(kind,fresh)
    endif
    DFREF d=$path
    return d
End

// Mark II lengths are from Table I of Nico et al., Phys. Rev. C 71, 055502 (2005). The measured
// lengths of the Mark III trap are blinded until the end of BL2, so their places are empty and
// the nominal lengths are used. The nonlinearity factors are Tables 5.3 and 5.4 of my dissertation.
Function BL2StandardTrap(Variable kind,DFREF d)
    Make/O/D/N=(BL2TrapNumbers) d:Numbers/WAVE=n
    Make/O/D/N=(BL2MaxElectrodes()) d:Factor/WAVE=f=NaN,d:FactorSD/WAVE=fs=NaN
    if(kind==0)
        n={18.6,3,3,3,0,0}
        Make/O/D/N=16 d:Electrode/WAVE=e2,d:Spacer/WAVE=s2
        e2={18.600,18.479,18.646,18.591,18.759,18.573,18.481,18.550,18.600,18.599,18.576,18.562,18.593,18.558,18.586,18.600}
        s2={3.000,3.005,2.951,3.014,2.997,3.002,3.008,3.003,3.019,3.002,3.001,2.998,3.005,2.929,3.002,0}
        f[3,10]={1.015366,1.013201,1.011356,1.009582,1.008389,1.007388,1.005114,1.012312}
        fs[3,10]={0.000174,0.000178,0.000181,0.000184,0.000188,0.000191,0.000194,0.000199}
    elseif(kind==1)
        n={26.6,4.8,2,2,1,0}
        Make/O/D/N=12 d:Electrode/WAVE=e3=NaN,d:Spacer/WAVE=s3=p==11 ? 0 : NaN
        f[2,8]={1.025863,1.018887,1.014843,1.012441,1.010301,1.008949,1.005354}
        fs[2,8]={0.000176,0.000180,0.000185,0.000190,0.000194,0.000199,0.000203}
    else
        n={18.6,3,3,3,1,0}
        Make/O/D/N=16 d:Electrode/WAVE=e4=NaN,d:Spacer/WAVE=s4=p==15 ? 0 : NaN
    endif
    return 0
End

// Put the lengths, the factors and the numbers of the trap in use into its folder.
Function BL2KeepTrap()
    DFREF base=root:BL2
    Wave Set=base:Set
    Wave/Z e=base:Electrode_mm,sp=base:Spacer_mm,f=base:Nonlinearity,fs=base:NonlinearitySD
    if(!WaveExists(e) || !WaveExists(sp) || !WaveExists(f) || !WaveExists(fs))
        return -1
    endif
    DFREF d=BL2TrapFolder(Set[%Trap])
    Duplicate/O e,d:Electrode
    Duplicate/O sp,d:Spacer
    Duplicate/O f,d:Factor
    Duplicate/O fs,d:FactorSD
    Wave n=d:Numbers
    Variable i
    for(i=0;i<BL2TrapNumbers;i+=1)
        n[i]=Set[%$(StringFromList(i,BL2TrapKeys))]
    endfor
    return 0
End

Function BL2FetchTrap(Variable kind)
    DFREF base=root:BL2
    Wave Set=base:Set
    DFREF d=BL2TrapFolder(kind)
    Wave n=d:Numbers,e=d:Electrode,sp=d:Spacer,f=d:Factor,fs=d:FactorSD
    Variable i
    Duplicate/O e,base:Electrode_mm
    Duplicate/O sp,base:Spacer_mm
    Duplicate/O f,base:Nonlinearity
    Duplicate/O fs,base:NonlinearitySD
    Set[%Trap]=kind
    for(i=0;i<BL2TrapNumbers;i+=1)
        Set[%$(StringFromList(i,BL2TrapKeys))]=n[i]
    endfor
    return 0
End

// Change to another trap. The values of the old one stay in its folder.
Function BL2UseTrap(Variable kind)
    BL2KeepTrap()
    return BL2FetchTrap(kind)
End

// The electrodes and spacers for a drawing: the lengths in use, and the nominal ones where a
// measured length is missing.
Function BL2DrawnLengths(Wave mm,Wave gap)
    DFREF base=root:BL2
    Wave Set=base:Set,e=base:Electrode_mm,sp=base:Spacer_mm
    Variable n=numpnts(e)
    Redimension/N=(n) mm,gap
    mm=(Set[%LengthFrom]==0 && numtype(e[p])==0) ? e[p] : Set[%ElectrodeMM]
    gap=(Set[%LengthFrom]==0 && numtype(sp[p])==0) ? sp[p] : (p<n-1 ? Set[%SpacerMM] : 0)
    return n
End

// Relative error of the slope when every electrode and every spacer has the error LengthSD.
// The same pieces are part of several trap lengths, so their errors do not average out like
// independent ones. row has the series of each point of the fit.
Function BL2LengthError(Wave length,Wave error,Wave row)
    DFREF base=root:BL2
    Wave Set=base:Set,e=base:SerElec,ff=base:SerFirst,le=base:SerLen,mm=base:Electrode_mm
    Variable i,k,n=numpnts(length),sw=0,mx=0,sxx=0,total=0,part,first
    if(!(Set[%LengthSD]>0))
        return 0
    endif
    Make/FREE/D/N=(n) w=1/error[p]^2
    for(i=0;i<n;i+=1)
        sw+=w[i]
        mx+=w[i]*length[i]
    endfor
    mx/=sw
    for(i=0;i<n;i+=1)
        sxx+=w[i]*(length[i]-mx)^2
    endfor
    for(k=1;k<=numpnts(mm);k+=1)
        part=0
        for(i=0;i<n;i+=1)
            first=numtype(ff[row[i]])==0 ? ff[row[i]] : Set[%Door]+1
            if(!(le[row[i]]>0) && k>=first && k<first+e[row[i]])
                part+=w[i]*(length[i]-mx)/sxx
            endif
        endfor
        // One electrode and one spacer
        total+=2*(part*Set[%LengthSD]/10)^2
    endfor
    return sqrt(total)
End

// Windows

// Key, key of the uncertainty, name and unit of each value
StrConstant BL2ValueRows="Density,DensitySD,Areal density of the Li-6 deposit,µg/cm²;Solid,SolidSD,Solid angle of the detectors  Ω/4π,10^-3;Sigma,SigmaSD,Li-6 cross section at v0,barn;Mass,MassSD,Atomic weight of Li-6,g/mol;Avogadro,,Avogadro's number,10^23/mol;V0,,Thermal neutron velocity v0,m/s;Eps0,Eps0SD,Monitor efficiency ε0.  0 = from the rows above,10^-5;EffP,EffPSD,Proton detection efficiency εp,;ExtraP,,Proton time in each cycle beyond the trapping,µs;ExtraN,,Neutron time in each cycle beyond the trapping,µs;PostScale,,Background under α + t over the counts above it,;"

// The standard values of BL2SettingList are those of version 0.4 of the BL2 standard analysis, with
// the cross section of Li-6 from ENDF/B-VII.0. Nico et al., Phys. Rev. C 71, 055502 (2005), used the
// older one of ENDF/B-VI. These are the values that differ.
StrConstant BL2Nico2005="Sigma=941;SigmaSD=1.3;Mass=6.01512;MassSD=0;SolidSD=0.004196;"

// One value of the constants: 0 in use, 1 standard analysis v0.4, 2 Nico 2005
Function BL2ValueOf(String key,Variable from)
    Wave Set=root:BL2:Set
    if(from==0)
        return Set[%$key]
    endif
    String text=StringByKey(key,BL2Nico2005,"=")
    if(from==1 || strlen(text)==0)
        text=StringByKey(key,BL2SettingList(),"=")
    endif
    return str2num(text)
End

// The values that belong to ε0 and v0
StrConstant BL2ValueSet="Density;DensitySD;Solid;SolidSD;Sigma;SigmaSD;Mass;MassSD;Avogadro;V0;Eps0;Eps0SD;"
StrConstant BL2ValueSets="BL2 standard analysis v0.4;Nico et al. 2005;My own values;"

// Which set is in use: 0 standard analysis v0.4, 1 Nico 2005, 2 other values
Function BL2ValueSource()
    Variable from,i,same
    String key
    for(from=1;from<3;from+=1)
        same=1
        for(i=0;i<ItemsInList(BL2ValueSet);i+=1)
            key=StringFromList(i,BL2ValueSet)
            if(BL2ValueOf(key,0)!=BL2ValueOf(key,from))
                same=0
            endif
        endfor
        if(same)
            return from-1
        endif
    endfor
    return 2
End

// Use one of the two sets, or go back to your own values. They are kept in ownValues when
// another set is chosen. The window opens for your own values, so that they can be typed.
Function BL2ChooseValues(Variable choice)
    DFREF base=root:BL2
    Wave Set=base:Set
    Variable i
    String key,text=""
    if(BL2ValueSource()==2)
        for(i=0;i<ItemsInList(BL2ValueSet);i+=1)
            key=StringFromList(i,BL2ValueSet)
            sprintf text,"%s%s=%.15g;",text,key,Set[%$key]
        endfor
        String/G base:ownValues=text
    endif
    SVAR/Z own=base:ownValues
    for(i=0;i<ItemsInList(BL2ValueSet);i+=1)
        key=StringFromList(i,BL2ValueSet)
        if(choice<2)
            Set[%$key]=BL2ValueOf(key,choice+1)
        elseif(SVAR_Exists(own))
            Set[%$key]=str2num(StringByKey(key,own,"="))
        endif
    endfor
    BL2Touch()
    BL2Update()
    if(choice==2)
        BL2ValuesOpen()
        BL2Status("Type your own numbers into the window and press Use these values.")
    else
        BL2Status("ε0 and v0 now come from:  "+StringFromList(choice,BL2ValueSets))
    endif
    return 0
End

// The window with the constants shows the values in use again.
Function BL2ValuesAgain()
    if(WinType("BL2Values"))
        BL2FillValues(0)
        TitleBox now,win=BL2Values,title=BL2ValuesText()
    endif
    return 0
End

Function BL2FillValues(Variable from)
    DFREF g=root:BL2:Lists
    Variable i,n=ItemsInList(BL2ValueRows)
    String item,key
    Make/O/T/N=(n,4) g:valueText/WAVE=a=""
    Make/O/B/N=(n,4) g:valueMark/WAVE=b=0
    BL2LabelsText(a,1,"Quantity;Value;±;Unit;")
    for(i=0;i<n;i+=1)
        item=StringFromList(i,BL2ValueRows)
        a[i][0]=StringFromList(2,item,",")
        a[i][3]=StringFromList(3,item,",")
        key=StringFromList(0,item,",")
        a[i][1]=BL2Cell(BL2ValueOf(key,from),"%.12g")
        b[i][1]=2
        key=StringFromList(1,item,",")
        if(strlen(key))
            a[i][2]=BL2Cell(BL2ValueOf(key,from),"%.12g")
            b[i][2]=2
        endif
    endfor
    return n
End

Function BL2ValuesOpen()
    DFREF g=root:BL2:Lists
    DoWindow/F BL2Values
    if(V_flag)
        return 0
    endif
    BL2FillValues(0)
    Wave/T a=g:valueText
    Wave b=g:valueMark
    NewPanel/K=1/N=BL2Values/W=(180,120,780,500) as "BL2   |   Constants and efficiencies"
    DefaultGUIFont/W=BL2Values all={"Arial",12,0},panel={"Arial",12,0}
    ModifyPanel/W=BL2Values fixedSize=1,cbRGB=(60500,62200,63800)
    TitleBox head,win=BL2Values,pos={16,12},frame=0,fSize=14,fStyle=1,fColor=(2200,24000,25000),title="Values that turn the slope into the lifetime.  Click a number to change it"
    ListBox valueList,win=BL2Values,pos={16,40},size={568,232},listWave=a,selWave=b,mode=6,selRow=-1,widths={300,110,90,66},fSize=12,frame=2,editStyle=1
    TitleBox now,win=BL2Values,pos={18,280},frame=0,fSize=12,fColor=(3600,13000,18000),title=BL2ValuesText()
    Button valuesUse,win=BL2Values,pos={16,338},size={180,28},title="Use these values",fSize=12,fStyle=1,fColor=(5300,28600,29600),valueColor=(2200,12000,17000),proc=BL2ButtonProc
    Button valuesNico,win=BL2Values,pos={364,338},size={130,28},title="Nico et al. 2005",fSize=12,proc=BL2ButtonProc
    Button valuesV04,win=BL2Values,pos={206,338},size={148,28},title="BL2 standard v0.4",fSize=12,proc=BL2ButtonProc
    Button valuesClose,win=BL2Values,pos={504,338},size={80,28},title="Close",fSize=12,proc=BL2ButtonProc
    return 0
End

Function/S BL2ValuesText()
    Wave Set=root:BL2:Set
    DFREF res=BL2Results()
    Wave/Z life=res:life
    Variable error,value=BL2EpsilonV(error)/(100*Set[%V0])
    String text,more
    sprintf text,"ε0 and v0 from:  %s\rτ = εp / (slope × ε0 × v0),   ε0 = (%.5f ± %.5f) × 10^-5",StringFromList(BL2ValueSource(),BL2ValueSets),1e5*value,1e5*error/(100*Set[%V0])
    if(WaveExists(life))
        if(numtype(life[%lifetime])==0)
            sprintf more,"\rLifetime  %.2f ± %.2f s.   Counting %.2f s,  monitor %.2f s,  εp %.2f s,  lengths %.2f s",life[%lifetime],life[%lifetime_sd],life[%counting_sd],life[%monitor_sd],life[%proton_eff_sd],life[%length_sd]
            text+=more
        endif
    endif
    return text
End

// Read one cell. The result is empty when the number is possible.
Function/S BL2CellProblem(String cell,String name,Variable low,Variable zeroAllowed,Variable &value)
    cell=ReplaceString(" ",cell,"")
    value=str2num(cell)
    if(!GrepString(cell,"^[+-]?[0-9]*[.]?[0-9]+[.]?([eE][+-]?[0-9]+)?$") || numtype(value)!=0 || value<low || (value==0 && !zeroAllowed))
        return "\""+cell+"\" is not a possible number for:  "+name
    endif
    return ""
End

Function BL2ValuesUse()
    DFREF g=root:BL2:Lists
    Wave Set=root:BL2:Set
    Wave/T a=g:valueText
    Variable i,n=DimSize(a,0),value
    String item,key,problem
    Duplicate/FREE Set,fresh
    for(i=0;i<n;i+=1)
        item=StringFromList(i,BL2ValueRows)
        key=StringFromList(0,item,",")
        problem=BL2CellProblem(a[i][1],a[i][0],0,WhichListItem(key,"Eps0;ExtraP;ExtraN;PostScale;")>=0,value)
        if(strlen(problem))
            return BL2Fail(problem)
        endif
        fresh[%$key]=value
        key=StringFromList(1,item,",")
        if(strlen(key))
            problem=BL2CellProblem(a[i][2],"the uncertainty of "+a[i][0],0,1,value)
            if(strlen(problem))
                return BL2Fail(problem)
            endif
            fresh[%$key]=value
        endif
    endfor
    if(fresh[%EffP]>1)
        return BL2Fail("The proton detection efficiency cannot be above 1.")
    endif
    if(fresh[%Solid]>1000)
        return BL2Fail("The solid angle Ω/4π is in units of 10^-3, for example 4.196.")
    endif
    Set=fresh
    String moved=BL2OnePlace(-2)
    BL2Touch()
    BL2Update()
    if(strlen(moved))
        BL2Fail(moved)
    endif
    if(WinType("BL2Values"))
        TitleBox now,win=BL2Values,title=BL2ValuesText()
    endif
    BL2Status("The new values are in use. All rates and lifetimes follow them.")
    return 0
End

// Three decimals, or more when the number has more.
Function/S BL2Millimeters(Variable value)
    if(numtype(value)==0 && abs(1000*value-round(1000*value))>1e-6)
        return BL2Cell(value,"%.9g")
    endif
    return BL2Cell(value,"%.3f")
End

Function BL2FillTrap(DFREF d)
    DFREF g=root:BL2:Lists
    Wave v=d:Numbers,e=d:Electrode,sp=d:Spacer,f=d:Factor,fs=d:FactorSD
    Variable n=numpnts(e),i
    Make/O/T/N=(6,2) g:trapText/WAVE=a=""
    Make/O/B/N=(6,2) g:trapMark/WAVE=b=2*(q==1)
    BL2LabelsText(a,1,"Quantity;Value;")
    a[][0]=StringFromList(p,"Nominal electrode (mm);Nominal spacer or gap (mm);Electrodes in the door;Electrodes in the mirror;Electrodes in the whole trap;Error of each length (mm), 0 = left out;")
    for(i=0;i<4;i+=1)
        a[i][1]=BL2Cell(v[i],"%.9g")
    endfor
    a[4][1]=num2istr(n)
    a[5][1]=BL2Cell(v[5],"%.9g")
    Make/O/T/N=(n,3) g:lengthText/WAVE=c=""
    Make/O/B/N=(n,3) g:lengthMark/WAVE=m=2*(q>0)
    BL2LabelsText(c,1,"No.;Electrode;Spacer after it;")
    c[][0]=num2istr(p+1)
    c[][1]=BL2Millimeters(e[p])
    c[][2]=BL2Millimeters(sp[p])
    Make/O/T/N=(n,3) g:factorText/WAVE=h=""
    Make/O/B/N=(n,3) g:factorMark/WAVE=k=2*(q>0)
    BL2LabelsText(h,1,"Central;Factor;±;")
    h[][0]=num2istr(p+1)
    h[][1]=BL2Cell(p+1<numpnts(f) ? f[p+1] : NaN,"%.9g")
    h[][2]=BL2Cell(p+1<numpnts(fs) ? fs[p+1] : NaN,"%.9g")
    return n
End

Function BL2TrapOpen()
    DFREF g=root:BL2:Lists
    Wave Set=root:BL2:Set
    BL2KeepTrap()
    BL2FillTrap(BL2TrapFolder(Set[%Trap]))
    DoWindow/F BL2TrapValues
    if(V_flag)
        BL2TrapHead()
        return 0
    endif
    Wave/T a=g:trapText,c=g:lengthText,h=g:factorText
    Wave b=g:trapMark,m=g:lengthMark,k=g:factorMark
    NewPanel/K=1/N=BL2TrapValues/W=(160,80,820,640) as "BL2   |   Lengths of the trap"
    DefaultGUIFont/W=BL2TrapValues all={"Arial",12,0},panel={"Arial",12,0}
    ModifyPanel/W=BL2TrapValues fixedSize=1,cbRGB=(60500,62200,63800)
    TitleBox head,win=BL2TrapValues,pos={16,12},frame=0,fSize=14,fStyle=1,fColor=(2200,24000,25000),title=" "
    TitleBox from,win=BL2TrapValues,pos={16,34},frame=0,fSize=11,fColor=(26000,28000,32000),title=" "
    ListBox trapList,win=BL2TrapValues,pos={16,70},size={300,142},listWave=a,selWave=b,mode=6,selRow=-1,widths={210,76},fSize=12,frame=2,editStyle=1
    TitleBox t1,win=BL2TrapValues,pos={336,52},frame=0,fSize=12,fStyle=1,fColor=(2200,24000,25000),title="Measured lengths (mm)"
    ListBox lengthList,win=BL2TrapValues,pos={336,70},size={308,390},listWave=c,selWave=m,mode=6,selRow=-1,widths={40,116,116},fSize=12,frame=2,editStyle=1
    TitleBox t2,win=BL2TrapValues,pos={16,222},frame=0,fSize=12,fStyle=1,fColor=(2200,24000,25000),title="Nonlinearity factors by central electrodes"
    ListBox factorList,win=BL2TrapValues,pos={16,240},size={300,220},listWave=h,selWave=k,mode=6,selRow=-1,widths={60,110,100},fSize=12,frame=2,editStyle=1
    Button trapPaste,win=BL2TrapValues,pos={336,470},size={148,26},title="Paste two columns",fSize=12,proc=BL2ButtonProc
    Button trapNominal,win=BL2TrapValues,pos={496,470},size={148,26},title="Fill with nominal",fSize=12,proc=BL2ButtonProc
    Button trapUse,win=BL2TrapValues,pos={16,516},size={200,28},title="Use these values",fSize=12,fStyle=1,fColor=(5300,28600,29600),valueColor=(2200,12000,17000),proc=BL2ButtonProc
    Button trapStandard,win=BL2TrapValues,pos={230,516},size={200,28},title="Standard values",fSize=12,proc=BL2ButtonProc
    Button trapClose,win=BL2TrapValues,pos={444,516},size={200,28},title="Close",fSize=12,proc=BL2ButtonProc
    BL2TrapHead()
    return 0
End

Function BL2TrapHead()
    Wave Set=root:BL2:Set
    TitleBox head,win=BL2TrapValues,title=StringFromList(Set[%Trap],BL2TrapNames)+" trap,  "+StringFromList(Set[%LengthFrom],"measured;nominal;")+" lengths in use.  Click a number to change it"
    TitleBox from,win=BL2TrapValues,title=StringFromList(Set[%Trap],"Measured lengths from Nico et al., Phys. Rev. C 71, 055502 (2005), Table I.;The measured lengths are blinded until the end of BL2. Type or paste them here then.;Type or paste the lengths of your trap.;")
    return 0
End

// Two columns from the clipboard, electrode and spacer, for example from a spreadsheet.
Function BL2TrapPaste()
    DFREF g=root:BL2:Lists
    Wave/T c=g:lengthText,a=g:trapText
    Wave m=g:lengthMark
    String text=ReplaceString("\n",ReplaceString("\r\n",GetScrapText(),"\r"),"\r"),line
    Variable i,n=ItemsInList(text,"\r"),k=0
    Make/FREE/T/N=(n,2) fresh=""
    for(i=0;i<n;i+=1)
        line=TrimString(ReplaceString(",",ReplaceString(";",ReplaceString("\t",StringFromList(i,text,"\r")," ")," ")," "))
        do
            if(strsearch(line,"  ",0)<0)
                break
            endif
            line=ReplaceString("  ",line," ")
        while(1)
        if(numtype(str2num(line))!=0)
            continue
        endif
        fresh[k][0]=StringFromList(0,line," ")
        fresh[k][1]=StringFromList(1,line," ")
        k+=1
    endfor
    if(k==0 || k>BL2MaxElectrodes()-1)
        return BL2Fail("Copy two columns of numbers first: the electrodes, and next to them the spacer after each one.")
    endif
    Redimension/N=(k,-1) c,m
    c[][0]=num2istr(p+1)
    c[][1]=fresh[p][0]
    c[][2]=SelectString(strlen(fresh[p][1])>0,SelectString(p==k-1,"","0"),fresh[p][1])
    m=2*(q>0)
    a[4][1]=num2istr(k)
    return 0
End

Function BL2TrapNominal()
    DFREF g=root:BL2:Lists
    Wave/T c=g:lengthText,a=g:trapText
    Variable n=DimSize(c,0)
    c[][1]=a[0][1]
    c[][2]=SelectString(p==n-1,a[1][1],"0")
    return 0
End

Function BL2TrapUse()
    DFREF g=root:BL2:Lists
    DFREF base=root:BL2
    Wave Set=base:Set
    Wave/T a=g:trapText,c=g:lengthText,h=g:factorText
    Variable i,j,value,n,total=0
    String problem,name
    Make/FREE/D/N=6 v
    for(i=0;i<6;i+=1)
        problem=BL2CellProblem(a[i][1],a[i][0],0,i>0 && i!=4,value)
        if(strlen(problem)==0 && i>=2 && i<=4 && !BL2Whole(value,i==4 ? 1 : 0,BL2MaxElectrodes()-1))
            problem="A whole number is needed for:  "+a[i][0]
        endif
        if(strlen(problem))
            return BL2Fail(problem)
        endif
        v[i]=value
    endfor
    n=v[4]
    if(v[2]+v[3]+1>n)
        return BL2Fail("Door, mirror and one central electrode need more electrodes than the whole trap has.")
    endif
    // Empty lengths are allowed as long as they are not known.
    Make/FREE/D/N=(n,2) mm=NaN
    for(i=0;i<min(n,DimSize(c,0));i+=1)
        for(j=0;j<2;j+=1)
            if(strlen(ReplaceString(" ",c[i][j+1],""))==0)
                continue
            endif
            problem=BL2CellProblem(c[i][j+1],SelectString(j,"electrode ","spacer after electrode ")+num2istr(i+1),0,j,value)
            if(strlen(problem))
                return BL2Fail(problem)
            endif
            mm[i][j]=value
        endfor
    endfor
    Make/FREE/D/N=(BL2MaxElectrodes(),2) ff=NaN
    for(i=0;i<DimSize(h,0);i+=1)
        for(j=0;j<2;j+=1)
            if(strlen(ReplaceString(" ",h[i][j+1],""))==0)
                continue
            endif
            problem=BL2CellProblem(h[i][j+1],"the nonlinearity factor of "+num2istr(i+1)+" electrodes",0,j,value)
            if(strlen(problem))
                return BL2Fail(problem)
            endif
            ff[i+1][j]=value
        endfor
        if(numtype(ff[i+1][0])==0 && numtype(ff[i+1][1])!=0)
            ff[i+1][1]=0
        endif
    endfor
    Make/O/D/N=(n) base:Electrode_mm/WAVE=e=mm[p][0],base:Spacer_mm/WAVE=sp=mm[p][1]
    if(numtype(sp[n-1])!=0)
        sp[n-1]=0
    endif
    Make/O/D/N=(BL2MaxElectrodes()) base:Nonlinearity/WAVE=f=ff[p][0],base:NonlinearitySD/WAVE=fs=ff[p][1]
    Set[%ElectrodeMM]=v[0]
    Set[%SpacerMM]=v[1]
    Set[%Door]=v[2]
    Set[%MirrorEl]=v[3]
    Set[%LengthSD]=v[5]
    BL2KeepTrap()
    BL2FillTrap(BL2TrapFolder(Set[%Trap]))
    if(WinType("BL2TrapValues"))
        BL2TrapHead()
    endif
    BL2Touch()
    BL2Update()
    String text="The new values of the "+StringFromList(Set[%Trap],BL2TrapNames)+" trap are in use."
    if(Set[%LengthFrom]==1)
        text+=" The analysis uses its nominal lengths. The menu on page 5 changes to the measured ones."
    endif
    BL2Status(text)
    return 0
End

// The buttons of both windows
Function BL2ValuesCommand(String what)
    Wave Set=root:BL2:Set
    strswitch(what)
        case "lengthTable":
            return BL2TrapOpen()
        case "values":
            return BL2ValuesOpen()
        case "valuesUse":
            return BL2ValuesUse()
        case "valuesNico":
        case "valuesV04":
            // Only the window changes. "Use these values" puts them into the analysis.
            BL2FillValues(cmpstr(what,"valuesV04")==0 ? 1 : 2)
            return 0
        case "valuesClose":
            // Igor must be done with the button before its window goes away.
            Execute/P/Q/Z "KillWindow/Z BL2Values"
            return 0
        case "trapUse":
            return BL2TrapUse()
        case "trapStandard":
            // Only the window changes. Nothing is in use before the other button is pressed.
            NewDataFolder/O root:BL2:Lists:standard
            DFREF d=root:BL2:Lists:standard
            BL2StandardTrap(Set[%Trap],d)
            BL2FillTrap(d)
            KillDataFolder/Z d
            return 0
        case "trapPaste":
            return BL2TrapPaste()
        case "trapNominal":
            return BL2TrapNominal()
        case "trapClose":
            // Igor must be done with the button before its window goes away.
            Execute/P/Q/Z "KillWindow/Z BL2TrapValues"
            return 0
    endswitch
    return -1
End
// Names and symbols
//
// What every symbol, control, wave and column means. The notebook "Names and symbols", the tips
// of the panel and the notes of the waves all come from the lists in this file.
// A row is name~text on the panel~unit~meaning.

StrConstant BL2NameParts="how;symbols;equations;units;page_top;page_0;page_1;page_2;page_3;page_4;page_5;page_6;page_7;hidden;events;each;spec;gauss;trap;runs;matrices;count;band;runrate;monitor;results;trend;rates;life;summary;runtable;deep;base;folders;saved;"

// The first row is the title of the part.
Function/S BL2NameRows(String part)
    String text=""
    strswitch(part)
        case "how":
            text+="How the names are built|"
            text+="spec_, gauss_, trap_~~~The method that made the number: spec amp maximum, Gaussian fit or trapezoid filter|_sd~~~Uncertainty (one standard deviation) of the wave or column with the same name before it|_kev, _us, _mb, _s, _ms, _cm~~~The unit: keV, microseconds, megabytes, seconds, milliseconds, centimeters|"
            text+="event_, run_, total_~~~One point for each event, one point for each run, or the sum of the whole series|S9107~~~The data folder of series 9107. Tables have the number at the end, for example runs_9107|Gain, Density, Door~~~A setting. Set[%Gain] in root:BL2:Set holds its value|"
            text+="[%poisson]~~~A column or a row of a matrix by its name, for example total_spec[%poisson]|NaN or an empty cell~~~There is no value, for example a fit that did not converge|"
            break
        case "symbols":
            text+="Symbols in the equations and plots|"
            text+="τ~~s~Neutron lifetime|L~~cm~Trap length, the grounded electrodes with the spacers behind them|P~~protons~Protons counted in a series, with the Poisson correction or from the energy peaks|N or α + t~~counts~Alphas and tritons of the four detectors after background subtraction|"
            text+="M~~openings~Number of trap openings. In the trapezoid filter M is the decay time|t~~ms~Trapping time of one opening. In α + t it stands for the triton|tp, tn~~s~Counting time of the protons and of the neutron monitor, for all openings together|"
            text+="c~~~Value of the fitted line at zero trap length. It comes from the two ends of the trap|εp~~~Proton detection efficiency, the part of the trapped protons that is counted|ε0~~~Efficiency of the neutron monitor for thermal neutrons, alphas and tritons for one neutron|v0~~m/s~Thermal neutron velocity, 2200 m/s|"
            text+="Ω/4π~~~Solid angle of the four detectors as a part of the full sphere|σ0~~barn~Cross section of Li-6 at the velocity v0|ρ~~µg/cm²~Areal density of the Li-6 in the deposit|NA~~1/mol~Avogadro's number|m~~g/mol~Atomic weight of Li-6. In the trapezoid filter m is the length of the flat top|"
            text+="S, B~~counts~Events in the signal window and in the background window|r~~~Length of the signal window divided by the length of the background window|X~~openings~Openings with protons after background subtraction, S − r B|D~~protons~Direct counting, the sum over the energy bands of n (Sn − r Bn)|"
            text+="h~~~Length of the region with the two peaks of the neutron monitor divided by the length of the region above them|c1, c2, c3, c4~~counts~Neutron monitor counts above the four thresholds. c1 and c2 are below the alphas, c3 is between alphas and tritons, c4 is above the tritons|"
            text+="A, x0, w, y0~~~Height, center, width and baseline of the fitted Gaussian y0 + A exp(−((x − x0)/w)²)|k, m, M~~samples~Rise time, flat top and decay time of the trapezoid filter|σ~~~Standard deviation. For a Gaussian peak σ = w/√2. In 3σ it counts how many uncertainties two numbers are apart|"
            text+="χ²~~~Chi squared, the sum of the squared distances from the fit, each divided by its uncertainty|dof~~~Degrees of freedom, the number of points minus the number of fitted values|P (next to χ²)~~~Probability of a χ² at least this large if the fit is right|"
            break
        case "equations":
            text+="The main equations|"
            text+="X = S − r B~~~Openings with protons, from the counts in the two time windows|P = −M ln(1 − X/M)~~~Poisson correction, because an opening with two protons counts once in the timing spectrum|D = Σ n (Sn − r Bn)~~~Direct counting from the energy spectrum, bands for n = 1, 2, 3 ... protons|"
            text+="N = (c2 − c4) − h c4~~~Alphas and tritons with their background subtracted|tp = M (t + 94 µs)~~~Counting time of the protons|tn = M (t + 200 µs)~~~Counting time of the neutron monitor|(P/tp)/(N/tn) = c + slope × L~~~Straight line through the rate ratio of the series|"
            text+="τ = εp / (slope × ε0 v0)~~~Neutron lifetime from the slope of this line|ε0 v0 = 2 (Ω/4π) σ0 ρ NA v0 / m~~~Efficiency of the neutron monitor from its parts|"
            break
        case "units":
            text+="Units and words|"
            text+="a.u.~~~One count of the digitizer. 65,536 counts cover the full range, 4 V at the start|sample~~~One reading of the digitizer, 0.1 µs. A waveform has 2,048 of them, counted from 0|bin~~~Time in samples that is counted from the trigger, so bin 330 is 33 µs|keV~~~Energy scale from the 59.54 keV line of Am-241|"
            text+="trigger~~~Sample 256. All times in µs start there|opening~~~One cycle of the trap: trap the protons, open the door, count them|event~~~One record of a proton file, the spec amp and the preamp waveform of one trap opening|run~~~One proton file and one neutron monitor file with the same run number|"
            text+="series~~~Many runs with the same trap length and the same settings|spec amp~~~Shaping amplifier. Its pulse height gives the proton energy|preamp~~~Charge preamplifier. Each proton makes a step in its signal|door, mirror~~~The electrodes that close the two ends of the trap|"
            text+="grounded or central electrodes~~~The electrodes between door and mirror. Their number sets the trap length|net~~~After background subtraction|rail~~~End of the digitizer range. A pulse that reaches it is cut off|"
            break
        case "page_top":
            text+="Panel: top row|"
            text+="series0~Series~~Series that the plots and the count show|method0~Energy and time from~~Method for energy and arrival time: spec amp maximum, Gaussian fit or trapezoid filter|count0~Protons counted by~~Poisson counting from the timing spectrum, or direct counting from the energy spectrum|"
            text+="energy0~Units, energy~~keV, a.u. (digitizer counts) or V|time0~Units, time~~µs after the trigger, bins (samples after the trigger), or samples from the start of the waveform|names0~Names...~~Opens this notebook at the page that is on the panel|size0~Size...~~Makes the panel larger or smaller|"
            text+="plot0~Menu above the plot~~Plots of this page|before0~<~~Plot before this one|after0~>~~Next plot|colors0~Map colors~~Goes through five color tables for the maps|graph0~Open as a graph~~Copy of the plot in a window of its own, which you can change and save|"
            text+="cardA~Protons, Poisson counting~~Events of the proton window minus the background, with the Poisson correction. Uses all energies|cardB~Protons, direct counting~~Net events of each energy band times 1, 2, 3 ... protons, added up|cardC~Neutrons, alphas + tritons~~Counts of the four detectors after background subtraction|"
            text+="cardD~Neutron lifetime~s~Lifetime from all series that are in use, with the systematic corrections that are switched on|"
            break
        case "page_0":
            text+="Panel: page 1, Files|"
            text+="DataPlace~Where the files are~~This computer, an external drive or Google Drive. The next file window opens there|folder~Choose a folder...~~Finds all .dat files in a folder and in the folders inside it|files~Choose files...~~Takes single files|"
            text+="ProtonType~Protons _~~Ending of the proton files. _1 has the openings with a pulse, _5 has every opening|NeutronType~Neutrons _~~Ending of the neutron monitor files|What~Both, Protons, Neutrons~~Reads both files of each run, or only one kind|seriesList~List of series~~Series in the folder. The check mark says what is read|"
            text+="runList~List of runs~~Runs of the chosen series. The last column says when a file is missing or damaged|RunText~Only runs~~Run numbers to read, for example 1-50, 60, 75-80. Empty means all|MaxRuns~At most~runs~Largest number of runs read from each series. 0 means no limit|"
            text+="DoSpec~Maximum~~Extract energy and time from the spec amp maximum|DoGauss~Gaussian fit~~Extract energy and time from a Gaussian fit to the spec amp pulse|DoTrap~Trapezoid filter~~Extract energy and time from the preamp signal with the trapezoid filter|"
            text+="KeepOld~Keep the series read before~~New series are added to the ones in this experiment|AutoSave~Save after reading~~Writes the folder BL2 analysis next to the data|SaveText~All events too~~Saves also a .csv table with one row for each event. These files are large|"
            text+="read~Read the files~~Reads the marked runs and extracts every event|addMethod~Add a method~~Extracts one more method for the events that are loaded|example~Example data~~Opens the synthetic data that belong to the program|make~Make data...~~Makes new synthetic data with your own lifetime|"
            text+="openAll~Open saved...~~Opens an analysis that was saved before|showTable~Tables~~Opens the table that is chosen on page 8|"
            break
        case "page_1":
            text+="Panel: page 2, Waveforms|"
            text+="EventKind~Menu of events~~Which events Previous and Next go through|Event~Event~~Row of the event in the series, from 0|previous~Previous~~Event of this kind before the one on the screen|next~Next~~Next event of this kind|SearchA~Search from~sample~First sample of the search for the maximum|"
            text+="SearchB~to~sample~End of the search. This sample is not included|Guard~Skip ±~samples~Samples on both sides of the maximum that the baseline leaves out|FitPart~Whole waveform, or peak only~~Samples used in the Gaussian fit|FitWhole~Whole waveform~~1 when the fit uses the whole waveform|"
            text+="HalfRange~Samples ±~samples~Half range of the fit around the peak|StartW~Width~samples~Width w at the start of the fit|MinW~from~samples~Smallest width that is accepted|MaxW~to~samples~Largest width that is accepted|MaxSteps~n~~Largest number of steps of one fit|BaseA~Baseline from~sample~First sample of the preamp baseline|"
            text+="BaseB~to~sample~End of the preamp baseline|ERise~Energy: rise~samples~Rise time of the energy filter|ETop~top~samples~Flat top of the energy filter|TRise~Time: rise~samples~Rise time of the time filter|TTop~top~samples~Flat top of the time filter|"
            text+="TimeRef~Step or Peak~~Arrival time from the start of the preamp step, or from the maximum of the time filter|Decay~Decay~samples~Decay time of the preamp step. 700 samples are 70 µs|Cross~Level %~%~Height of the two crossings as a part of the maximum. The energy is read halfway between them|"
            text+="SampleUS~Sample µs~µs~Time between two samples|Trigger~Trigger sample~sample~Sample of the trigger, the zero of the time in µs|RangeV~Range V~V~Full range of the digitizer|Openings~Openings~~Trap openings of one run, 10,000 at the start|again~Extract again~~Extracts all events again with the settings of this page|"
            text+="standard~Standard settings~~Brings the first settings of this page back|ScanRise~Rise~samples~Rise times that the scan tries|ScanTop~Top~samples~Flat tops that the scan tries|ScanEvents~Events~~Number of events in the scan|"
            text+="scan~Scan the energy filter~~Tries every pair of rise time and flat top and shows the width of the single-proton peak|PileEvents~Pile~~Number of waveforms in the plot of many pulses on top of each other|"
            break
        case "page_2":
            text+="Panel: page 3, Protons|"
            text+="Preset~Menu of time windows~~Windows of the standard analysis v0.4, my selection from 2023, or your own|SigA~Signal from~~Start of the signal window|SigB~to~~End of the signal window|BkgA~Background from~~Start of the background window|BkgB~to~~End of the background window|"
            text+="windowA~Proton window~~Events in the proton window, and those of them inside the energy cut|windowB~Background window~~Events in the background window, and those of them inside the energy cut|countPage~How it counts...~~Opens a notebook page that explains both ways of counting with synthetic data|"
            text+="IncludeStop~Count both end samples~~The last sample of a window counts as well, as in the standard analysis|Cut~Energy cut~~0 no energy cut, 2 a cut for direct counting, 1 a cut that Poisson counting uses too. It is the same for the proton window and the background window|"
            text+="CutPoisson~also Poisson counting~~Poisson counting uses the energy cut too. Off in the standard analysis, on for _5 files|CutLow~from~~Lowest energy that counts|CutHigh~to~~Highest energy that counts|Bands~Menu of energy bands~~Where the bands of one, two, three ... protons come from|"
            text+="BandLowest~Lowest edge / peak~~Lower edge of the first band as a part of the single-proton peak|BandNumber~Bands~~Number of bands, one for each number of protons|"
            text+="Edges~Bands~keV~Your own bands: edges such as 10,30,50, or a range for each band such as 10-28,32-48. A minus sign alone leaves a band out. The panel shows them in the unit at the top|bandTable~Band table...~~Opens a window where every band can be changed, with the protons in it|"
            text+="Gain~Gain keV/V~keV/V~Energy of a spec amp pulse with a height of 1 V|americium~Am-241...~~Fits the 59.54 keV line in a histogram and offers the new gain|Scale~Energy scale of this method~~Same as the spec amp, matched to the single-proton peak, or typed|Value~eV~eV~Energy of one digitizer count for this method|"
            text+="EnergyBin~Energy bin~keV~Bin width of the energy spectra|TimeBin~Time bin samples~samples~Bin width of the timing spectrum|EnergyNear~Counting axis to~keV~End of the energy axis in the plots of the count|EnergyWide~full to~keV~End of the energy axis in the plots with all energies|"
            text+="MapBin~Map bin samples~samples~Time bin of the energy and time map|LogCounts~Logarithmic counts~~Logarithmic axis for the counts|MapWide~Map with all energies~~The map goes up to the end of the full axis|Labels~Names on the peaks~~Writes the number of protons on the peaks|"
            break
        case "page_3":
            text+="Panel: page 4, Neutrons|"
            text+="PostScale~Length of the peaks / above~~h in the equations. It scales c4 to the background under the two peaks|switchList~List of runs~~Click the first column to leave a run out. The last column is the largest difference between alphas and tritons, in standard deviations|runsOn~Use all runs~~Switches all runs of the series on|"
            text+="runsFlagged~Leave out 3σ runs~~Switches off the runs where alphas and tritons differ by 3σ or more|HistoryRun~Row of the list~~Run in the plot of the rate inside one run|Detector~Detector~~Detector in the plots of one detector, 1 to 4|"
            break
        case "page_4":
            text+="Panel: page 5, Trap and series|"
            text+="Trap~Trap~~Mark II, Mark III or another trap|LengthFrom~Measured or nominal lengths~~Which lengths of the electrodes and spacers make the trap length|ElectrodeMM~Nominal electrode~mm~Design length of one electrode|SpacerMM~Nominal spacer~mm~Design length of one spacer|"
            text+="Door~Electrodes in the door~~The first grounded electrode is the one after them|MirrorEl~in the mirror~~Electrodes in the mirror, for the drawing and the summary table|lengthTable~Lengths of the trap...~~Window with the length of each electrode and spacer and the nonlinearity factors|"
            text+="Nonlinear~Correct the nonlinearity~~Multiplies the ratio of each series by the factor of its trap length. A row for the nonlinearity on page 6 is switched off then, so that it counts once|LengthSD~Error of each length~mm~Uncertainty of every electrode and spacer. It is in the window with the lengths|"
            text+="tableList~Table of the series~~Use = part of the fit, Central = grounded electrodes, ms = trapping time, Length = typed trap length in cm, Setting = value for the systematic test, First = first grounded electrode|askTrap~Enter for all series...~~Asks for trap, electrodes and trapping time of all series|"
            text+="copyTime~First time for all~~Copies the trapping time of the first series to the others|"
            break
        case "page_5":
            text+="Panel: page 6, Lifetime|"
            text+="ExtraP~Protons~µs~Time in each opening beyond the trapping time in which the trap collects protons|ExtraN~Neutron monitor~µs~Time in each opening beyond the trapping time for the neutron monitor, which counts all the time|ValueFrom~ε0 and v0 from~~Constants of the BL2 standard analysis v0.4, of Nico et al. 2005, or your own|"
            text+="Deposit~Deposit~~Li-6 deposit of the neutron monitor. It sets density and solid angle|values~Constants and efficiencies...~~Window with every constant and its uncertainty|Density~Density~µg/cm²~Areal density of Li-6 in the deposit, ρ|DensitySD~±~µg/cm²~Uncertainty of the density|"
            text+="Solid~Ω / 4π~10⁻³~Solid angle of the four detectors|SolidSD~±~10⁻³~Uncertainty of the solid angle|Sigma~σ0~barn~Li-6 cross section at v0, σ0|SigmaSD~±~barn~Uncertainty of the cross section|Mass~m~g/mol~Atomic weight of Li-6|MassSD~±~g/mol~Uncertainty of the atomic weight|Avogadro~NA~10²³/mol~Avogadro's number|"
            text+="V0~v0~m/s~Thermal neutron velocity v0|Eps0~ε0~10⁻⁵~Monitor efficiency ε0 from another measurement. 0 means that it is calculated from the values above|Eps0SD~±~10⁻⁵~Uncertainty of the monitor efficiency|EffP~εp~~Proton detection efficiency εp|EffPSD~±~~Uncertainty of the proton detection efficiency|"
            text+="corrList~Systematic corrections~s~Corrections and their uncertainties in seconds. A correction counts when its box is marked. Click a cell to change it, type a new one in the last line, and delete a name to take its line away. The same effect counts once|"
            text+="TestX~Systematic test, across~~Setting, trap length, series number or trapping time|TestY~Systematic test, up~~Rate ratio, protons or neutrons for one opening, or peak position|TestName~Name of the setting~~Text on the axis of this plot, for example Mirror voltage (V)|"
            break
        case "page_6":
            text+="Panel: page 7, Deep count|"
            text+="PreA~from~~Start of the window before the signal, where no trapped proton should arrive|PreB~to~~End of the window before the signal|deepList~List of the count~~Whole count of the series, from the trap openings to the neutrons in the trap|report~Full report~~Writes everything as text with the main plots into a notebook|"
            break
        case "page_7":
            text+="Panel: page 8, Tables and saving|"
            text+="tableChoice~Menu of tables~~Table to show or to save|saveTable~Save the table...~~Writes it as .csv or as an Igor text file|SaveIgor~Igor text waves (.itx)~~Writes the tables also as Igor text files|SaveFolder~Folder~~Folder of the saved analysis. Empty means that you are asked|"
            text+="saveAll~Save the whole analysis...~~Writes one folder with all tables, a report and an Igor file that opens the analysis again|PictureKind~PNG, PDF or SVG~~File type of the saved plots|PictureDPI~Dots per inch~~Resolution of the PNG files|PictureSize~Shape~~Shape of the saved plots|"
            text+="savePlot~Save this plot...~~Saves the plot on the panel|savePlots~Save all plots...~~Saves every plot of the analysis into one folder|custom~Plot any waves...~~New graph from any wave of the analysis|tools~Edit the front graph...~~Title, axes, colors, areas, lines and text of the graph in front|"
            text+="surface~Energy and time in 3-D~~The map as a surface. Turn it with the mouse|checks~Numerical checks~~Compares the procedures with known answers|"
            break
        case "hidden":
            text+="Other settings in root:BL2:Set|"
            text+="Series~~~Series at the top of the panel|Method~~~Method at the top: 0 maximum, 1 Gaussian fit, 2 trapezoid filter|CountBy~~~0 Poisson counting, 1 direct counting|EnergyUnit~~~0 keV, 1 a.u., 2 V|TimeUnit~~~0 µs, 1 bins, 2 samples|Page~~~Page on the panel, from 0|PanelScale~~~Size of the panel, 1 is the full size|"
            text+="Colors~~~Color table of the maps|SourceFolder~~~Folder of the data that were read last (a text in root:BL2:SetText)|CutRule~~~1 from version 9.3 on. An older experiment gets the full range for a cut that is switched off|WindowRule~~~Kept for experiments that were made with older versions|"
            text+="EndRule~~~Kept for experiments that were made with older versions|"
            break
        case "events":
            text+="Every event, in root:BL2:S9107 (one point for each event)|"
            text+="series~~~Series number|proton_file~~~Name of the proton file|proton_file_mb~~MB~Size of that file, 1 MB = 10⁶ bytes|events_in_file~~~Number of events in that file|event_run~~~Run number|event_index~~~Row of the run in the run waves, from 0|event_row~~~Position of the event in its file, from 0|"
            text+="event_stamp~~~Time stamp of the spec amp waveform, as written by the DAQ|event_prestamp~~~Time stamp of the preamp waveform|event_spec_rail~~~1 when the spec amp waveform reaches the end of the digitizer range|event_preamp_rail~~~1 when the preamp waveform reaches the end of the digitizer range|"
            break
        case "each":
            text+="Every event with each method (spec_, gauss_ or trap_ in front)|"
            text+="_energy_kev~~keV~Proton energy. Made when a table is shown or saved|_time_us~~µs~Arrival time after the trigger. Made when a table is shown or saved|_window~~~1 signal window, −1 background window, 3 the sample that both windows share, 2 before the signal, 0 elsewhere|"
            text+="_protons~~~Number of protons from the energy band, 0 outside of all bands|"
            text+="_class~~~Place of the record, 1 to 16. 1 to 8 are the protons in the signal window, 9 below and 10 above the bands, 11 taken out by the energy cut, 12 background window, 13 before the signal, 14 after the background, 15 between the windows, 16 no pulse found|"
            text+="_timing~~~What the event adds to the net number of openings with protons. The sum is net|_direct~~~What the event adds to direct counting. The sum is direct|"
            break
        case "spec":
            text+="Spec amp maximum|"
            text+="spec_energy~~a.u.~Maximum minus the average without the peak|spec_time~~sample~Sample of the maximum, from 0|spec_baseline~~a.u.~Average of the samples away from the peak|spec_peak~~a.u.~Largest sample before background subtraction|spec_noise~~a.u.~RMS of the samples away from the peak|spec_snr~~~Energy divided by the noise|"
            text+="spec_fwhm~~sample~Full width of the pulse at half height|spec_edge~~~1 when the maximum lies at the edge of the search range|"
            break
        case "gauss":
            text+="Gaussian fit|"
            text+="gauss_energy~~a.u.~Height A of the fitted Gaussian|gauss_time~~sample~Center x0 of the fitted Gaussian|gauss_width~~sample~Width w, equal to √2 times σ|gauss_baseline~~a.u.~Baseline y0 of the fit|gauss_energy_sd~~a.u.~Uncertainty of the height|gauss_time_sd~~sample~Uncertainty of the center|"
            text+="gauss_width_sd~~sample~Uncertainty of the width|gauss_baseline_sd~~a.u.~Uncertainty of the baseline|gauss_fwhm~~sample~Full width at half maximum|gauss_area~~a.u. sample~Area under the Gaussian|gauss_rmse~~a.u.~RMS distance between the samples and the fit|gauss_r2~~~Coefficient of determination of the fit, R²|"
            text+="gauss_chi2_dof~~~Chi squared per degree of freedom, with the spec amp noise|gauss_cov_y0_a~~a.u.²~Covariance of y0 and A|gauss_cov_y0_x0~~a.u. sample~Covariance of y0 and x0|gauss_cov_y0_w~~a.u. sample~Covariance of y0 and w|gauss_cov_a_x0~~a.u. sample~Covariance of A and x0|gauss_cov_a_w~~a.u. sample~Covariance of A and w|"
            text+="gauss_cov_x0_w~~sample²~Covariance of x0 and w|gauss_steps~~~Steps that the fit needed|gauss_ok~~~1 when the fit converged to a peak inside the waveform|"
            break
        case "trap":
            text+="Trapezoid filter|"
            text+="trap_energy~~a.u.~Energy filter halfway between its two crossings|trap_time~~sample~Start of the preamp step, or the filter maximum if chosen|trap_baseline~~a.u.~Average of the preamp waveform before the pulse|trap_maximum~~a.u.~Largest value of the energy filter|trap_maximum_sample~~sample~Where the energy filter is largest|"
            text+="trap_level~~a.u.~Crossing level, 70 % of the maximum in the standard settings|trap_first~~sample~Crossing before the maximum|trap_last~~sample~Crossing after the maximum|trap_first_exact~~sample~First crossing between two samples|trap_last_exact~~sample~Second crossing between two samples|"
            text+="trap_middle~~sample~Point where the energy is read|trap_time_maximum~~sample~Maximum of the time filter|trap_time_height~~a.u.~Height of the time filter|trap_noise~~a.u.~RMS of the preamp waveform in the baseline range|trap_filter_noise~~a.u.~RMS of the energy filter in the baseline range|"
            text+="trap_snr~~~Energy divided by the noise of the energy filter|trap_drift~~a.u./sample~Slope of the preamp baseline|trap_undershoot~~a.u.~Lowest value of the energy filter after the pulse|trap_pulses~~~Separate steps seen by the time filter|trap_gap~~sample~Time between the first two separate steps|"
            text+="trap_rising~~~Slope of the rising leg, 1 for a clean pulse|trap_falling~~~Slope of the falling leg, −1 for a clean pulse|trap_flat~~~Slope of the flat top, 0 for a clean pulse|trap_complete~~~1 when both crossings lie inside the waveform|"
            break
        case "runs":
            text+="Runs, in root:BL2:S9107 (one point for each run)|"
            text+="run_number~~~Run number|run_use~~~1 when the run is switched on|run_counted~~~1 when the run is part of the count. It is switched on and has both files|run_records~~~Events in the proton file|run_openings~~~Trap openings of the run|run_first~~~Row of the first event of the run in the event waves|"
            text+="run_proton~~~1 when the run has a proton file|run_neutron~~~1 when the run has a neutron monitor file|run_proton_file~~~Path of the proton file|run_neutron_file~~~Path of the neutron monitor file|run_neutron_openings~~~Records in the neutron monitor file, one for each opening|"
            text+="run_counters~~counts~Last value of the 22 neutron monitor channels, c1 to c4 of the four detectors first|"
            break
        case "matrices":
            text+="Counts of a series, in root:BL2:S9107 (a name for each method, here _spec)|"
            text+="count_spec~~~Proton count of each run. One row for each run|total_spec~~~Proton count of the whole series|bands_spec~~~One row for each energy band, for one, two, three ... protons|ranges_spec~~a.u.~Start and end of each energy band|"
            text+="edges_spec~~a.u.~Edges of the energy bands. Bands with a gap between them have their exact ends in ranges_spec|ratio_spec~~~Proton and neutron rates of each run and their ratio|monitor~~counts~Neutron monitor, one row for each run and detector|"
            text+="neutron_ways~~counts~Neutrons from the alphas, from the tritons and from both. The rows are the four detectors and their sum|ratio_trends~~~Straight line through the alpha to triton ratio of each detector against the run number|trends~~~Energy, time, baseline and noise of each run|"
            text+="methods~~~Which methods the series has: 1 maximum, 2 Gaussian fit, 4 trapezoid filter, added together|"
            break
        case "count":
            text+="Columns of count_spec and rows of total_spec|"
            text+="run~~~Run number. In total_spec it is the series number|openings~~~Trap openings|events~~~Events in the proton files|not_found~~~Events without a result, for example when the fit did not converge|signal~~counts~Events in the signal window, S|signal_cut~~counts~Events in the signal window that are inside the energy cut|"
            text+="background_cut~~counts~Events in the background window that are inside the energy cut|background~~counts~Events in the background window, B|net~~openings~Openings with protons after background subtraction, X|poisson~~protons~Protons with the Poisson correction|direct~~protons~Protons from the energy bands|"
            text+="early~~~Events in the window before the signal|later~~~Events after the background window|rails~~~Pulses that reach the end of the digitizer range|between~~~Events between the signal and the background window|below~~~Events in the signal window below the lowest band|"
            text+="above~~~Events in the signal window above the last band or in a gap between two bands|cut_out~~~Events in the signal window that the energy cut takes out|"
            break
        case "band":
            text+="Columns of bands_spec|"
            text+="protons~~~Number of protons of the band|low~~a.u.~Lower edge|high~~a.u.~Upper edge|signal~~counts~Events of the band in the signal window|background~~counts~Events of the band in the background window|net~~events~Signal minus scaled background|counted~~protons~Net events times the number of protons|"
            text+="expected~~events~What Poisson statistics expects for this number of protons|"
            break
        case "runrate":
            text+="Columns of ratio_spec|"
            text+="run~~~Run number|ratio_poisson~~~Proton rate divided by the alpha and triton rate, protons from Poisson counting|ratio_direct~~~Proton rate divided by the alpha and triton rate, protons from direct counting|proton_rate~~1/s~Protons for one second of counting time|"
            text+="neutron_rate~~1/s~Alphas and tritons for one second of counting time|neutrons~~counts~Alphas and tritons of the four detectors, background subtracted|"
            break
        case "monitor":
            text+="Columns of monitor, neutron_ways and ratio_trends|"
            text+="series~~~Series number|run~~~Run number|index~~~Row of the run in the run waves, from 0|detector~~~Detector 1 to 4. In neutron_ways 0 is the sum of the four|openings~~~Records in the neutron monitor file|c1~~counts~Counts above the first threshold|c2~~counts~Counts above the second threshold, below the alphas|"
            text+="c3~~counts~Counts above the third threshold, between alphas and tritons|c4~~counts~Counts above the fourth threshold, above the tritons|pre_alpha~~counts~c1 − c2, small pulses below the alphas|alpha~~counts~c2 − c3. In neutron_ways it is twice the alphas, background subtracted|"
            text+="triton~~counts~c3 − c4. In neutron_ways it is twice the tritons, background subtracted|post_triton~~counts~c4, pulses above the tritons|monitor~~counts~Alphas and tritons with the background subtracted|both~~counts~Alphas plus tritons, background subtracted|ratio~~~Alphas divided by tritons|"
            text+="difference~~counts~Neutrons from the alphas minus neutrons from the tritons|sigmas~~~Difference of alphas and tritons divided by its uncertainty|review~~~1 when this difference is 3σ or more, or when the counters do not fit together|average~~~Weighted average of the ratio|"
            text+="slope~~1/run~Change of the ratio from one run to the next|chi2~~~χ² of the average|dof~~~Degrees of freedom|probability~~~Probability of a χ² at least this large|neutron_file~~~Name of the neutron monitor file|neutron_file_mb~~MB~Size of that file, 1 MB = 10⁶ bytes|"
            break
        case "results":
            text+="Results, in root:BL2:Results|"
            text+="rates_spec~~~Everything that enters the lifetime fit, one row for each series. rates_gauss and rates_trap are the same for the other methods|remarks_spec~~~Reason why a series cannot be used, or what was left out|peak_spec~~a.u.~Single-proton peak of each series: center, its uncertainty, σ, and 1 when the fit is good|"
            text+="life~~~Lifetime with the choices on the panel|lifetimes~~~The six lifetimes, three methods and two ways to count|lifetime_names~~~Method and count of each row of lifetimes|leave_one~~~Lifetime with one series left out|peak_fits~~~Gaussian fits to the peaks of one, two, three ... protons|"
            text+="audit_name~~~Places where a record can end up|audit_records~~~Records in each place|audit_percent~~%~Part of all records in each place|audit_energy~~keV~Average energy of the records in each place|flag_name~~~Kinds of events that need a second look|flag_records~~~Number of events of each kind|"
            text+="variant_name~~~The one choice that was changed|variants~~~Count with this change, and the difference to the count on the panel|choice_name~~~The one choice that was changed for the lifetime|choices~~s~Lifetime with this change, and the difference to the lifetime on the panel|"
            text+="scan_rise, scan_top~~samples~Rise times and flat tops of the filter scan|scan_width~~%~Full width at half maximum of the single-proton peak, divided by its energy, for each filter|scan_doubles~~%~Events with the energy of two protons, divided by those with one, for each filter|"
            break
        case "trend":
            text+="Columns of trends|"
            text+="run~~~Run number|energy~~a.u.~Median energy of the single protons|time~~sample~Median arrival time of the single protons|baseline~~a.u.~Average baseline|noise~~a.u.~Average noise|"
            break
        case "rates":
            text+="Columns of rates_spec and of the table of all series|"
            text+="series~~~Series number|use~~~1 when the series is part of the lifetime fit|runs~~~Runs that are switched on|pairs~~~Runs with both files. Only these are counted|openings~~~Trap openings in these runs|electrodes~~~Grounded electrodes|length_cm~~cm~Trap length|trap_ms~~ms~Trapping time of one opening|"
            text+="setting~~~Your own value for the systematic test|protons_poisson~~protons~Protons from Poisson counting|protons_direct~~protons~Protons counted in the energy bands|neutrons~~counts~Alphas and tritons of the four detectors, background subtracted|proton_s~~s~Counting time of the protons, tp|"
            text+="monitor_s~~s~Counting time of the neutron monitor, tn|ratio_poisson~~~Proton rate divided by the alpha and triton rate, times the nonlinearity factor. Protons from Poisson counting|ratio_direct~~~Proton rate divided by the alpha and triton rate, times the nonlinearity factor. Protons from direct counting|"
            text+="factor~~~Nonlinearity factor, 1 when the correction is off|peak~~a.u.~Center of the single-proton peak|peak_sigma~~a.u.~σ of the single-proton peak|events_in_files~~~Events in all proton files|"
            break
        case "life":
            text+="Rows of life, columns of lifetimes and leave_one|"
            text+="count_from~~~Method and count of this row|method~~~Method, 0 maximum, 1 Gaussian fit, 2 trapezoid filter|direct~~~0 Poisson counting, 1 direct counting|intercept~~~Value of the line at zero length, c|slope~~1/cm~Slope of the line|covariance~~1/cm~Covariance of intercept and slope|chi2~~~χ² of the line|dof~~~Degrees of freedom|"
            text+="lifetime~~s~Neutron lifetime before the systematic corrections|counting_sd~~s~Part of the uncertainty from the counting statistics|monitor_sd~~s~Part of the uncertainty from the neutron monitor: Ω, ρ, σ0 and m, or ε0|proton_eff_sd~~s~Part of the uncertainty from the proton detection efficiency|"
            text+="length_sd~~s~Part of the uncertainty from the lengths of electrodes and spacers|lifetime_sd~~s~Uncertainty of the lifetime. Counting, monitor, proton efficiency and lengths are added in quadrature|corrected~~s~Lifetime with the systematic corrections that are switched on|"
            text+="systematic_sd~~s~Uncertainty of the corrections, the monitor, the proton efficiency and the lengths together|corrected_sd~~s~Total uncertainty of the corrected lifetime|series~~~Number of series in the fit. In leave_one it is the series that was left out|probability~~~Probability of a χ² at least this large|"
            break
        case "summary":
            text+="Summary table, one row for each series|"
            text+="series~~~Series number|proton_files~~~Number of proton files|neutron_files~~~Number of neutron monitor files|proton_files_mb~~MB~Size of the proton files together, 1 MB = 10⁶ bytes|neutron_files_mb~~MB~Size of the neutron monitor files together|events~~~Events in all proton files|"
            text+="use~~~1 when the series is part of the lifetime fit|runs_counted~~~Runs in the count|openings~~~Trap openings in these runs|grounded_electrodes~~~Central electrodes of the trap, which are at ground|door_electrodes~~~Electrodes in the door|mirror_electrodes~~~Electrodes in the mirror|"
            text+="trap_length_cm~~cm~Length of the central part with its spacers|trap_time_ms~~ms~Trapping time of one opening|total_trap_time_s~~s~Trapping time of all openings, with the extra time of the Lifetime page|neutron_time_s~~s~Counting time of the neutron monitor for all openings|method~~~Where energy and time come from|"
            text+="signal_from_us~~µs~Start of the signal window|signal_to_us~~µs~End of the signal window|background_from_us~~µs~Start of the background window|background_to_us~~µs~End of the background window|both_ends_count~~~1 when the last sample of a window counts as well|"
            text+="energy_cut_low_kev~~keV~Lower end of the energy cut, empty without one|energy_cut_high_kev~~keV~Upper end of the energy cut|signal_counts~~counts~Events in the signal window|background_counts~~counts~Events in the background window|signal_counts_in_cut~~counts~Events in the signal window that are inside the energy cut|"
            text+="background_counts_in_cut~~counts~Events in the background window that are inside the energy cut|protons_net~~openings~Openings with protons after background subtraction|protons_poisson~~protons~Protons from Poisson counting|protons_direct~~protons~Protons counted in the energy peaks|"
            text+="protons_per_opening~~~Average number of protons in one opening|alphas_tritons~~counts~Alphas and tritons of the four detectors, background subtracted|ratio_net~~~Proton rate divided by the alpha and triton rate, without the Poisson correction|"
            text+="ratio_poisson~~~Proton rate divided by the alpha and triton rate, with the Poisson correction|ratio_direct~~~Proton rate divided by the alpha and triton rate, protons from direct counting|peak_kev~~keV~Position of the single-proton peak|peak_sigma_kev~~keV~σ of the single-proton peak|remark~~~Reason why a series cannot be used|"
            break
        case "runtable":
            text+="Table of the runs|"
            text+="series~~~Series number|proton_file~~~Name of the proton file|proton_file_mb~~MB~Size of that file, 1 MB = 10⁶ bytes|events~~~Events in the proton file|run~~~Run number|used~~~1 when the run is switched on|openings~~~Trap openings of the run|neutron_file~~~Name of the neutron monitor file|neutron_file_mb~~MB~Size of that file|"
            text+="neutron_openings~~~Records in the neutron monitor file|neutrons~~counts~Alphas and tritons of the four detectors, background subtracted|spec_signal and the others~~~The columns of count_spec and ratio_spec with the method in front, for example spec_poisson or trap_ratio_direct|"
            break
        case "deep":
            text+="Tables of the deep count and of the settings|"
            text+="series~~~Series number|place~~~Where the record ends up|records~~~Number of records|percent~~%~Part of all records|average_kev~~keV~Average energy|choice~~~The one choice that was changed|lifetime~~s~Lifetime with this change, with the corrections that are switched on|change~~s~Difference to the lifetime on the panel|"
            text+="poisson~~protons~Protons from Poisson counting|direct~~protons~Protons from direct counting|poisson_change~~protons~Difference to the count on the panel|direct_change~~protons~Difference to the count on the panel|events~~~Kind of event that needs a second look|protons~~~Number of protons of the peak|"
            text+="center~~a.u.~Center of the peak|sigma~~a.u.~σ of the peak|counts~~counts~Events under the fitted peak|height~~counts~Height of the fitted peak|low~~a.u.~Start of the fitted range|high~~a.u.~End of the fitted range|chi2~~~χ² of the fit|dof~~~Degrees of freedom|bin~~a.u.~Bin width of the fitted spectrum|"
            text+="setting~~~Name of the setting, as in root:BL2:Set|value~~~Value of the setting|"
            break
        case "base":
            text+="Settings and lists, in root:BL2|"
            text+="Set~~~All settings as numbers. Set[%Gain] is the gain. The names are in the panel parts of this notebook|SetText~~~Settings that are texts|SetRead~~~Settings with which the loaded events were extracted|SerNo~~~Series numbers|SerUse~~~1 when the series is part of the lifetime fit|SerElec~~~Grounded electrodes of each series|"
            text+="SerMS~~ms~Trapping time of each series|SerLen~~cm~Typed trap length, empty when it comes from the electrodes|SerFirst~~~First grounded electrode, empty when it is the one after the door|SerFac~~~Typed nonlinearity factor, empty when it comes from the trap. It needs the switch on page 5|SerSet~~~Value for the systematic test|"
            text+="SerNote~~~Remark from series.csv|Electrode_mm~~mm~Length of each electrode of the trap in use|Spacer_mm~~mm~Length of the spacer behind each electrode|Nonlinearity~~~Factor for each number of grounded electrodes|NonlinearitySD~~~Uncertainty of these factors|CorrName~~~Names of the systematic corrections|"
            text+="CorrSeconds~~s~Systematic corrections|CorrSD~~s~Uncertainties of the corrections|CorrUse~~~1 when a correction is switched on|applied~~~What the program does with the correction: it counts, it is off, or the same effect is corrected in another place|"
            text+="PeakState, CountState, RateState, NeutronState~~~Tell the program what it has to calculate again|"
            break
        case "folders":
            text+="Data folders inside root:BL2|"
            text+="S9107~~~All waves of series 9107|Results~~~Rates, lifetimes and the tables of the deep count|Tables~~~Waves of the tables, one folder for each table and series|Traps~~~Lengths and factors of Mark II (T0), Mark III (T1) and another trap (T2)|Figures~~~Waves of the graphs that are open|"
            text+="Files, Lists, View~~~What the panel shows. The program makes them again when it needs them|"
            break
        case "saved":
            text+="Files|"
            text+="_1.dat~~~Proton file with the openings that had a pulse|_5.dat~~~Proton file with every opening|_6.dat~~~Neutron monitor file|BL2 analysis.pxp~~~Saved analysis. Open saved... brings it back|.csv~~~Table for any program, with commas between the columns|.itx~~~Table as Igor text|.ibw~~~One Igor wave|"
            text+="series.csv~~~Electrodes, trapping time and other values of each series. You can put it next to the data yourself|"
            break
    endswitch
    return text
End

StrConstant BL2NamesVersion="9.8"

// All rows as waves in root:BL2:Names. They are made once for each version of the program.
Function/DF BL2NameFolder()
    NewDataFolder/O root:BL2:Names
    DFREF d=root:BL2:Names
    SVAR/Z made=d:listVersion
    if(SVAR_Exists(made))
        if(cmpstr(made,BL2NamesVersion)==0)
            return d
        endif
    endif
    String part,rows,row
    Variable i,j,n=0,parts=ItemsInList(BL2NameParts)
    Make/O/T/N=1000 d:nameKey/WAVE=key="",d:nameShown/WAVE=shown="",d:nameUnit/WAVE=unit="",d:nameMeaning/WAVE=meaning=""
    Make/O/D/N=(parts,2) d:namePlace/WAVE=place=0
    for(i=0;i<parts;i+=1)
        rows=BL2NameRows(StringFromList(i,BL2NameParts))
        place[i][0]=n
        for(j=1;j<ItemsInList(rows,"|");j+=1)
            row=StringFromList(j,rows,"|")
            key[n]=StringFromList(0,row,"~")
            shown[n]=StringFromList(1,row,"~")
            unit[n]=StringFromList(2,row,"~")
            meaning[n]=StringFromList(3,row,"~")
            n+=1
        endfor
        place[i][1]=n
    endfor
    Redimension/N=(n) key,shown,unit,meaning
    // Notes that were already put together
    Make/O/T/N=0 d:noteKey,d:noteText
    String/G d:listVersion=BL2NamesVersion
    return d
End

// The row of a name in one of the parts, or -1.
Function BL2NameRow(String name,String parts)
    DFREF d=BL2NameFolder()
    Wave/T key=d:nameKey
    Wave place=d:namePlace
    Variable i,k
    for(i=0;i<ItemsInList(parts);i+=1)
        k=WhichListItem(StringFromList(i,parts),BL2NameParts)
        if(k<0)
            continue
        endif
        FindValue/S=(place[k][0])/TEXT=(name)/TXOP=4/Z key
        if(V_value>=0 && V_value<place[k][1])
            return V_value
        endif
    endfor
    return -1
End

Function/S BL2WithUnit(String text,String unit)
    if(strlen(unit))
        return text+"  ["+unit+"]"
    endif
    return text
End

// Meaning and unit of a wave or a column. A name with _sd is the uncertainty of the name in
// front of it, and spec_, gauss_ and trap_ say which method made it.
Function/S BL2Meaning(String name,String parts)
    DFREF d=BL2NameFolder()
    Wave/T unit=d:nameUnit,meaning=d:nameMeaning
    Variable k=BL2NameRow(name,parts),m
    String tag,text
    if(k>=0)
        return BL2WithUnit(meaning[k],unit[k])
    endif
    for(m=0;m<3;m+=1)
        tag=BL2Tag(m)+"_"
        if(strsearch(name,tag,0)!=0)
            continue
        endif
        text=BL2Meaning(name[strlen(tag)-1,Inf],"each;")
        if(strlen(text)==0)
            text=BL2Meaning(name[strlen(tag),Inf],"count;runrate;")
        endif
        if(strlen(text))
            return BL2MethodName(m)+":  "+text
        endif
    endfor
    // count_gauss is like count_spec.
    m=WhichListItem(StringFromList(ItemsInList(name,"_")-1,name,"_"),"gauss;trap;")
    if(m>=0)
        text=BL2Meaning(RemoveEnding(name,StringFromList(m,"gauss;trap;"))+"spec",parts)
        if(strlen(text))
            return BL2MethodName(m+1)+":  "+text
        endif
    endif
    if(StringMatch(name,"*_sd"))
        text=BL2Meaning(name[0,strlen(name)-4],parts)
        if(strlen(text))
            return "Uncertainty of:  "+text
        endif
    endif
    return ""
End

// Parts of the list for the columns of a matrix
Function/S BL2ColumnParts(String name)
    if(StringMatch(name,"count_*") || StringMatch(name,"total_*"))
        return "count;"
    elseif(StringMatch(name,"bands_*"))
        return "band;"
    elseif(StringMatch(name,"rates_*"))
        return "rates;"
    elseif(WhichListItem(name,"ratio_spec;ratio_gauss;ratio_trap;")>=0)
        return "runrate;"
    elseif(WhichListItem(name,"monitor;neutron_ways;ratio_trends;")>=0)
        return "monitor;"
    elseif(WhichListItem(name,"life;lifetimes;leave_one;")>=0)
        return "life;"
    elseif(WhichListItem(name,"peak_fits;variants;choices;")>=0)
        return "deep;"
    elseif(cmpstr(name,"trends")==0)
        return "trend;"
    endif
    return ""
End

// The note of a wave: its meaning, and the meaning of each column when they have names.
Function/S BL2NoteText(String name,Wave w,String parts)
    String text=BL2Meaning(name,parts),columns=BL2ColumnParts(name),label0
    if(strlen(text)==0 || strlen(columns)==0)
        return text
    endif
    Variable side=DimSize(w,1)>0,i
    text+=SelectString(side,"\r\rRows","\r\rColumns")
    for(i=0;i<DimSize(w,side);i+=1)
        label0=GetDimLabel(w,side,i)
        if(strlen(label0))
            text+="\r"+label0+":  "+BL2Meaning(label0,columns)
        endif
    endfor
    return text
End

// Give every wave of a folder a note. A note that is already there stays, also your own.
Function BL2NoteFolder(DFREF where,String parts)
    DFREF d=BL2NameFolder()
    Wave/T noteKey=d:noteKey,noteText=d:noteText
    Variable i,k,n=CountObjectsDFR(where,1),made=0
    String name,text,full
    for(i=0;i<n;i+=1)
        name=GetIndexedObjNameDFR(where,1,i)
        full=GetDataFolder(1,where)+PossiblyQuoteName(name)
        Variable words=WaveType($full,1)==2
        if(words)
            Wave/T wt=where:$name
            text=note(wt)
        else
            Wave wn=where:$name
            text=note(wn)
        endif
        if(strlen(text))
            continue
        endif
        k=-1
        if(numpnts(noteKey)>0)
            FindValue/TEXT=(name+"~"+parts)/TXOP=4/Z noteKey
            k=V_value
        endif
        if(k<0)
            if(words)
                text=BL2Meaning(name,parts)
            else
                text=BL2NoteText(name,wn,parts)
            endif
            k=numpnts(noteKey)
            Redimension/N=(k+1) noteKey,noteText
            noteKey[k]=name+"~"+parts
            noteText[k]=text
        endif
        if(strlen(noteText[k])==0)
            continue
        endif
        if(words)
            Note/K wt,noteText[k]
        else
            Note/K wn,noteText[k]
        endif
        made+=1
    endfor
    return made
End

Function BL2NoteAll()
    DFREF base=root:BL2
    DFREF res=BL2Results()
    Wave no=base:SerNo
    Variable i
    for(i=0;i<numpnts(no);i+=1)
        DFREF sd=BL2Folder(no[i])
        BL2NoteFolder(sd,"events;spec;gauss;trap;runs;matrices;")
    endfor
    BL2NoteFolder(res,"results;")
    BL2NoteFolder(base,"base;")
    return 0
End

// The waves of a table. kind is the number of the table on page 8.
Function BL2NoteTable(Variable kind,DFREF tf)
    return BL2NoteFolder(tf,StringFromList(kind,"events;~runtable;~monitor;~summary;~life;~deep;~deep;~deep;~deep;~base;~deep;~rates;summary;~deep;~","~"))
End

// Tips. Igor shows one when the mouse rests on a control.
Function/S BL2Tip(String name)
    DFREF d=BL2NameFolder()
    Wave/T key=d:nameKey,unit=d:nameUnit,meaning=d:nameMeaning
    Wave Set=root:BL2:Set
    String text
    Variable k
    // The three rows of a result card, and the band edges of the three methods
    if(GrepString(name,"^card[A-D][23]$"))
        name=name[0,4]
    elseif(StringMatch(name,"Edges_*"))
        name="Edges"
    endif
    k=BL2NameRow(name,ReplaceString("how;symbols;equations;units;",BL2NameParts,""))
    if(k<0)
        return ""
    endif
    text=BL2WithUnit(meaning[k],unit[k])
    if(FindDimLabel(Set,0,key[k])>=0)
        text+="\rroot:BL2:Set[%"+key[k]+"]"
    elseif(FindDimLabel(Set,0,key[k]+"_spec")>=0)
        text+="\rroot:BL2:Set[%"+key[k]+"_spec], _gauss or _trap"
    endif
    return text
End

Function BL2Tips()
    String list=ControlNameList("BL2Panel",";"),name,text
    Variable i
    for(i=0;i<ItemsInList(list);i+=1)
        name=StringFromList(i,list)
        text=BL2Tip(name)
        if(strlen(text))
            ModifyControl $name,win=BL2Panel,help={text}
        endif
    endfor
    return 0
End

// The notebook. from is the name of a part, or empty for the start.
Function BL2NamesOpen(String from)
    String part,rows,row,name,shown,unit,meaning,title
    Variable i,j,panel
    if(WinType("BL2Names0")!=5)
        NewNotebook/F=1/K=1/N=BL2Names0/W=(90,60,870,780) as "BL2   |   Names and symbols"
        Notebook BL2Names0 showRuler=0,pageMargins={36,36,36,36}
        Notebook BL2Names0 newRuler=Title0,margins={0,0,700},spacing={0,8,0},rulerDefaults={"Arial",20,1,(3000,26000,27000)}
        Notebook BL2Names0 newRuler=Text0,margins={0,0,700},spacing={0,4,0},rulerDefaults={"Arial",11,0,(9000,12000,17000)}
        Notebook BL2Names0 newRuler=Head0,margins={0,0,700},spacing={18,6,0},rulerDefaults={"Arial",14,1,(3000,26000,27000)}
        Notebook BL2Names0 newRuler=Row0,margins={0,260,700},tabs={180,260},spacing={0,3,0},rulerDefaults={"Arial",11,0,(9000,12000,17000)}
        Notebook BL2Names0 newRuler=Row1,margins={0,240,700},tabs={240},spacing={0,3,0},rulerDefaults={"Arial",11,0,(9000,12000,17000)}
        Notebook BL2Names0 ruler=Title0,font="Arial",fSize=20,fStyle=1,textRGB=(3000,26000,27000),text="Names and symbols\r"
        Notebook BL2Names0 ruler=Text0,fSize=11,fStyle=0,textRGB=(9000,12000,17000),text="Every symbol, control, wave and column of the BL2 analysis. Edit > Find looks for a name.\r"
        Notebook BL2Names0 text="Two shorter ways: rest the mouse on a control of the panel, or click a wave in the Data Browser and read its note.\r"
        Notebook BL2Names0 text="In the parts about the panel, the second column has the name of the setting or the control.\r"
        for(i=0;i<ItemsInList(BL2NameParts);i+=1)
            part=StringFromList(i,BL2NameParts)
            rows=BL2NameRows(part)
            panel=StringMatch(part,"page_*")
            Notebook BL2Names0 ruler=Head0,fSize=14,fStyle=1,textRGB=(3000,26000,27000),text=StringFromList(0,rows,"|")+"\r"
            for(j=1;j<ItemsInList(rows,"|");j+=1)
                row=StringFromList(j,rows,"|")
                name=StringFromList(0,row,"~")
                shown=StringFromList(1,row,"~")
                unit=StringFromList(2,row,"~")
                meaning=StringFromList(3,row,"~")
                if(panel)
                    // The text on the panel, the name of the setting or control, the meaning
                    Notebook BL2Names0 ruler=Row0,fSize=11,fStyle=1,textRGB=(9000,12000,17000),text=shown,fStyle=0,text="\t"+name+"\t"+BL2WithUnit(meaning,unit)+"\r"
                elseif(cmpstr(part,"equations")==0)
                    Notebook BL2Names0 ruler=Row1,fSize=11,fStyle=1,textRGB=(9000,12000,17000),text=name,fStyle=0,text="\t"+meaning+"\r"
                else
                    Notebook BL2Names0 ruler=Row0,fSize=11,fStyle=1,textRGB=(9000,12000,17000),text=name,fStyle=0,text="\t"+unit+"\t"+meaning+"\r"
                endif
            endfor
        endfor
        // The text can be copied and searched, but not changed by accident.
        Notebook BL2Names0 changeableByCommandOnly=1
    endif
    DoWindow/F BL2Names0
    Notebook BL2Names0 selection={startOfFile,startOfFile}
    title=SelectString(strlen(from)>0,"Names and symbols",StringFromList(0,BL2NameRows(from),"|"))
    Notebook BL2Names0 findText={title,1}
    return 0
End
// A short tour for the first time: five pages with a few words about each of them

StrConstant BL2TourPages="1:wave_spec;2:map_side;2:net;3:alpha_triton;5:life;"

Function/S BL2TourText(Variable step)
    switch(step)
        case 0:
            return "One pulse of the detector~A proton makes a peak in the signal of\rthe spec amp. The height gives its\renergy and the position its arrival time.\r\rPrevious and Next at the top of this\rpage go through the events."
        case 1:
            return "All pulses of one series~The dark spot is the single protons. Two\rand three protons in one trap opening\rare the spots to the right.\r\rThe dashed lines are the time windows.\rThe signal window has the protons, the\rother one measures the background."
        case 2:
            return "Counting the protons~The colored bands belong to one, two,\rthree and four protons. The two cards at\rthe bottom left show the two counts, from\rthe arrival times and from these bands.\r\rType another energy or time on this page\rand all numbers change."
        case 3:
            return "Counting the neutrons~Each neutron that is captured in the Li-6\rgives one alpha and one triton. So the\rratio of the two should be close to one\rfor each detector and each run."
        case 4:
            return "The neutron lifetime~Each point is one trap length. A longer\rtrap has more neutron decays, so the\rratio of protons to neutrons rises. The\rslope of the line gives the lifetime.\r\rYour own files:  page 1.\rEvery name and symbol:  Names..."
    endswitch
    return "~"
End

Function BL2TourOpen()
    Wave no=root:BL2:SerNo
    if(numpnts(no)==0)
        // The tour needs data. The example is the easiest way to get them.
        if(BL2OpenExample()!=0 || numpnts(no)==0)
            return -1
        endif
    endif
    if(!WinType("BL2Panel"))
        BL2PanelOpen()
    endif
    Variable/G root:BL2:tourStep=0
    KillWindow/Z BL2Tour
    // It stays in front of the panel and lies on the lower part of the choices.
    GetWindow BL2Panel wsize
    Variable x0=V_left+12*BL2PanelWide(),y0=V_top+390*BL2PanelWide()
    NewPanel/FLT=1/K=1/N=BL2Tour/W=(x0,y0,x0+320,y0+236) as "BL2   |   First tour"
    DefaultGUIFont/W=BL2Tour all={"Arial",12,0},panel={"Arial",12,0}
    ModifyPanel/W=BL2Tour fixedSize=1,cbRGB=(65535,65535,65535)
    TitleBox head,win=BL2Tour,pos={16,12},frame=0,fSize=15,fStyle=1,fColor=(2200,24000,25000),title=" "
    TitleBox words,win=BL2Tour,pos={16,42},frame=0,fSize=13,fColor=(3600,13000,18000),title=" "
    TitleBox count,win=BL2Tour,pos={16,206},frame=0,fSize=12,fColor=(26000,30000,34000),title=" "
    Button tourBack,win=BL2Tour,pos={76,200},size={70,26},title="Back",fSize=12,proc=BL2ButtonProc
    Button tourNext,win=BL2Tour,pos={152,200},size={76,26},title="Next",fSize=12,fStyle=1,fColor=(5300,28600,29600),valueColor=(2200,12000,17000),proc=BL2ButtonProc
    Button tourClose,win=BL2Tour,pos={234,200},size={70,26},title="Close",fSize=12,proc=BL2ButtonProc
    SetActiveSubwindow _endfloat_
    return BL2TourShow()
End

// Points for one unit of the panel
Function BL2PanelWide()
    GetWindow BL2Panel wsize
    return (V_right-V_left)/1180
End

Function BL2TourShow()
    NVAR step=root:BL2:tourStep
    Wave Set=root:BL2:Set
    SVAR key=root:BL2:plotKey
    String place=StringFromList(step,BL2TourPages),text=BL2TourText(step)
    Variable n=ItemsInList(BL2TourPages)
    Set[%Page]=str2num(StringFromList(0,place,":"))
    key=StringFromList(1,place,":")
    if(step==0)
        // The first event with a proton in the signal window
        Set[%EventKind]=2
        BL2FirstEvent()
    endif
    BL2ShowPage(0)
    TitleBox head,win=BL2Tour,title=StringFromList(0,text,"~")
    TitleBox words,win=BL2Tour,title=StringFromList(1,text,"~")
    TitleBox count,win=BL2Tour,title=num2istr(step+1)+" of "+num2istr(n)
    Button tourBack,win=BL2Tour,disable=(step==0 ? 2 : 0)
    Button tourNext,win=BL2Tour,title=SelectString(step==n-1,"Next","Finish")
    return 0
End

Function BL2TourCommand(String what)
    NVAR/Z step=root:BL2:tourStep
    if(cmpstr(what,"tour")==0)
        return BL2TourOpen()
    endif
    Variable last=ItemsInList(BL2TourPages)-1
    if(!NVAR_Exists(step) || !WinType("BL2Tour") || !WinType("BL2Panel"))
        Execute/P/Q/Z "KillWindow/Z BL2Tour"
        return 0
    endif
    if(cmpstr(what,"tourClose")==0 || (cmpstr(what,"tourNext")==0 && step==last))
        // Igor must be done with the button before its window goes away.
        Execute/P/Q/Z "KillWindow/Z BL2Tour"
        BL2Status("BL2 > First tour shows these steps again. Page 1 reads your own files.")
        return 0
    endif
    step=limit(step+(cmpstr(what,"tourNext")==0 ? 1 : -1),0,last)
    return BL2TourShow()
End
// Energy bands for one, two, three ... protons that you choose yourself
//
// The text of your own bands has either edges, 10,30,50,70, for bands that touch, or a range
// for each band, 10-28,32-48,52-70. A minus sign alone, 10-28,-,52-70, leaves a band out.
// The settings keep the bands in keV. The panel and the window show them in the unit that is
// chosen at the top, and take them in that unit.

// The ranges in keV, one row for each band. A band that is left out has NaN.
Function/WAVE BL2ReadBands(String text)
    Variable i,n,cut
    String item
    text=ReplaceString("–",ReplaceString(" ",text,""),"-")
    n=ItemsInList(text,",")
    if(strsearch(text,"-",0)<0)
        n=max(n-1,0)
        Make/FREE/D/N=(n,2) touch=str2num(StringFromList(p+q,text,","))
        return touch
    endif
    Make/FREE/D/N=(n,2) ranges=NaN
    for(i=0;i<n;i+=1)
        item=StringFromList(i,text,",")
        cut=strsearch(item,"-",0)
        if(cut>0)
            ranges[i][0]=str2num(item[0,cut-1])
            ranges[i][1]=str2num(item[cut+1,Inf])
        endif
    endfor
    return ranges
End

Function/S BL2EdgeProblem(String text)
    Variable i,n,last=-Inf,used=0,edges
    text=ReplaceString("–",ReplaceString(" ",text,""),"-")
    edges=strsearch(text,"-",0)<0
    n=ItemsInList(text,",")-edges
    if(n<1 || n>BL2MaxBands)
        return "Write 1 to 8 bands ("+BL2EnergyShort()+"): the edges when they touch, for example "+BL2BandsExample("10,30,50,70")+", or a range for each band, for example "+BL2BandsExample("10-28,32-48,52-70")+"."
    endif
    for(i=0;i<n+edges;i+=1)
        if(!GrepString(StringFromList(i,text,","),SelectString(edges,"^([0-9]*[.]?[0-9]+[.]?-[0-9]*[.]?[0-9]+[.]?|-)$","^[0-9]*[.]?[0-9]+[.]?$")))
            return "\""+StringFromList(i,text,",")+"\" is not an energy or a range ("+BL2EnergyShort()+"), for example "+BL2BandsExample("10-28")+"."
        endif
    endfor
    Wave ranges=BL2ReadBands(text)
    for(i=0;i<n;i+=1)
        if(numtype(ranges[i][0]+ranges[i][1])!=0)
            continue
        endif
        used+=1
        if(ranges[i][0]>=ranges[i][1])
            return "The band of "+BL2Protons(i+1)+" must end above its start."
        elseif(ranges[i][0]<last-1e-9)
            return "The band of "+BL2Protons(i+1)+" must start where the band before it ends, or higher."
        endif
        last=ranges[i][1]
    endfor
    if(used==0)
        return "At least one band needs a range."
    endif
    return ""
End

Function/S BL2Protons(Variable k)
    return num2istr(k)+SelectString(k>1," proton"," protons")
End

// The text for ranges in keV, with edges when all bands touch.
Function/S BL2BandsText(Wave ranges)
    Variable i,n=DimSize(ranges,0),touch=1
    String text=""
    for(i=0;i<n;i+=1)
        if(numtype(ranges[i][0]+ranges[i][1])!=0)
            touch=0
        elseif(i>0)
            touch=touch && abs(ranges[i][0]-ranges[i-1][1])<1e-9
        endif
    endfor
    for(i=0;i<n;i+=1)
        if(touch)
            text+=BL2Cell(ranges[i][0],"%.10g")+","
        elseif(numtype(ranges[i][0]+ranges[i][1])!=0)
            text+="-,"
        else
            text+=BL2Cell(ranges[i][0],"%.10g")+"-"+BL2Cell(ranges[i][1],"%.10g")+","
        endif
    endfor
    if(touch)
        return text+BL2Cell(ranges[n-1][1],"%.10g")
    endif
    return RemoveEnding(text,",")
End

// Text of bands in another unit. Every number is multiplied, and the form stays the same.
Function/S BL2BandsTimes(String text,Variable by,String format)
    Variable i,k,n=ItemsInList(text,",")
    String item,part,out=""
    for(i=0;i<n;i+=1)
        item=StringFromList(i,text,",")
        for(k=0;k<ItemsInList(item,"-");k+=1)
            part=StringFromList(k,item,"-")
            out+=SelectString(k>0,"","-")+BL2Cell(str2num(part)*by,format)
        endfor
        if(cmpstr(item,"-")==0)
            out+="-"
        endif
        out+=","
    endfor
    return RemoveEnding(out,",")
End

// An example in keV, written in the unit on the screen
Function/S BL2BandsExample(String text)
    Wave Set=root:BL2:Set
    return BL2BandsTimes(text,BL2FromKeV(1,Set[%Method]),StringFromList(Set[%EnergyUnit],"%.5g;%.0f;%.3f;"))
End

// Your own bands of a method as the panel shows them
Function/S BL2BandsShown(Variable m)
    Wave Set=root:BL2:Set
    Wave/T words=root:BL2:SetText
    String text=words[%$("Edges_"+BL2Tag(m))]
    return BL2BandsTimes(text,Set[%EnergyUnit]==0 ? 1 : BL2FromKeV(1,m),StringFromList(Set[%EnergyUnit],"%.5g;%.0f;%.4g;"))
End

// Ranges in digitizer counts from edges in digitizer counts
Function/WAVE BL2EdgeRanges(Wave edges)
    Make/FREE/D/N=(max(0,numpnts(edges)-1),2) ranges=edges[p+q]
    return ranges
End

// The ranges of a series that is counted, in digitizer counts. Analyses from before version
// 8.8 have only the edges.
Function/WAVE BL2RangesOf(DFREF sd,Variable m)
    Wave/Z ranges=sd:$("ranges_"+BL2Tag(m))
    if(WaveExists(ranges))
        return ranges
    endif
    Wave/Z edges=sd:$("edges_"+BL2Tag(m))
    if(!WaveExists(edges))
        // Nothing is counted yet, for example in a series with neutron files only.
        Make/FREE/D/N=(0,2) none
        return none
    endif
    Wave old=BL2EdgeRanges(edges)
    return old
End

// Edges for the parts of the program that need only the start, the end and the steps between.
Function/WAVE BL2RangeEdges(Wave ranges)
    Variable i,n=DimSize(ranges,0),last=NaN
    Make/FREE/D/N=(n+1) edges=NaN
    for(i=0;i<n;i+=1)
        if(numtype(ranges[i][0]+ranges[i][1])==0)
            edges[i]=ranges[i][0]
            last=ranges[i][1]
        endif
    endfor
    edges[n]=last
    // A band that is left out has no width.
    for(i=n-1;i>=0;i-=1)
        if(numtype(edges[i])!=0)
            edges[i]=edges[i+1]
        endif
    endfor
    return edges
End

// The bands in use in keV. Those of the menu are rounded to 0.01 keV, 1 a.u. or 0.0001 V, so they
// are easy to change.
Function/WAVE BL2BandsNow()
    Wave Set=root:BL2:Set,no=root:BL2:SerNo
    Wave/T words=root:BL2:SetText
    Variable m=Set[%Method]
    String text=words[%$("Edges_"+BL2Tag(m))]
    if(BL2Of("Bands",m)==2 && strlen(text)>0)
        Wave typed=BL2ReadBands(text)
        return typed
    endif
    Make/FREE/D/N=(0,2) out
    if(numpnts(no)==0)
        return out
    endif
    BL2NeedCount(m)
    DFREF sd=BL2Folder(Set[%Series])
    Wave ranges=BL2RangesOf(sd,m)
    Redimension/N=(DimSize(ranges,0),2) out
    Variable per=str2num(StringFromList(Set[%EnergyUnit],"100;1;10000;"))
    out=BL2InKeV(round(per*ranges[p][q]*BL2EnergyScale(m))/per,m)
    return out
End

// Use these ranges in keV as your own bands.
Function BL2UseBands(Wave ranges)
    Wave Set=root:BL2:Set
    Wave/T words=root:BL2:SetText
    Variable m=Set[%Method]
    String text=BL2BandsText(ranges),problem=BL2EdgeProblem(text)
    if(strlen(problem))
        BL2BandFill()
        return BL2Fail(problem)
    endif
    words[%$("Edges_"+BL2Tag(m))]=text
    BL2PutOf("Bands",m,2)
    BL2Touch()
    return BL2Update()
End

// Give one band a new range. A neighbor that would overlap gives way.
Function BL2SetBand(Variable k,Variable low,Variable high)
    Wave now=BL2BandsNow()
    Variable i,n=DimSize(now,0),rows=max(n,k)
    if(k<1 || k>BL2MaxBands)
        return BL2Fail("There can be 1 to 8 bands.")
    endif
    Make/FREE/D/N=(rows,2) ranges=NaN
    for(i=0;i<n;i+=1)
        ranges[i][]=now[i][q]
    endfor
    ranges[k-1][0]=low
    ranges[k-1][1]=high
    if(numtype(low+high)==0)
        for(i=0;i<rows;i+=1)
            if(i<k-1 && ranges[i][1]>low)
                ranges[i][1]=low
            elseif(i>k-1 && ranges[i][0]<high)
                ranges[i][0]=high
            endif
            if(i!=k-1 && ranges[i][0]>=ranges[i][1])
                // Nothing is left of this one.
                ranges[i][]=NaN
            endif
        endfor
    endif
    return BL2UseBands(ranges)
End

// The window with the bands. It always shows what is in use, and typing makes the bands yours.

Function BL2BandOpen()
    DFREF g=root:BL2:Lists
    Wave Set=root:BL2:Set,no=root:BL2:SerNo
    if(numpnts(no)==0)
        return BL2Fail("Read some files first. The bands belong to a spectrum.")
    endif
    DoWindow/F BL2Bands
    if(V_flag)
        return BL2BandFill()
    endif
    Make/O/T/N=(1,5) g:bandText/WAVE=a=""
    Make/O/B/N=(1,5) g:bandMark/WAVE=b=0
    NewPanel/K=1/N=BL2Bands/W=(400,150,880,496) as "BL2   |   Energy bands of the protons"
    DefaultGUIFont/W=BL2Bands all={"Arial",12,0},panel={"Arial",12,0}
    ModifyPanel/W=BL2Bands fixedSize=1,cbRGB=(60500,62200,63800)
    TitleBox bandHead,win=BL2Bands,pos={16,10},frame=0,fSize=14,fStyle=1,fColor=(2200,24000,25000),title=" "
    TitleBox bandTip,win=BL2Bands,pos={16,32},frame=0,fSize=11,fColor=(24000,27000,32000),title="Click a number to change it. An empty band does not count."
    ListBox bandList,win=BL2Bands,pos={16,54},size={448,168},listWave=a,selWave=b,mode=6,selRow=-1,widths={66,84,84,104,104},fSize=12,frame=2,editStyle=1,proc=BL2ListProc
    TitleBox bandSum,win=BL2Bands,pos={16,230},frame=0,fSize=12,fColor=(3600,13000,18000),title=" "
    Button bandAdd,win=BL2Bands,pos={16,306},size={92,26},title="Add a band",fSize=12,proc=BL2ButtonProc
    Button bandLess,win=BL2Bands,pos={114,306},size={120,26},title="Remove the last",fSize=12,proc=BL2ButtonProc
    Button bandPeaks,win=BL2Bands,pos={240,306},size={140,26},title="Between the peaks",fSize=12,proc=BL2ButtonProc
    Button bandClose,win=BL2Bands,pos={386,306},size={78,26},title="Close",fSize=12,proc=BL2ButtonProc
    return BL2BandFill()
End

Function BL2BandFill()
    if(!WinType("BL2Bands"))
        return 0
    endif
    DFREF g=root:BL2:Lists
    Wave Set=root:BL2:Set,no=root:BL2:SerNo
    Variable m=Set[%Method],i,n
    String text,more
    if(BL2SeriesRow(Set[%Series])<0 || !BL2HasMethod(m))
        Make/O/T/N=(1,5) g:bandText/WAVE=none=""
        Make/O/B/N=(1,5) g:bandMark/WAVE=noMark=0
        TitleBox bandSum,win=BL2Bands,title="No events"
        return 0
    endif
    BL2NeedCount(m)
    DFREF sd=BL2Folder(Set[%Series])
    Wave ranges=BL2RangesOf(sd,m),bands=sd:$("bands_"+BL2Tag(m)),total=sd:$("total_"+BL2Tag(m))
    n=DimSize(ranges,0)
    Make/O/T/N=(max(n,1),5) g:bandText/WAVE=a=""
    Make/O/B/N=(max(n,1),5) g:bandMark/WAVE=b=n>0 ? 2*(q==1 || q==2) : 0
    BL2LabelsText(a,1,"Band;From "+BL2EnergyShort()+";To "+BL2EnergyShort()+";Openings;Protons;")
    for(i=0;i<n;i+=1)
        a[i][0]=BL2Protons(i+1)
        a[i][1]=BL2Cell(ranges[i][0]*BL2EnergyScale(m),BL2EnergyFormat())
        a[i][2]=BL2Cell(ranges[i][1]*BL2EnergyScale(m),BL2EnergyFormat())
        if(numtype(ranges[i][0]+ranges[i][1])==0)
            a[i][3]=BL2PM(bands[i][%net],bands[i][%net_sd])
            a[i][4]=BL2PM(bands[i][%counted],bands[i][%counted_sd])
        endif
    endfor
    // The same text again, to see later if a cell was really changed
    Duplicate/O/T a,g:bandBefore
    TitleBox bandHead,win=BL2Bands,title=BL2SeriesName(Set[%Series])+",  "+BL2MethodName(m)
    text="Protons, direct counting  "+BL2PM(total[%direct],total[%direct_sd])
    text+="\rProtons, Poisson counting  "+BL2PM(total[%poisson],total[%poisson_sd])
    sprintf more,"\rEvents in the windows:  proton %s,  background %s%s",BL2Big(total[%signal]),BL2Big(total[%background]),BL2CutText(m)
    text+=more
    sprintf more,"\rAbove the last band or in a gap: %s events of the proton window",BL2Big(total[%above])
    text+=more
    TitleBox bandSum,win=BL2Bands,title=text
    return 0
End

// A new number in the window
Function BL2BandEdit(Variable row,Variable col)
    DFREF g=root:BL2:Lists
    Wave/T a=g:bandText,before=g:bandBefore
    Wave now=BL2BandsNow()
    if(row<0 || row>=DimSize(now,0) || row>=DimSize(before,0) || col<1 || col>2)
        return 0
    endif
    if(cmpstr(a[row][col],before[row][col])==0)
        // A click into the cell without a new number changes nothing.
        return 0
    endif
    String cell=ReplaceString(" ",a[row][col],"")
    Wave Set=root:BL2:Set
    Variable value=BL2InKeV(str2num(cell),Set[%Method]),low=now[row][0],high=now[row][1]
    if(strlen(cell)>0 && !GrepString(cell,"^[0-9]*[.]?[0-9]+[.]?$"))
        BL2BandFill()
        return BL2Fail("\""+cell+"\" is not an energy ("+BL2EnergyShort()+").")
    endif
    if(strlen(cell)==0)
        low=NaN
        high=NaN
    elseif(col==1)
        low=value
    else
        high=value
    endif
    if(numtype(low)==0 && numtype(high)!=0)
        // A band that was empty gets its other end from the peaks, one peak wide.
        high=low+BL2PeakKeV()
    elseif(numtype(high)==0 && numtype(low)!=0)
        low=max(0,high-BL2PeakKeV())
    endif
    return BL2SetBand(row+1,low,high)
End

// Energy of the single protons in keV
Function BL2PeakKeV()
    Wave Set=root:BL2:Set
    DFREF res=BL2Results()
    Variable m=Set[%Method],row=BL2SeriesRow(Set[%Series])
    BL2NeedPeaks(m)
    Wave peaks=res:$("peak_"+BL2Tag(m))
    if(row>=0)
        if(numtype(peaks[row][0])==0)
            return round(100*peaks[row][0]*BL2Factor(m))/100
        endif
    endif
    return 20
End

Function BL2BandCommand(String what)
    Wave Set=root:BL2:Set
    if(cmpstr(what,"bandTable")==0)
        return BL2BandOpen()
    elseif(cmpstr(what,"bandClose")==0)
        // Igor must be done with the button before its window goes away.
        Execute/P/Q/Z "KillWindow/Z BL2Bands"
        return 0
    elseif(cmpstr(what,"bandPeaks")==0)
        BL2PutOf("Bands",Set[%Method],0)
        BL2Touch()
        return BL2Update()
    endif
    Wave now=BL2BandsNow()
    Variable n=DimSize(now,0)
    if(cmpstr(what,"bandLess")==0)
        if(n<2)
            return BL2Fail("One band must stay.")
        endif
        Make/FREE/D/N=(n-1,2) fewer=now[p][q]
        return BL2UseBands(fewer)
    endif
    if(n>=BL2MaxBands)
        return BL2Fail("There can be 1 to 8 bands.")
    endif
    // The new band is one peak wide and starts where the last one ends.
    Wave edges=BL2RangeEdges(now)
    Variable from=n>0 ? edges[n] : 0
    return BL2SetBand(n+1,from,from+BL2PeakKeV())
End

// The energies that count, in digitizer counts. Without a cut these are all energies. With a
// cut, 0 at the start and the full range at the end take nothing away.
Function BL2CutFrom(Variable m)
    Variable low=BL2Of("CutLow",m)
    return (BL2Of("Cut",m)==0 || low<=0) ? -Inf : low
End

Function BL2CutTo(Variable m)
    Variable high=BL2Of("CutHigh",m)
    return (BL2Of("Cut",m)==0 || high>=65535.5) ? Inf : high
End

// The kind of a cut that is switched on: 2 for direct counting only, 1 also for Poisson
// counting. A _5 file has an event for every opening, mostly noise, so Poisson counting needs it.
Function BL2CutKind(Variable m)
    Wave Set=root:BL2:Set
    if(BL2Of("Cut",m)>0)
        return BL2Of("Cut",m)
    elseif(BL2SeriesRow(Set[%Series])>=0)
        DFREF sd=BL2Folder(Set[%Series])
        Wave records=sd:run_records,openings=sd:run_openings
        return (sum(openings)>0 && sum(records)>=sum(openings)) ? 1 : 2
    endif
    return 2
End

// The energy cut in the unit of the screen

Function/S BL2CutNumber(String key,Variable m)
    Wave Set=root:BL2:Set
    return BL2Cell(BL2Of(key,m)*BL2EnergyScale(m),StringFromList(Set[%EnergyUnit],"%.4g;%.0f;%.4g;"))
End

Function/S BL2CutText(Variable m)
    String text
    if(BL2Of("Cut",m)==0)
        return ""
    endif
    sprintf text,",  cut %s to %s %s",BL2CutNumber("CutLow",m),BL2CutNumber("CutHigh",m),BL2EnergyShort()
    return text+SelectString(BL2Of("Cut",m)==1," for direct counting"," for both counts")
End

// 1 when the single-proton peak of the series on the screen lies outside of the cut
Function BL2CutMissesPeak()
    Wave Set=root:BL2:Set
    DFREF res=BL2Results()
    Variable m=Set[%Method],row=BL2SeriesRow(Set[%Series])
    if(row<0 || BL2Of("Cut",m)==0)
        return 0
    endif
    BL2NeedPeaks(m)
    Wave peaks=res:$("peak_"+BL2Tag(m))
    return numtype(peaks[row][0])==0 && (peaks[row][0]<BL2CutFrom(m) || peaks[row][0]>=BL2CutTo(m))
End
// The events in the two time windows, and the notebook "How the protons are counted". The page
// uses the synthetic series 9107 of the example data, or synthetic events of its own when the
// example is not loaded. It never shows a measured series, so it can be given to anyone.

// Events of the proton window minus those of the background window, for example 145 - 7 or,
// with windows of different lengths, 145 - 0.59 x 12
Function/S BL2Minus(Variable signal,Variable background,Variable m)
    Variable ratio=BL2WindowScale(m)
    return BL2Big(signal)+" - "+SelectString(abs(ratio-1)>1e-9,"",BL2Cell(ratio,"%.3g")+" x ")+BL2Big(background)
End

// Events of both windows that are inside the energy cut, for example 144 - 5. The result is
// empty when Poisson counting and direct counting use the same energies.
Function/S BL2InsideCut(DFREF sd,Variable m)
    Wave total=sd:$("total_"+BL2Tag(m))
    if(BL2Of("Cut",m)!=2)
        return ""
    endif
    return BL2Minus(total[%signal_cut],total[%background_cut],m)
End

// The events in the two windows on the Protons page
Function BL2WindowLines()
    Wave Set=root:BL2:Set
    Variable m=Set[%Method]
    String one="",two=""
    if(BL2SeriesRow(Set[%Series])>=0 && BL2HasMethod(m) && strlen(BL2WindowProblem(m))==0)
        BL2NeedCount(m)
        DFREF sd=BL2Folder(Set[%Series])
        Wave/Z total=sd:$("total_"+BL2Tag(m))
        if(WaveExists(total))
            one="Proton window:  "+BL2Big(total[%signal])+" events"
            two="Background window:  "+BL2Big(total[%background])+" events"
            if(BL2Of("Cut",m)==2)
                one+=",  in the cut "+BL2Big(total[%signal_cut])
                two+=",  in the cut "+BL2Big(total[%background_cut])
            endif
        endif
    endif
    TitleBox windowA,win=BL2Panel,title=SelectString(strlen(one)>0," ",one)
    TitleBox windowB,win=BL2Panel,title=SelectString(strlen(two)>0," ",two)
    return 0
End

// One paragraph. A tab after the first words starts the second column.
Function BL2CountLine(String ruler,String text)
    Variable head=cmpstr(ruler,"Head0")==0,title=cmpstr(ruler,"Title0")==0
    Notebook BL2Count0 ruler=$ruler
    if(head || title)
        Notebook BL2Count0 fSize=(title ? 20 : 14),fStyle=1,textRGB=(3000,26000,27000),text=text+"\r"
    else
        Variable cut=strsearch(text,"\t",0)
        if(cut>0)
            Notebook BL2Count0 fSize=11,fStyle=1,textRGB=(9000,12000,17000),text=text[0,cut-1],fStyle=0,text=text[cut,Inf]+"\r"
        else
            Notebook BL2Count0 fSize=11,fStyle=0,textRGB=(9000,12000,17000),text=text+"\r"
        endif
    endif
    return 0
End

// Synthetic events for the page: arrival time in µs, energy in keV. The result is the number of
// protons that were put in.
Function BL2PageEvents(DFREF v,Variable openings,Variable average)
    SetRandomSeed 0.42
    Make/FREE/D/N=(openings) number=poissonNoise(average),other=abs(enoise(1)),part=abs(enoise(1)),when=NaN,height=NaN
    // Openings with protons. One in twenty single protons loses a part of its energy.
    when=number[p]>0 ? 36.5+expnoise(2.2)+gnoise(0.7) : NaN
    height=number[p]>0 ? 20*number[p]+gnoise(1.3*sqrt(max(number[p],1))) : NaN
    height=(number[p]==1 && part[p]<0.05) ? height[p]*(0.25+14*part[p]) : height[p]
    // Openings without protons sometimes have background, at any time.
    when=(number[p]==0 && other[p]<0.016) ? 76.8+enoise(102.4) : when[p]
    height=(number[p]==0 && other[p]<0.011) ? 4.5+abs(gnoise(1)) : height[p]
    height=(number[p]==0 && other[p]>=0.011 && other[p]<0.0145) ? 20+gnoise(1.3) : height[p]
    height=(number[p]==0 && other[p]>=0.0145 && other[p]<0.016) ? 65+enoise(35) : height[p]
    Extract/O when,v:pageTime,numtype(when[p])==0
    Extract/O height,v:pageEnergy,numtype(when[p])==0
    Wave a=v:pageTime
    a=round(10*a[p])/10
    Variable seed=(1+mod(stopMSTimer(-2),9999))/10001
    SetRandomSeed seed
    return sum(number)
End

// The events of a series with the spec amp maximum. The result is the number of openings, and
// peak gets the energy of the single protons in keV.
Function BL2PageSeries(DFREF v,Variable series,Variable &peak)
    Wave Set=root:BL2:Set
    DFREF sd=BL2Folder(series),res=BL2Results()
    BL2NeedCount(0)
    BL2NeedPeaks(0)
    Wave e=sd:spec_energy,when=sd:spec_time,ei=sd:event_index,rc=sd:run_counted,ro=sd:run_openings,peaks=res:peak_spec
    Extract/O when,v:pageTime,rc[ei[p]] && numtype(e[p]+when[p])==0
    Extract/O e,v:pageEnergy,rc[ei[p]] && numtype(e[p]+when[p])==0
    Wave a=v:pageTime,b=v:pageEnergy
    a=round(10*(a[p]-Set[%Trigger])*Set[%SampleUS])/10
    b*=BL2Factor(0)
    peak=peaks[BL2SeriesRow(series)][0]*BL2Factor(0)
    Make/FREE/D/N=(numpnts(ro)) opened=rc[p]*ro[p]
    return sum(opened)
End

// Count the events of the page in the windows of the standard analysis v0.4, 33 to 65 µs and 65
// to 97 µs, with both ends. pageBands gets a row for each band and pageSums the totals.
Function BL2PageNumbers(DFREF v,Variable openings,Variable peak)
    Wave when=v:pageTime,height=v:pageEnergy
    Variable i,n=numpnts(when)
    Make/FREE/D/N=(n) inOne=when[p]>=32.95 && when[p]<65.05,inTwo=when[p]>=64.95 && when[p]<97.05,pick
    Make/O/D/N=(4,4) v:pageBands/WAVE=bands=0
    Make/O/D/N=7 v:pageSums/WAVE=sums=0
    sums[0]=sum(inOne)
    sums[1]=sum(inTwo)
    sums[2]=sums[0]-sums[1]
    sums[3]=BL2Poisson(sums[2],openings)
    sums[4]=sqrt(sums[0]+sums[1])/(1-sums[2]/openings)
    for(i=0;i<4;i+=1)
        // The first band starts at 0.3 of the peak, and the others halfway between two peaks.
        bands[i][0]=i==0 ? 0.3*peak : (i+0.5)*peak
        bands[i][1]=(i+1.5)*peak
        pick=inOne[p] && height[p]>=bands[i][0] && height[p]<bands[i][1]
        bands[i][2]=sum(pick)
        pick=inTwo[p] && height[p]>=bands[i][0] && height[p]<bands[i][1]
        bands[i][3]=sum(pick)
        sums[5]+=(i+1)*(bands[i][2]-bands[i][3])
        sums[6]+=(i+1)^2*(bands[i][2]+bands[i][3])
    endfor
    sums[6]=sqrt(sums[6])
    return 0
End

// The plots of the page: the map, the two projections and the bands
Function BL2PagePlot(String which,String source)
    DFREF v=BL2FigureFolder("BL2CountPage")
    Wave when=v:pageTime,height=v:pageEnergy,bands=v:pageBands
    Variable top,i
    KillWindow/Z BL2Picture
    Display/K=1/N=BL2Picture/W=(120,60,740,440)
    strswitch(which)
        case "map":
            top=BL2Hist2D(v,"PageMap",height,when,0,0.5,200,-25.65,0.8,256)
            Wave image=v:PageMap
            BL2Image("BL2Picture",image,top,0,"Events")
            SetAxis/W=BL2Picture bottom 0,100
            SetAxis/W=BL2Picture left -25.6,179.2
            BL2AxisText("BL2Picture","bottom","Energy (keV)")
            BL2AxisText("BL2Picture","left","Arrival time (µs)")
            SetDrawLayer/W=BL2Picture UserFront
            SetDrawEnv/W=BL2Picture xcoord=bottom,ycoord=left,fillfgc=(65535,30840,43690,9000),linefgc=(58339,4626,28270),linethick=1.6
            DrawRect/W=BL2Picture 0,65,100,33
            SetDrawEnv/W=BL2Picture xcoord=bottom,ycoord=left,fillfgc=(23130,53970,30840,9000),linefgc=(0,35466,24158),linethick=1.6
            DrawRect/W=BL2Picture 0,97,100,65
            SetDrawEnv/W=BL2Picture xcoord=bottom,ycoord=left,textxjust=2,textyjust=1,fname="Arial",fsize=11,textrgb=(45000,3000,21000)
            DrawText/W=BL2Picture 99,49,"Proton window"
            SetDrawEnv/W=BL2Picture xcoord=bottom,ycoord=left,textxjust=2,textyjust=1,fname="Arial",fsize=11,textrgb=(0,24000,16000)
            DrawText/W=BL2Picture 99,81,"Background window"
            BL2Frame("BL2Picture",0,"The 2D plot",source+",  one event for each opening with a pulse")
            break
        case "timing":
            top=BL2Hist(v,"PageTiming",when,-25.65,0.8,256,1)
            Wave h=v:PageTiming
            BL2Steps("BL2Picture",h,"timing","blue",0.25,1.4,0)
            BL2Shade("BL2Picture",33,65,65535,30840,43690,17000,"proton\rwindow, S")
            BL2Shade("BL2Picture",65,97,23130,53970,30840,15000,"background\rwindow, B")
            ModifyGraph/W=BL2Picture log(left)=1
            SetAxis/W=BL2Picture left 0.7,12*top
            SetAxis/W=BL2Picture bottom -25.6,179.2
            BL2AxisText("BL2Picture","bottom","Arrival time (µs)")
            BL2AxisText("BL2Picture","left","Events per 0.8 µs")
            BL2Frame("BL2Picture",0,"Timing spectrum",source+",  the 2D plot projected on the time axis, all energies")
            break
        case "energy":
        case "net":
            Extract/FREE height,one,when[p]>=32.95 && when[p]<65.05
            Extract/FREE height,two,when[p]>=64.95 && when[p]<97.05
            top=BL2Hist(v,"PageSignal",one,0,0.5,200,0)
            BL2Hist(v,"PageBackground",two,0,0.5,200,0)
            Wave h1=v:PageSignal,h2=v:PageBackground
            Duplicate/O h1,v:PageNet/WAVE=h3
            h3=max(h1[p]-h2[p],0.1)
            h1=max(h1[p],0.1)
            h2=max(h2[p],0.1)
            if(cmpstr(which,"energy")==0)
                BL2Steps("BL2Picture",h1,"signal","orange",0.2,1.5,0)
                BL2Steps("BL2Picture",h2,"background","green",0.35,1.3,0)
                BL2Key("BL2Picture","RT",3,4,0,"\\s(signal) Events in the proton window\r\\s(background) Events in the background window")
                BL2Frame("BL2Picture",0,"Two energy spectra",source+",  each time window projected on the energy axis")
            else
                BL2Steps("BL2Picture",h3,"net","red",0,1.6,0)
                for(i=0;i<4;i+=1)
                    BL2Shade("BL2Picture",bands[i][0],bands[i][1],str2num(StringFromList(i,"16000;60000;12000;34000;")),str2num(StringFromList(i,"30000;36000;42000;18000;")),str2num(StringFromList(i,"60000;12000;24000;44000;")),7000,"x "+num2istr(i+1))
                    BL2Mark("BL2Picture",bands[i][0],"gray",2)
                endfor
                BL2Mark("BL2Picture",bands[3][1],"gray",2)
                BL2Frame("BL2Picture",0,"Energy spectrum of the protons",source+",  proton window minus background window")
            endif
            ModifyGraph/W=BL2Picture log(left)=1
            SetAxis/W=BL2Picture left 0.7,12*top
            SetAxis/W=BL2Picture bottom 0,100
            BL2AxisText("BL2Picture","bottom","Energy (keV)")
            BL2AxisText("BL2Picture","left","Events per 0.5 keV")
            break
    endswitch
    DoUpdate/W=BL2Picture
    Notebook BL2Count0 ruler=Text0,picture={BL2Picture,-5,1},text="\r"
    KillWindow/Z BL2Picture
    return 0
End

Function BL2CountPage()
    NVAR/Z example=root:BL2:exampleData
    Variable series=NaN
    if(NVAR_Exists(example))
        // Only the example data have this mark, so a measured series never comes here.
        if(example && BL2SeriesRow(9107)>=0)
            series=9107
        endif
    endif
    return BL2CountPageOf(series)
End

Function BL2CountPageOf(Variable series)
    Variable openings=200000,made=NaN,i,peak=20
    String source="Synthetic events",text
    BL2Status("Writing the page ...")
    KillWindow/Z BL2Picture
    DFREF v=BL2FigureFolder("BL2CountPage")
    if(numtype(series)==0)
        openings=BL2PageSeries(v,series,peak)
        source="Synthetic series "+num2istr(series)
    else
        made=BL2PageEvents(v,openings,0.05)
    endif
    BL2PageNumbers(v,openings,peak)
    Wave sums=v:pageSums,bands=v:pageBands
    Variable s1=sums[0],b1=sums[1],x1=sums[2],p1=sums[3],sd1=sums[4],d1=sums[5],sd2=sums[6]
    KillWindow/Z BL2Count0
    NewNotebook/F=1/K=1/N=BL2Count0/W=(110,60,850,800) as "BL2   |   How the protons are counted"
    Notebook BL2Count0 showRuler=0,pageMargins={36,36,36,36}
    Notebook BL2Count0 newRuler=Title0,margins={0,0,650},spacing={0,8,0},rulerDefaults={"Arial",20,1,(3000,26000,27000)}
    Notebook BL2Count0 newRuler=Text0,margins={0,0,650},spacing={0,6,0},rulerDefaults={"Arial",11,0,(9000,12000,17000)}
    Notebook BL2Count0 newRuler=Head0,margins={0,0,650},spacing={16,6,0},rulerDefaults={"Arial",14,1,(3000,26000,27000)}
    Notebook BL2Count0 newRuler=Row0,margins={0,210,650},tabs={210},spacing={0,3,0},rulerDefaults={"Arial",11,0,(9000,12000,17000)}
    Notebook BL2Count0 newRuler=Row1,margins={0,0,650},tabs={90,190,290,390,490},spacing={0,3,0},rulerDefaults={"Arial",11,0,(9000,12000,17000)}

    BL2CountLine("Title0","How the protons are counted")
    BL2CountLine("Text0","There are two ways: Poisson counting and direct counting. Both start with the same 2D plot. One looks at it along the time axis, and the other one along the energy axis.")
    if(numtype(series)==0)
        text="Data on this page:  "+source+" of the example data. The events are simulated and belong to no measurement."
    else
        text="Data on this page:  synthetic events. They are made with random numbers and belong to no measurement. The number of protons that were put in is known, so both ways can be compared with it."
    endif
    BL2CountLine("Text0",text)

    BL2CountLine("Head0","Step 1   One event for each opening of the trap")
    BL2CountLine("Text0","The trap is opened "+BL2Big(openings)+" times here. After each opening the detector signal is recorded for about 200 µs. The highest pulse in this record is the event. Its height gives the energy, and its position gives the arrival time. An opening without a pulse gives no event. An opening with two protons also gives only one event, because both protons arrive together and make one pulse of twice the height.")

    BL2CountLine("Head0","Step 2   The 2D plot and the two time windows")
    BL2CountLine("Text0","Every event is one point in the plot of arrival time against energy.")
    BL2PagePlot("map",source)
    BL2CountLine("Row0","Around 20 keV\tOne proton")
    BL2CountLine("Row0","Around 40 and 60 keV\tTwo and three protons that arrived together")
    BL2CountLine("Row0","Points at all times\tBackground: electronic noise at low energy, protons from decays while the trap is open, and other particles")
    BL2CountLine("Text0","The trapped protons arrive shortly after the door opens, so all of them are in the proton window, 33 to 65 µs, with both ends. This window also has some background. The background comes at any time, so the background window, 65 to 97 µs, has about the same amount of it but no trapped protons. Both windows use the same energies.")

    BL2CountLine("Head0","The symbols on this page")
    BL2CountLine("Row0","M\tNumber of trap openings.  Here M = "+BL2Big(openings))
    BL2CountLine("Row0","S\tEvents in the proton window: protons and background together.  Here S = "+BL2Big(s1))
    BL2CountLine("Row0","B\tEvents in the background window: background only.  Here B = "+BL2Big(b1))
    BL2CountLine("Row0","r\tLength ratio: the length of the proton window divided by the length of the background window.  Here r = 32 µs / 32 µs = 1")
    BL2CountLine("Row0","r B\tThe background that is expected inside the proton window. If the background window were only half as long as the proton window, B would hold only half of this background, and r = 2 would correct for it")
    BL2CountLine("Row0","X\tEvents with protons, X = S - r B. This is the number of openings with at least one proton.  Here X = "+BL2Big(x1))
    BL2CountLine("Row0","L\tAverage number of protons in one opening.  Here L = "+BL2Cell(p1/openings,"%.4f"))
    BL2CountLine("Row0","P\tNumber of protons from Poisson counting.  Here P = "+BL2Big(p1))
    BL2CountLine("Row0","n\tNumber of protons that belongs to an energy band: 1, 2, 3 or 4")
    BL2CountLine("Row0","Sn, Bn\tS and B again, but only the events in the energy band of n protons. S1 and B1 belong to one proton, S2 and B2 to two protons")
    BL2CountLine("Row0","D\tNumber of protons from direct counting.  Here D = "+BL2Big(d1))
    BL2CountLine("Row0","ln, exp\tNatural logarithm and exponential function. One undoes the other")
    BL2CountLine("Row0","sqrt\tSquare root. A count of N events has the statistical uncertainty sqrt(N)")
    BL2CountLine("Row0","µs, keV\tMicrosecond, the unit of the arrival time, and kiloelectronvolt, the unit of the energy")
    BL2CountLine("Row0","±\tPlus or minus. The number behind it is the statistical uncertainty, one standard deviation")

    BL2CountLine("Head0","Poisson counting   Project the 2D plot on the time axis")
    BL2CountLine("Text0","Forget the energy, and add up all events that have the same arrival time. This is the timing spectrum. All energies are used, and no energy cut. The BL2 standard analysis v0.4 counts this way.")
    BL2PagePlot("timing",source)
    BL2CountLine("Row0","1. Events in the proton window\tS = "+BL2Big(s1))
    BL2CountLine("Row0","2. Events in the background window\tB = "+BL2Big(b1))
    BL2CountLine("Row0","3. Length ratio\tr = 1, because both windows are 32 µs long")
    BL2CountLine("Row0","4. Subtract the background\tX = S - r B = "+BL2Big(s1)+" - 1 x "+BL2Big(b1)+" = "+BL2Big(x1))
    BL2CountLine("Text0","X is not yet the number of protons. One proton and two protons arrive at the same time, so they lie on top of each other in the timing spectrum, and both count as one event. X is the number of openings with at least one proton.")
    BL2CountLine("Text0","The decays are random. If an opening has L protons on average, the Poisson distribution says that the part exp(-L) of the openings has no proton, and the part 1 - exp(-L) has at least one. For M openings this is X = M (1 - exp(-L)). Solved for L it is L = -ln(1 - X / M). All M openings together have P = M L protons:")
    BL2CountLine("Row0","5. Poisson correction\tP = -M ln(1 - X / M) = -"+BL2Big(openings)+" x ln(1 - "+BL2Big(x1)+" / "+BL2Big(openings)+") = "+BL2Big(p1))
    BL2CountLine("Row0","6. Uncertainty of P\tsqrt(S + r² B) / (1 - X / M) = "+BL2Big(sd1))
    BL2CountLine("Text0","The square root is the uncertainty of X. S has the uncertainty sqrt(S), r B has r sqrt(B), and the squares of both are added. The division by 1 - X / M carries it through the Poisson formula.")
    BL2CountLine("Text0","The correction adds "+BL2Big(p1-x1)+" protons that were hidden behind other protons.")

    BL2CountLine("Head0","Direct counting   Project the time windows on the energy axis")
    BL2CountLine("Text0","Now the time is used only to choose the events. Take the events in the proton window, forget their exact time, and add up all events that have the same energy. This is the energy spectrum of the proton window. Do the same for the background window.")
    BL2PagePlot("energy",source)
    BL2CountLine("Text0","One, two and three protons are now separate peaks, because their energies are different. This is what the timing spectrum cannot show. Then the background spectrum is subtracted, and the rest is divided into energy bands, one for each number of protons.")
    BL2PagePlot("net",source)
    BL2CountLine("Row1","Band, n\tEnergy (keV)\tSn\tBn\tSn - r Bn\tn (Sn - r Bn)")
    for(i=0;i<4;i+=1)
        text=BL2Protons(i+1)+"\t"+BL2Cell(bands[i][0],"%.2f")+" to "+BL2Cell(bands[i][1],"%.2f")+"\t"+BL2Big(bands[i][2])+"\t"+BL2Big(bands[i][3])+"\t"+BL2Big(bands[i][2]-bands[i][3])
        BL2CountLine("Row1",text+"\t"+num2istr(i+1)+" x "+BL2Big(bands[i][2]-bands[i][3])+" = "+BL2Big((i+1)*(bands[i][2]-bands[i][3])))
    endfor
    BL2CountLine("Row0","Sum of the bands\tD = sum of n (Sn - r Bn) = "+BL2Big(d1))
    BL2CountLine("Row0","Uncertainty of D\tsqrt(sum of n² (Sn + r² Bn)) = "+BL2Big(sd2))
    BL2CountLine("Text0","An event with n protons counts n times, so its uncertainty counts n times too. This is the n² in the square root.")
    BL2CountLine("Text0","Each event is multiplied by its number of protons, so no Poisson correction is needed. An event at the limit between two bands belongs to the upper band only, so it is never counted twice.")

    BL2CountLine("Head0","Where the energy cut works")
    BL2CountLine("Text0","The energy cut is a lower and an upper limit on the energy axis. It belongs to direct counting. It is the same for both time windows, because the background that is subtracted must have the same energies as the background under the protons. Poisson counting keeps all energies. Only for files that have a record for every opening, the _5 files, Poisson counting needs the cut too, because most of their records are noise.")

    BL2CountLine("Head0","Both ways side by side")
    if(numtype(made)==0)
        BL2CountLine("Row0","Protons that were put in\t"+BL2Big(made))
    endif
    BL2CountLine("Row0","P, Poisson counting\t"+BL2PM(p1,sd1))
    BL2CountLine("Row0","D, direct counting\t"+BL2PM(d1,sd2))
    BL2CountLine("Row0","Strong side of Poisson counting\tIt needs no energy, so protons that lost energy and pulses at the end of the digitizer range count as well")
    BL2CountLine("Row0","Weak side of Poisson counting\tIt cannot see how many protons are in an event. It needs the correction")
    BL2CountLine("Row0","Strong side of direct counting\tIt sees one, two and three protons separately")
    BL2CountLine("Row0","Weak side of direct counting\tIt depends on the limits of the bands. A proton that lost much energy can be missed")
    BL2CountLine("Text0","The two ways make different mistakes. When they agree, the count is in good order.")

    BL2CountLine("Head0","Where to find these numbers for your series")
    BL2CountLine("Row0","S and B\tPage 3, at the bottom of the settings, and the box beside the 2D plot. Saved as signal_counts and background_counts in the series summary")
    BL2CountLine("Row0","S and B inside the energy cut\tThe same places. Saved as signal_counts_in_cut and background_counts_in_cut")
    BL2CountLine("Row0","P, Poisson counting\tThe blue card. Saved as protons_poisson")
    BL2CountLine("Row0","D, direct counting\tThe orange card. Saved as protons_direct")
    BL2CountLine("Row0","The bands\tBand table... on page 3. Saved as bands_spec, bands_gauss and bands_trap")
    BL2CountLine("Row0","Each run\tTable of the runs on page 8")
    KillDataFolder/Z v
    Notebook BL2Count0 changeableByCommandOnly=1
    DoWindow/F BL2Count0
    Notebook BL2Count0 selection={startOfFile,startOfFile},findText={"",1}
    BL2Status("The page is open. It uses synthetic data only, so it shows nothing of a measured series.")
    return 0
End
