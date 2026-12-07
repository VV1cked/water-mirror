function [markChanged,projectIO] = createCalibrationPanel(page,getSnapshot,showModel,onChanged,getAxes)
% CREATECALIBRATIONPANEL Classic MATLAB controls; no additional toolbox.
% getSnapshot returns the current mesh, sensor coordinates and IDs.
if nargin<3, showModel=[]; end
if nargin<4, onChanged=@()[]; end
if nargin<5, getAxes=@()[1;2]; end
result=[]; running=false; stopped=false; stale=false; selectedRow=[]; coverage=[]; unitMode=1; u=tankDisplayUnits(unitMode); plotGrid=[]; preferredComponent=0; selectedPair=1; branch=-1; influence=[]; inverseModel=[]; calibrationRanges=[];
defaultRanges=[-1 1 .25;-1 1 .25;-1 1 .25];
defaultAngleRanges=[-30 30 15;-30 30 15;0 0 15];
cosineRanges=defaultRanges; angleRanges=defaultAngleRanges; rangeKind=1;
settings=uipanel('Parent',page,'Title','Calibration settings','Units','normalized','Position',[.015 .02 .27 .96]);
rangeMode=uicontrol(settings,'Style','popupmenu','Units','normalized','Position',[.04 .925 .92 .055], ...
 'String',{'Direction cosines (XYZ)','Roll / pitch / yaw (deg)'},'Callback',@rangeModeChanged,'Tag','CalibrationRangeMode');
rangeHint=uicontrol(settings,'Style','text','Units','normalized','Position',[.04 .865 .92 .055], ...
 'String','Unit sphere: Ix^2+Iy^2+Iz^2=1','HorizontalAlignment','left','Tag','CalibrationRangeHint');
ranges=tankTable(settings,'Units','normalized','Position',[.04 .65 .92 .21], ...
 'Data',defaultRanges,'RowName',{'Ix','Iy','Iz'}, ...
 'ColumnName',{'Start','End','Step'},'ColumnEditable',true(1,3),'CellEditCallback',@settingsChanged,'Tag','CalibrationDirectionRanges');
uicontrol(settings,'Style','text','Units','normalized','Position',[.04 .595 .92 .05], ...
 'String','h samples / direction','HorizontalAlignment','left');
levels=uicontrol(settings,'Style','edit','Units','normalized','Position',[.04 .54 .92 .05],'String','51','Callback',@settingsChanged);
runButton=uicontrol(settings,'Style','pushbutton','Units','normalized','Position',[.04 .465 .59 .065], ...
 'String','Run calibration','Callback',@run,'Tag','CalibrationRun');
stopButton=uicontrol(settings,'Style','pushbutton','Units','normalized','Position',[.66 .465 .30 .065], ...
 'String','Stop','Enable','off','Callback',@stop);
matButton=uicontrol(settings,'Style','pushbutton','Units','normalized','Position',[.04 .385 .45 .065], ...
 'String','Save MAT','Enable','off','Callback',@saveMat);
csvButton=uicontrol(settings,'Style','pushbutton','Units','normalized','Position',[.51 .385 .45 .065], ...
 'String','Save CSV','Enable','off','Callback',@saveCsv);
info=uicontrol(settings,'Style','text','Units','normalized','Position',[.04 .04 .92 .32], ...
 'String','Set inertia ranges and run. All sensors must be valid.','HorizontalAlignment','left');
plotSettings=uipanel('Parent',page,'Title','Plot settings','Units','normalized', ...
 'Position',[.31 .81 .67 .18],'Tag','CalibrationPlotSettings');
uicontrol(plotSettings,'Style','text','Units','normalized','Position',[.58 .78 .18 .17], ...
 'String','Axes','HorizontalAlignment','left');
uicontrol(plotSettings,'Style','text','Units','normalized','Position',[.02 .78 .26 .17], ...
 'String','View','HorizontalAlignment','left');
uicontrol(plotSettings,'Style','text','Units','normalized','Position',[.30 .78 .26 .17], ...
 'String','Characteristic','HorizontalAlignment','left');
uicontrol(plotSettings,'Style','text','Units','normalized','Position',[.78 .78 .20 .17], ...
 'String','Series','HorizontalAlignment','left');
axesMode=uicontrol(plotSettings,'Style','popupmenu','Units','normalized','Position',[.58 .54 .18 .23], ...
 'String',{'V','Ix','Iy','Iz','V - Ix','V - Iy','V - Iz','Ix - Iy','Ix - Iz','Iy - Iz'},'Callback',@axesChanged,'Tag','CalibrationPlotAxes');
metric=uicontrol(plotSettings,'Style','popupmenu','Visible','off','Units','normalized','Position',[.02 .54 .26 .23], ...
 'String',{'Wet fraction, %','Wet length, m','h(V), m','Sensitivity, m/m^3','Active sensors','Sensitivity left','Sensitivity right','Mass center XYZ','Mass center trajectory','Blind zones (intervals)','Blind fraction by direction','Mass center displacement','Mass center distance','Mirror area, m^2','Reserved','Response family','Inverse calibration','Total sensitivity','Response envelope','Response deviation'},'Callback',@metricChanged,'Tag','CalibrationMetric');
viewMode=uicontrol(plotSettings,'Style','popupmenu','Units','normalized','Position',[.02 .54 .26 .23], ...
 'String',{'Sensor response','Inertia influence','Calibration curve','Diagnostics','Mass properties'},'Callback',@viewChanged,'Tag','CalibrationView');
detail=uicontrol(plotSettings,'Style','popupmenu','Units','normalized','Position',[.30 .54 .26 .23], ...
 'String',{'Level, %'},'Callback',@detailChanged,'Tag','CalibrationCharacteristic');
angleMetric=uicontrol(plotSettings,'Style','popupmenu','Units','normalized','Position',[.78 .54 .20 .23], ...
 'String',{'All'},'Callback',@componentChanged,'Tag','CalibrationComponent');
fixedLabel=uicontrol(plotSettings,'Style','text','Units','normalized','Position',[.02 .31 .29 .18], ...
 'String','Direction','HorizontalAlignment','left');
branchLabel=uicontrol(plotSettings,'Style','text','Units','normalized','Position',[.34 .31 .14 .18], ...
 'String','Branch','HorizontalAlignment','left');
fillLabel=uicontrol(plotSettings,'Style','text','Units','normalized','Position',[.51 .31 .21 .18], ...
 'String','Fixed fill, %','HorizontalAlignment','left');
fixedAlpha=uicontrol(plotSettings,'Style','popupmenu','Units','normalized','Position',[.02 .06 .30 .23], ...
 'String',{'--'},'Enable','off','Callback',@fixedAngleChanged,'Tag','CalibrationFixedDirection');
fixedBeta=uicontrol(plotSettings,'Style','popupmenu','Units','normalized','Position',[.34 .06 .14 .23], ...
 'String',{'--'},'Enable','off','Callback',@fixedAngleChanged,'Tag','CalibrationDirectionBranch');
angleFill=uicontrol(plotSettings,'Style','edit','Units','normalized','Position',[.51 .06 .20 .23], ...
 'String','50','TooltipString','Target fill, %','Callback',@angularInputChanged,'Tag','CalibrationFixedFill');
angleRun=uicontrol(plotSettings,'Style','pushbutton','Units','normalized','Position',[.73 .06 .25 .23], ...
 'String','Rebuild plot','Enable','off','Callback',@evaluateAngles,'Tag','CalibrationBuildPlot');
plotAx=axes('Parent',page,'Units','normalized','Position',[.38 .49 .56 .29],'Tag','CalibrationAxes');
grid(plotAx,'on');
tableView=tankTable(page,'Units','normalized','Position',[.31 .025 .67 .27], ...
 'RowName',[],'Data',cell(0,0),'ColumnEditable',false,'CellSelectionCallback',@selectRow,'Tag','CalibrationResults');
showButton=uicontrol(page,'Style','pushbutton','Units','normalized','Position',[.31 .305 .26 .055], ...
 'String','Show selected sample in Model','Enable','off','Callback',@openSample);
selectionInfo=uicontrol(page,'Style','text','Units','normalized','Position',[.58 .305 .20 .055], ...
 'HorizontalAlignment','left','String','Select a sample on the plot or in the table.');
exportButton=uicontrol(page,'Style','pushbutton','Units','normalized','Position',[.79 .305 .19 .055], ...
 'String','Export to Workspace','Enable','off','Callback',@exportWorkspace,'Tag','CalibrationWorkspaceExport');
markChanged=@invalidate;
projectIO=struct('capture',@captureState,'restore',@restoreState,'isRunning',@isRunning,'setUnits',@setUnits,'setAxes',@setAxes,'workspace',@workspaceData);
updatePlotControls();

function codes=viewCodes(k)
 groups={1,[16 19 20],17,[4 18 5 10 11 14 3 2 6 7],[8 12 13 9]};
 codes=groups{k};
end
function syncView()
 m=get(metric,'Value'); k=1;
 for j=1:5
    if any(viewCodes(j)==m), k=j; break; end
 end
 codes=viewCodes(k); names=get(metric,'String'); labels=names(codes);
 if m==1, labels={'Level, %'}; end
 set(viewMode,'Value',k,'Enable',onOff(~running));
 set(detail,'Value',1,'String',labels,'UserData',codes);
 j=find(codes==m,1); if isempty(j), j=1; end
 set(detail,'Value',j,'Enable',onOff(~running&&numel(codes)>1));
end
function viewChanged(~,~)
 if running, return; end
 codes=viewCodes(get(viewMode,'Value')); set(metric,'Value',codes(1)); metricChanged([],[]);
end
function detailChanged(~,~)
 if running, return; end
 codes=get(detail,'UserData'); set(metric,'Value',codes(get(detail,'Value'))); metricChanged([],[]);
end
function setAxes(axes)
 if isempty(result), return; end
 result=tankReframeCalibration(result,axes);
 coverage=[];
 if ~isempty(plotGrid)
    for k=1:size(plotGrid.inertia,1)
        a=tankInertiaAngles(plotGrid.inertia(k,:),axes);
        plotGrid.alpha(k)=a(1); plotGrid.beta(k)=a(2);
    end
 end
 showStatus(); refresh([],[]);
end
function setUnits(k)
 unitMode=k; u=tankDisplayUnits(k);
 names=get(metric,'String');
 names{2}=['Wet length, ' u.lengthName]; names{3}=['h(V), ' u.lengthName];
 names{4}=['Sensitivity, ' u.sensitivityName]; names{14}=['Mirror area, ' u.areaName];
 set(metric,'String',names);
 refresh([],[]);
end

function angularInputChanged(~,~)
 if running, return; end
 if any(get(axesMode,'Value')==[2 3 4 8 9 10]), updatePlot(); end
end
function axesChanged(~,~)
 if running, return; end
 if any(get(metric,'Value')==[9 10 11 16 17 19 20]), set(axesMode,'Value',1); end
 updatePlot();
end
function fixedAngleChanged(src,~)
 if running||isempty(result)||result.completedPairs==0, return; end
 mode=get(axesMode,'Value'); D=result.directions(1:result.completedPairs,:);
 values=get(src,'UserData'); j=get(src,'Value');
 if isempty(values)||j>numel(values), return; end
 if mode==1
    selectedPair=values(j);
 elseif src==fixedBeta
    branch=values(j);
    spec=tankInertiaPlotSpec(mode);
    if spec(3)>0
        old=D(selectedPair,spec(3));
        idx=find(branch*D(:,spec(4))>=-1e-12);
        if ~isempty(idx), [~,k]=min(abs(D(idx,spec(3))-old)); selectedPair=idx(k); end
    end
 else
    spec=tankInertiaPlotSpec(mode);
    idx=find(abs(D(:,spec(3))-values(j))<=1e-12&branch*D(:,spec(4))>=-1e-12);
    if ~isempty(idx), selectedPair=idx(1); end
 end
 updatePlot();
end
function syncFixedAngles(mode,m,hasData)
 set(fixedLabel,'String','Direction: R/P/Y deg (Ix, Iy, Iz)'); set(branchLabel,'String','Branch');
 if mode==1
    set(fixedAlpha,'Position',[.02 .06 .69 .23]);
    set(fixedLabel,'Position',[.02 .31 .69 .18]);
    set([branchLabel,fixedBeta,fillLabel,angleFill],'Visible','off');
 else
    set(fixedAlpha,'Position',[.02 .06 .30 .23]);
    set(fixedLabel,'Position',[.02 .31 .29 .18]);
    set([branchLabel,fixedBeta,fillLabel,angleFill],'Visible','on');
 end
 if ~hasData||m==11
    disableFixed(fixedAlpha); disableFixed(fixedBeta); return;
 end
 D=result.directions(1:result.completedPairs,:);
 if mode==1
    names=cell(size(D,1),1);
    for k=1:size(D,1), names{k}=tankInertiaDirectionLabel(D(k,:),result.attitudeAxes); end
    set(fixedAlpha,'Value',1,'String',names,'UserData',1:size(D,1));
    set(fixedAlpha,'Value',selectedPair,'Enable',onOff(~running));
    disableFixed(fixedBeta); return;
 end
 spec=tankInertiaPlotSpec(mode); labels={'Ix','Iy','Iz'};
 set(branchLabel,'String',[labels{spec(4)} ' sign']);
 branches=[-1 1]; keep=arrayfun(@(b)any(b*D(:,spec(4))>=-1e-12),branches);
 branches=branches(keep);
 if ~any(branches==branch), branch=branches(1); end
 names=arrayfun(@(b)sprintf('%+d',b),branches,'UniformOutput',false);
 set(fixedBeta,'Value',1,'String',names,'UserData',branches);
 set(fixedBeta,'Value',find(branches==branch,1),'Enable',onOff(~running));
 if spec(3)==0, set(fixedLabel,'String','Direction slice'); disableFixed(fixedAlpha); return; end
 set(fixedLabel,'String',['Fixed ' labels{spec(3)}]);
 idx=find(branch*D(:,spec(4))>=-1e-12);
 vals=unique(round(D(idx,spec(3))*1e12)/1e12);
 [~,j]=min(abs(vals-D(selectedPair,spec(3))));
 if abs(vals(j)-D(selectedPair,spec(3)))>1e-12
    candidates=idx(abs(D(idx,spec(3))-vals(j))<=1e-12); selectedPair=candidates(1);
 end
 names=arrayfun(@(x)sprintf('%+.8g',x),vals,'UniformOutput',false);
 set(fixedAlpha,'Value',1,'String',names,'UserData',vals);
 set(fixedAlpha,'Value',j,'Enable',onOff(~running));
end
function disableFixed(h)
 set(h,'Value',1,'String',{'--'},'UserData',[],'Enable','off');
end
function metricChanged(~,~)
 if running, return; end
 preferredComponent=0;
 if any(get(metric,'Value')==[16 19 20])&&~isempty(result), preferredComponent=numel(result.sensorIDs)+1; end
 if any(get(metric,'Value')==[9 10 11 16 17 19 20]), set(axesMode,'Value',1); end
 updatePlot();
end
function updatePlot()
 % A grid contains every scalar characteristic in SI. Recalculate only
 % if the independent axes or relevant fixed parameters have changed.
 if running||~ishandle(page), return; end
 mode=get(axesMode,'Value');
 if isempty(result)||result.completedPairs==0||mode==1
    refresh([],[]); return;
 end
 fill=0.5;
 if any(mode==[2 3 4 8 9 10])
    fill=str2double(get(angleFill,'String'))/100;
    if ~isreal(fill)||~isfinite(fill)||fill<0||fill>1
        plotGrid=[]; refresh([],[]); return;
    end
 end
 syncFixedAngles(mode,get(metric,'Value'),true);
 pairIndex=selectedPair;
 same=~isempty(plotGrid)&&plotGrid.mode==mode;
 if same&&any(mode==[2 3 4 8 9 10]), same=plotGrid.fill==fill; end
 if same
    spec=tankInertiaPlotSpec(mode);
    same=plotGrid.branch==branch;
    if same&&spec(3)>0
        same=abs(result.directions(plotGrid.pair,spec(3))-result.directions(pairIndex,spec(3)))<=1e-12;
    end
 end
 if same, refresh([],[]);
 else, evaluateAngles([],[]); end
end
function componentChanged(~,~)
 preferredComponent=get(angleMetric,'Value')-1;
 if any(get(metric,'Value')==[16 19 20]), preferredComponent=preferredComponent+1; end
 refresh([],[]);
end
function updatePlotControls()
 syncView();
 m=get(metric,'Value'); mode=get(axesMode,'Value');
 scalar=~any(m==[9 10 11 16 17 19 20]); hasData=~isempty(result)&&result.completedPairs>0;
 set(axesMode,'Enable',onOff(scalar&&~running));
 set(angleFill,'Enable',onOff(scalar&&any(mode==[2 3 4 8 9 10])&&~running));
 set(angleRun,'Enable',onOff(scalar&&mode>1&&hasData&&~running));
 syncFixedAngles(mode,m,hasData);
 set(exportButton,'Enable',onOff(hasData&&~running));
 names={};
 if hasData&&any(m==[1 2 4 6 7 16 19 20])
    names=arrayfun(@(k)sprintf('S%d',k),result.sensorIDs(:).','UniformOutput',false);
    if any(m==[1 16 19 20]), names=[names,{'Total'}]; end
 elseif hasData&&m==8
    names={'Gx','Gy','Gz'};
 elseif hasData&&m==12
    names={'dGx','dGy','dGz'};
 end
 if any(m==[16 19 20])&&~isempty(names)
    if preferredComponent<1||preferredComponent>numel(names), preferredComponent=numel(names); end
    set(angleMetric,'Value',1,'String',names);
    set(angleMetric,'Value',preferredComponent,'Enable',onOff(~running));
 elseif isempty(names)
    preferredComponent=0;
    set(angleMetric,'Value',1,'String',{'All'},'Enable','off');
 else
    if preferredComponent>numel(names), preferredComponent=0; end
    set(angleMetric,'Value',1,'String',[{'All'},names]);
    set(angleMetric,'Value',preferredComponent+1,'Enable',onOff(~running));
 end
end
function s=onOff(tf)
 if tf, s='on'; else, s='off'; end
end
function evaluateAngles(~,~)
 mode=get(axesMode,'Value');
 if running||isempty(result)||result.completedPairs==0||mode==1, return; end
 fill=0.5;
 if any(mode==[2 3 4 8 9 10])
    fill=str2double(get(angleFill,'String'))/100;
    if ~isreal(fill)||~isfinite(fill)||fill<0||fill>1
        plotGrid=[]; refresh([],[]); return;
    end
 end
 running=true; stopped=false; plotGrid=[]; clearSelection();
 clearPlot(); set(tableView,'Data',cell(0,0),'ColumnName',{});
 title(plotAx,'Calculating plot grid...');
 set([viewMode,detail,exportButton,angleRun,angleFill,angleMetric,runButton,matButton,csvButton,fixedAlpha,fixedBeta,levels,metric,axesMode],'Enable','off');
 set(rangeMode,'Enable','off'); set(ranges,'ColumnEditable',false(1,3)); set(stopButton,'Enable','on');
 cleanup=onCleanup(@finishAngles); %#ok<NASGU>
 timer=tic; last=-Inf;
 try
    plotGrid=tankInertiaPlotGrid(result,mode,selectedPair,fill,branch,@tick);
 catch err
    if ishandle(page)
        refresh([],[]); errordlg(err.message,'Plot');
    end
    return;
 end
 if ishandle(page), refresh([],[]); end
 function keep=tick(done,total)
    keep=ishandle(page)&&~stopped;
    if ~keep, return; end
    elapsed=toc(timer);
    if elapsed-last>=.15
        set(info,'String',sprintf('Plot grid: %d / %d samples',done,total)); drawnow; last=elapsed;
    end
    keep=ishandle(page)&&~stopped;
 end
end
function finishAngles()
 running=false;
 if ~ishandle(page), return; end
 set([runButton,matButton,csvButton,levels,metric],'Enable','on');
 set(rangeMode,'Enable','on'); set(ranges,'ColumnEditable',true(1,3)); set(stopButton,'Enable','off');
 updatePlotControls(); showStatus(); onChanged();
end
function storeRanges()
 if rangeKind==1, cosineRanges=get(ranges,'Data'); else, angleRanges=get(ranges,'Data'); end
end
function renderRanges()
 set(rangeMode,'Value',rangeKind,'Enable',onOff(~running));
 if rangeKind==1
    set(ranges,'Data',cosineRanges,'RowName',{'Ix','Iy','Iz'});
    set(rangeHint,'String','Unit sphere: Ix^2+Iy^2+Iz^2=1');
 else
    set(ranges,'Data',angleRanges,'RowName',{'Roll','Pitch','Yaw'});
    set(rangeHint,'String',{'Degrees (roll / pitch / yaw)','Vertical yaw: no effect on I'});
 end
end
function rangeModeChanged(~,~)
 if running, set(rangeMode,'Value',rangeKind); return; end
 storeRanges(); rangeKind=get(rangeMode,'Value'); renderRanges(); onChanged();
end
function settingsChanged(~,~)
 storeRanges(); onChanged();
end
function tf=isRunning()
 tf=running;
end
function state=captureState()
 if running, error('Stop calibration before saving the project.'); end
 code=get(metric,'Value'); if code==14, code=15; end
 storeRanges();
 state=struct('ranges',cosineRanges,'angleRanges',angleRanges,'rangeMode',rangeKind,'levelsText',get(levels,'String'), ...
    'metric',code,'pair',selectedPair,'result',result,'stale',stale, ...
    'plotAxes',get(axesMode,'Value'),'calibratedRanges',calibrationRanges,'plotBranch',branch,'fixedFillText',get(angleFill,'String'),'plotComponent',preferredComponent);
end
function restoreState(state)
 % Caller validates the complete project before changing live state.
 if running, error('Stop calibration before opening a project.'); end
 result=tankDirectionSnapshot(state.result);
 if ~isempty(result), result=tankReframeCalibration(result,getAxes()); end
 coverage=[]; plotGrid=[]; influence=[]; inverseModel=[]; calibrationRanges=[];
 if isfield(state,'calibratedRanges'), calibrationRanges=state.calibratedRanges; end
 stale=state.stale; stopped=false; clearSelection();
 cosineRanges=defaultRanges; angleRanges=defaultAngleRanges; rangeKind=1;
 if size(state.ranges,1)==3, cosineRanges=state.ranges; end
 if isfield(state,'angleRanges'), angleRanges=state.angleRanges; end
 if isfield(state,'rangeMode'), rangeKind=state.rangeMode; end
 renderRanges();
 set(levels,'String',state.levelsText); branch=-1;
 if isfield(state,'plotBranch'), branch=state.plotBranch; end
 code=state.metric; set(axesMode,'Value',1);
 if code==14, code=8; set(axesMode,'Value',8); elseif code==15, code=14; end
 if size(state.ranges,1)==3&&isfield(state,'plotAxes'), set(axesMode,'Value',state.plotAxes); end
 if any(code==[9 10 11 16 17 19 20]), set(axesMode,'Value',1); end
 if isfield(state,'fixedFillText'), set(angleFill,'String',state.fixedFillText); else, set(angleFill,'String','50'); end
 % The component list is regenerated when a grid exists. Keep its saved
 % index independently until then; clamp against the available components.
 set(angleMetric,'Value',1,'String',{'All'});
 if isfield(state,'plotComponent'), preferredComponent=state.plotComponent; else, preferredComponent=0; end
 set(metric,'Value',code);
 selectedPair=1; set(tableView,'Data',cell(0,0),'ColumnName',{});
 clearPlot(); grid(plotAx,'on');
 set([fixedAlpha,fixedBeta,matButton,csvButton,angleRun],'Enable','off');
 if isempty(result)
    set(info,'String','Set inertia ranges and run. All sensors must be valid.');
 elseif result.completedPairs==0
    showStatus();
 else
    selectedPair=min(state.pair,result.completedPairs);
    set([matButton,csvButton],'Enable','on');
    showStatus(); updatePlot();
 end
 updatePlotControls();
end

function selectRow(~,event)
 if running||isempty(result)||result.completedPairs==0, return; end
 if isempty(event.Indices), clearSelection(); return; end
 c=result.curves(selectedPair); j=event.Indices(1,1);
 m=get(metric,'Value');
 if get(axesMode,'Value')>1
    if isempty(plotGrid)||j>numel(plotGrid.valid)||~plotGrid.valid(j), clearSelection(); return; end
    selectedRow=j;
    set(selectionInfo,'String',sprintf('V=%.6g %s | I=[%+.4g %+.4g %+.4g]',plotGrid.volume(j)*u.volume,u.volumeName,plotGrid.inertia(j,:)));
    if ~stale&&~isempty(showModel), set(showButton,'Enable','on'); end
    return;
 end
 if any(m==[16 17 19 20]), clearSelection(); return; end
 if m==11
    if j<=numel(result.curves), selectedPair=j; set(metric,'Value',10); refresh([],[]); end
    return;
 end
 if m==10
    q=coverage(selectedPair).intervals;
    if j<1||j>size(q,1), return; end
    set(selectionInfo,'String',sprintf('Interval %.7g to %.7g %s; open midpoint',q(j,1)*u.volume,q(j,2)*u.volume,u.volumeName));
 else
    if j<1||j>numel(c.volume), return; end
    chooseSample(j); return;
 end
 selectedRow=j;
 if ~stale&&~isempty(showModel), set(showButton,'Enable','on'); end
end
function chooseSample(j)
 c=result.curves(selectedPair);
 if j<1||j>numel(c.volume), return; end
 selectedRow=j;
 set(selectionInfo,'String',sprintf('Sample %d | V=%.7g %s | h=%.7g %s',j,c.volume(j)*u.volume,u.volumeName,c.h(j)*u.length,u.lengthName));
 if ~stale&&~isempty(showModel), set(showButton,'Enable','on'); end
end
function pickSample(src,~)
 if running||isempty(result)||~strcmp(get(ancestor(page,'figure'),'SelectionType'),'normal'), return; end
 m=get(metric,'Value');
 if any(m==[9 10 11 16 17 19 20])||get(axesMode,'Value')>1, return; end
 c=result.curves(selectedPair);
 point=get(plotAx,'CurrentPoint');
 xx=get(src,'XData'); yy=get(src,'YData');
 xx=xx(:); yy=yy(:);
 % Select nearest plotted sample in normalized axis coordinates, not
 % nearest interpolated point. Ties at duplicate volumes use y distance.
 if numel(xx)~=numel(c.volume)||numel(yy)~=numel(xx), return; end
 xl=xlim(plotAx); yl=ylim(plotAx);
 d=((xx-point(1,1))/max(diff(xl),eps)).^2+((yy-point(1,2))/max(diff(yl),eps)).^2;
 d(~isfinite(d))=Inf; [best,j]=min(d);
 if isfinite(best), chooseSample(j); end
end
function clearSelection()
 selectedRow=[]; set(showButton,'Enable','off'); set(selectionInfo,'String','Select a sample on the plot or in the table.');
end
function openSample(~,~)
 if running||stale||isempty(selectedRow)||isempty(showModel), return; end
 [mesh,xyz,ids]=getSnapshot();
 if ~isequal(mesh.P,result.vertices)||~isequal(mesh.T,result.faces)|| ...
    ~isequal(xyz,result.sensorXYZ)||~isequal(ids,result.sensorIDs)
  invalidate(); return;
 end
 if get(axesMode,'Value')>1
    if isempty(plotGrid)||selectedRow>numel(plotGrid.valid)||~plotGrid.valid(selectedRow), return; end
    j=selectedRow; showModel(plotGrid.alpha(j),plotGrid.beta(j),plotGrid.volume(j)); return;
 end
 c=result.curves(selectedPair);
 if get(metric,'Value')==10
    q=coverage(selectedPair).intervals;
    volume=q(selectedRow,1)+(q(selectedRow,2)-q(selectedRow,1))/2;
 else
    volume=c.volume(selectedRow);
 end
 showModel(c.alphaDeg,c.betaDeg,volume);
end
function invalidate()
 if running || ~isempty(result)
    stale=true; clearSelection();
    if ~running, showStatus(); end
 end
end
function up=getUpDirection()
 B=tankAttitudeFrame(getAxes()); up=B(:,3).';
end
function run(~,~)
 if running, return; end
 try
    storeRanges();
    if rangeKind==1, D=tankInertiaGrid(cosineRanges); bounds=cosineRanges;
    else
        D=tankInertiaAngleGrid(angleRanges,getAxes());
        % Export bounds are the bounding box of the generated unit samples,
        % not independent angular step sizes interpreted as cosines.
        bounds=[min(D,[],1).',max(D,[],1).',ones(3,1)];
    end
    count=str2double(get(levels,'String'));
    [mesh,xyz,ids]=getSnapshot();
    % Validate before replacing a previous result.
    validateattributes(count,{'numeric'},{'real','finite','scalar','integer','>=',2,'<=',2001});
    if isempty(ids), error('Add at least one valid sensor in Model.'); end
    if size(D,1)*(count+2*numel(ids))>200000 || ...
       size(D,1)*(count+2*numel(ids))*numel(ids)>2000000
        error('Too many samples. Reduce ranges or sample count.');
    end
    s=prepareTankSensors(mesh,xyz); bad=find(~[s.valid],1);
    if ~isempty(bad), error('S%d: %s. Fix or delete it before calibration.',ids(bad),s(bad).status); end
 catch err
    errordlg(err.message,'Calibration settings'); return;
 end
 running=true; stopped=false; stale=false; result=[]; coverage=[]; plotGrid=[]; influence=[]; inverseModel=[]; calibrationRanges=bounds; clearSelection();
 set([viewMode,detail,exportButton,runButton,matButton,csvButton,fixedAlpha,fixedBeta,levels,angleRun,angleFill,angleMetric,metric,axesMode],'Enable','off');
 set(rangeMode,'Enable','off'); set(ranges,'ColumnEditable',false(1,3)); set(stopButton,'Enable','on');
 selectedPair=1; syncFixedAngles(1,1,false); set(tableView,'Data',cell(0,0));
 clearPlot();
 cleanup=onCleanup(@finish); %#ok<NASGU>
 timer=tic; lastUpdate=-Inf;
 try
    result=calibrateTankDirections(mesh,xyz,ids,D,count,@tick,getAxes());
 catch err
    if ishandle(info), set(info,'String',['Calibration failed: ' err.message]); end
    fprintf(2,'Calibration failed: %s\n',err.message);
    return;
 end
 if ~ishandle(page), return; end
 [~,selectedPair]=min(sum(bsxfun(@minus,result.directions(1:result.completedPairs,:),-getUpDirection()).^2,2));
 if isempty(selectedPair), selectedPair=1; end
 showStatus();
 clear cleanup
 if ~isempty(result)&&~result.cancelled
    updatePlot();
 elseif get(axesMode,'Value')==1&&~any(get(metric,'Value')==[16 19 20])
    refresh([],[]);
 else
    title(plotAx,'Calibration stopped; select a view to evaluate completed directions.');
 end
 function keep=tick(done,total)
    keep=ishandle(page)&&~stopped;
    if ~keep, return; end
    elapsed=toc(timer);
    if elapsed-lastUpdate>=.15 || done==0
        set(info,'String',sprintf('Progress %.1f%% | %d/%d directions | %.1f s', ...
            100*done/total,floor(done),total,elapsed));
        lastUpdate=elapsed;
        drawnow;
    end
    keep=ishandle(page)&&~stopped;
 end
end
function stop(~,~)
 stopped=true;
end
function finish()
 running=false;
 if ~ishandle(page), return; end
 set([runButton,levels,metric],'Enable','on'); set(rangeMode,'Enable','on'); set(ranges,'ColumnEditable',true(1,3));
 set(stopButton,'Enable','off');
 if ~isempty(result)&&result.completedPairs>0
    set([matButton,csvButton],'Enable','on');
 end
 updatePlotControls(); onChanged();
end
function showStatus()
 if isempty(result), return; end
 if result.cancelled, status='Stopped'; else, status='Complete'; end
 msg=sprintf('%s: %d/%d directions, %d levels, %.2f s.',status, ...
    result.completedPairs,result.totalPairs,result.sampleCount,result.seconds);
 msg=[msg sprintf('\nSnapshot: roll %s, pitch %s.',axisLabel(result.attitudeAxes(1)),axisLabel(result.attitudeAxes(2)))];
 if stale, msg=[msg sprintf('\nTank/sensors changed: showing previous snapshot.')]; end
 set(info,'String',msg);
end
function label=axisLabel(code)
 names='XYZ'; prefix='+'; if code<0, prefix='-'; end
 label=[prefix names(abs(code))];
end
function clearPlot()
 % cla alone preserves children with HandleVisibility='off', including
 % the auxiliary sample markers used by surfaces. They must not survive
 % a change of metric, display units, series, axes or calibration result.
 colorbar(plotAx,'off');
 % Octave errors on legend(ax,'off') before the first plot exists.
 if ~isempty(get(plotAx,'Children')), legend(plotAx,'off'); end
 delete(allchild(plotAx));
 cla(plotAx);
 hold(plotAx,'off');
 axis(plotAx,'normal'); view(plotAx,2);
 set(plotAx,'Units','normalized','Position',[.38 .49 .56 .29], ...
    'XLimMode','auto','YLimMode','auto','ZLimMode','auto','CLimMode','auto', ...
    'XTickMode','auto','YTickMode','auto','ZTickMode','auto', ...
    'XTickLabelMode','auto','YTickLabelMode','auto','ZTickLabelMode','auto');
 xlabel(plotAx,''); ylabel(plotAx,''); zlabel(plotAx,''); title(plotAx,'');
end
function refresh(~,~)
 updatePlotControls();
 if isempty(result)||result.completedPairs==0||~ishandle(page), return; end
 clearSelection();
 c=result.curves(selectedPair); ids=result.sensorIDs; ns=numel(ids);
 clearPlot(); hold(plotAx,'on');
 x=100*c.volume/result.capacity; m=get(metric,'Value');
 if get(axesMode,'Value')>1
    showGrid(m); hold(plotAx,'off'); return;
 end
 if m==17
    showInverse(c); hold(plotAx,'off'); return;
 end
 if any(m==[16 19 20])
    showInfluence(m); hold(plotAx,'off'); return;
 end
 if m==10||m==11
    showCoverage(m); hold(plotAx,'off'); return;
 end
 if m==9
    y=c.massCenter*u.length;
    patch('Parent',plotAx,'Vertices',result.vertices*u.length,'Faces',result.faces, ...
        'FaceColor',[.7 .7 .7],'FaceAlpha',.08,'EdgeColor','none');
    plot3(plotAx,y(:,1),y(:,2),y(:,3),'.-','LineWidth',1.5);
    xlabel(plotAx,['Gx, ' u.lengthName]); ylabel(plotAx,['Gy, ' u.lengthName]); zlabel(plotAx,['Gz, ' u.lengthName]);
    axis(plotAx,'equal'); view(plotAx,3);
 else
    q=c; q.valid=true(size(c.volume)); q.fullCenter=c.massCenter(end,:);
    [z,names,label]=tankCalibrationPlotValues(q,m,ids,unitMode,tankSensorLengths(result));
    drawSeries(x,[],z,names,label,false,@pickSample);
    if m==12||m==13, motion=tankMassCenterMotion(c); end
 end
 if m~=9, xlabel(plotAx,'Tank fill, %'); xlim(plotAx,[0 100]); end
 grid(plotAx,'on');
 if m==1, ylim(plotAx,[0 100]); end
 if m==12||m==13
    title(plotAx,sprintf('I=[%+.4g %+.4g %+.4g] | max sampled shift %.5g %s',c.inertia,motion.maxDistance*u.length,u.lengthName));
 else
    title(plotAx,sprintf('I=[%+.4g %+.4g %+.4g] | roll=%+.4g pitch=%+.4g deg',c.inertia,c.alphaDeg,c.betaDeg));
 end
 hold(plotAx,'off');
 % Display both one-sided limits and label absent sides.
 if m==12||m==13
    columns={['V, ' u.volumeName],'Fill, %',['dGx, ' u.lengthName],['dGy, ' u.lengthName],['dGz, ' u.lengthName],['Distance, ' u.lengthName]};
    data=num2cell([c.volume*u.volume,x,motion.delta*u.length,motion.distance*u.length]);
    for j=find(c.volume==0).', data(j,3:6)=repmat({'N/A: empty'},1,4); end
    set(selectionInfo,'String',sprintf('Sampled spans X/Y/Z: %.4g / %.4g / %.4g %s',motion.span*u.length,u.lengthName));
 else
    [columns,data]=calibrationTableData(c,result.capacity,ids,unitMode);
 end
 if m==1
    columns=[columns,{'Total level, %'}]; data=[data,num2cell(100*sum(c.wetLength,2)/sum(tankSensorLengths(result)))];
 end
 refs=repmat([c.inertia.' c.alphaDeg c.betaDeg],size(data,1),1);
 set(tableView,'ColumnName',[{'Ix','Iy','Iz','Roll ref, deg','Pitch ref, deg'},columns],'Data',[num2cell(refs),data]);
end
function showInverse(c)
 if isempty(inverseModel)||~isequal(inverseModel.n,c.n)
    mesh=prepareTankMesh(result.vertices,result.faces);
    sensors=prepareTankSensors(mesh,result.sensorXYZ);
    inverseModel=tankSumCalibration(mesh,sensors,c.n,c.h);
 end
 q=inverseModel; V=100*q.volume/result.capacity;
 % Separate open branches from event markers. No false line across jumps.
 X=[q.left,q.right,nan(size(q.left))].'; Y=[V(1:end-1),V(2:end),nan(size(q.left))].';
 plot(plotAx,X(:),Y(:),'b-','LineWidth',1.8,'Tag','CalibrationSeries');
 plot(plotAx,q.signal,V,'b.','MarkerSize',9);
 xlabel(plotAx,'Total level, %'); ylabel(plotAx,'Tank fill, %');
 xlim(plotAx,[0 100]); ylim(plotAx,[0 100]); grid(plotAx,'on');
 title(plotAx,sprintf('I=[%+.4g %+.4g %+.4g] | vertical branches = ambiguous',c.inertia));
 T=tankSumSegments(q); A=[T.SignalStart_pct,T.SignalEnd_pct,T.VolumeStart_m3*u.volume,T.VolumeEnd_m3*u.volume];
 set(tableView,'ColumnName',{'Signal start, %','Signal end, %',['V start, ' u.volumeName],['V end, ' u.volumeName],'Start included','End included'}, ...
    'Data',[num2cell(A),num2cell(T.StartIncluded),num2cell(T.EndIncluded)]);
 set(selectionInfo,'String','Open branches; dots are actual event values.');
end
function showInfluence(m)
 if isempty(influence)
    if running, return; end
    set(tableView,'Data',cell(0,0),'ColumnName',{});
    % Cache one common-volume evaluation for all sensors and directions.
    running=true; stopped=false;
    set([viewMode,detail,exportButton,runButton,matButton,csvButton,fixedAlpha,fixedBeta,angleRun,angleFill,angleMetric,axesMode,levels],'Enable','off');
    set(rangeMode,'Enable','off'); set(ranges,'ColumnEditable',false(1,3)); set(stopButton,'Enable','on');
    cleanup=onCleanup(@finishAngles);
    timer=tic; last=-Inf;
    try
        q=tankResponseInfluence(result,selectedPair,@tick);
    catch err
        title(plotAx,err.message,'Interpreter','none'); return;
    end
    if q.cancelled, title(plotAx,'Influence calculation stopped'); return; end
    influence=q;
    clear cleanup
 end
 q=influence; j=preferredComponent; A=q.response(:,:,j); x=100*q.volume/result.capacity;
 [lo,hi]=tankInfluenceBounds(A); nominal=A(:,selectedPair);
 if m==19
    plot(plotAx,x,lo,'b-',x,hi,'r-',x,nominal,'k--','LineWidth',1.5);
    legend(plotAx,{'Minimum','Maximum','Nominal'},'Location','best');
    set(tableView,'ColumnName',{'Fill, %','Minimum, %','Maximum, %','Nominal, %','Valid directions'}, ...
        'Data',[x,lo,hi,nominal,sum(isfinite(A),2)]);
 else
    if m==20, A=bsxfun(@minus,A,nominal); end
    plot(plotAx,x,A,'Color',[.65 .68 .72]); hold(plotAx,'on');
    if m==20, baseline=zeros(size(x)); else, baseline=nominal; end
    plot(plotAx,x,baseline,'k--','LineWidth',2);
    [V,k]=ndgrid(q.volume,1:size(q.directions,1));
    set(tableView,'ColumnName',{'Fill, %','Ix','Iy','Iz','Level / deviation'}, ...
        'Data',[100*V(:)/result.capacity,q.directions(k(:),:),A(:)]);
 end
 xlabel(plotAx,'Tank fill, %'); xlim(plotAx,[0 100]); grid(plotAx,'on');
 if m==20, ylabel(plotAx,'Deviation, percentage points'); else, ylabel(plotAx,'Level, %'); ylim(plotAx,[0 100]); end
 names=get(angleMetric,'String'); title(plotAx,sprintf('%s | %d completed directions',names{j},result.completedPairs));
 set(selectionInfo,'String','Nominal direction is selected above.');
 function keep=tick(done,total)
    keep=ishandle(page)&&~stopped;
    if keep&&toc(timer)-last>=.15
        set(info,'String',sprintf('Influence: %d / %d samples',done,total)); drawnow; last=toc(timer);
    end
    keep=ishandle(page)&&~stopped;
 end
end
function out=workspaceData(scope,format,method)
 if running||isempty(result)||result.completedPairs==0, error('No available calibration.'); end
 m=get(metric,'Value');
 if any(m==[16 19 20])&&isempty(influence), error('Calculate influence first.'); end
 fill=str2double(get(angleFill,'String'))/100;
 if ~isfinite(fill)||fill<0||fill>1
    if strcmp(scope,'Current slice')&&any(get(axesMode,'Value')==[2 3 4 8 9 10]), error('Invalid fixed fill.'); end
    fill=.5;
 end
 opt=struct('pair',selectedPair,'mode',get(axesMode,'Value'),'fill',fill,'branch',branch, ...
    'ranges',calibrationRanges,'method',method,'grid',plotGrid,'influence',influence);
 if strcmp(scope,'Current slice')&&opt.mode>1
    if isempty(plotGrid)||plotGrid.mode~=opt.mode||plotGrid.cancelled
        error('No complete current slice.'); end
 end
 if ~isempty(opt.influence), opt.influence.nominal=selectedPair; end
 out=tankWorkspaceCharacteristic(result,m,preferredComponent,scope,format,opt);
end
function exportWorkspace(~,~)
 if running||isempty(result)||result.completedPairs==0, return; end
 scope=questdlg('Export which domain?','Workspace export','Current slice','Full domain','Full domain');
 if isempty(scope), return; end
 prompt='Export as a MATLAB table or callable function?';
 if exist('OCTAVE_VERSION','builtin'), prompt='Export named columns (struct) or a callable function? Table creates a struct in Octave.'; end
 format=questdlg(prompt,'Workspace export','Table','Function','Table');
 if isempty(format), return; end
 method='Exact';
 if strcmp(format,'Function')
    choices={'Exact geometry','Linear (volume), nearest direction','PCHIP (volume), nearest direction','Nearest direction and sample'};
    [j,ok]=listdlg('PromptString','Function evaluation method (SI volume; no extrapolation)', ...
        'ListString',choices,'SelectionMode','single','InitialValue',1,'Name','Function method','ListSize',[330 110]);
    if ~ok, return; end
    methods={'Exact','Linear','PCHIP','Nearest'}; method=methods{j};
 end
 if stale
    answer=questdlg('Export the previous calibration snapshot?','Stale calibration','Export','Cancel','Cancel');
    if ~strcmp(answer,'Export'), return; end
 end
 defaultName=tankWorkspaceName(get(metric,'Value'),preferredComponent,result.sensorIDs,scope,format);
 answ=inputdlg('Workspace variable name:','Workspace export',1,{defaultName});
 if isempty(answ), return; end
 name=strtrim(answ{1});
 if ~isvarname(name), errordlg('Invalid MATLAB variable name.','Workspace export'); return; end
 if evalin('base',sprintf('exist(''%s'',''var'')',name))
    answer=questdlg(['Replace ' name '?'],'Workspace export','Replace','Cancel','Cancel');
    if ~strcmp(answer,'Replace'), return; end
 end
 try
    value=workspaceData(scope,format,method);
    assignin('base',name,value);
    set(selectionInfo,'String',['Exported: ' name]);
 catch err, errordlg(err.message,'Workspace export'); end
end
function showGrid(m)
 mode=get(axesMode,'Value'); q=plotGrid;
 if isempty(q)||q.mode~=mode
    fill=str2double(get(angleFill,'String'))/100;
    if any(mode==[2 3 4 8 9 10])&&(~isreal(fill)||~isfinite(fill)||fill<0||fill>1)
        title(plotAx,'Enter fixed fill between 0 and 100 percent');
        msg='Invalid fixed fill; enter a value from 0 to 100.';
    else
        title(plotAx,'No plot grid available');
        msg='Change plot settings or press Rebuild plot to retry.';
    end
    set(tableView,'Data',cell(0,0),'ColumnName',{});
    set(selectionInfo,'String',msg); return;
 end
 [z,names,label]=tankCalibrationPlotValues(q,m,result.sensorIDs,unitMode,tankSensorLengths(result));
 X=q.x; Y=q.y; spec=tankInertiaPlotSpec(mode); labels={'Ix','Iy','Iz'};
 if spec(1)==0, X=100*X; xl='Tank fill, %'; else, xl=labels{spec(1)}; end
 yl=''; if spec(2)>0, yl=labels{spec(2)}; end
 fixed=sprintf('%s sign %+d',labels{spec(4)},q.branch);
 if spec(3)>0, fixed=[fixed sprintf(' | %s=%+.6g',labels{spec(3)},result.directions(q.pair,spec(3)))]; end
 if mode<=4||mode>=8, fixed=[fixed sprintf(' | fill %.5g%%',100*q.fill)]; end
 if mode>=8
    drawDirectionSurface(X,Y,z,names,label,q.triangles);
 else
    drawSeries(X,Y,z,names,label,mode>=5,[]);
 end
 if mode>=5, ylabel(plotAx,yl); end
 if m==1
    if mode>=5, zlim(plotAx,[0 100]); else, ylim(plotAx,[0 100]); end
 end
 xlabel(plotAx,xl); grid(plotAx,'on');
 title(plotAx,sprintf('%s | %s',label,fixed),'Interpreter','none');
 % Keep every series in the table regardless of the visibility filter.
 names=reshape(names,1,[]);
 valueColumns=cellfun(@(s)[s ' | ' label],names,'UniformOutput',false);
 columns=[{'Ix','Iy','Iz','Roll ref, deg','Pitch ref, deg',['V, ' u.volumeName],'Fill, %'},valueColumns,{'Status'}];
 data=num2cell([q.inertia,q.alpha(:),q.beta(:),q.volume(:)*u.volume,100*q.volume(:)/q.capacity,z]);
 for j=1:size(z,1)
    for k=1:size(z,2)
        v=z(j,k);
        if isnan(v), data{j,7+k}='N/A';
        elseif isinf(v), if v>0, data{j,7+k}='+Inf (limit)'; else, data{j,7+k}='-Inf (limit)'; end
        end
    end
 end
 set(tableView,'ColumnName',columns,'Data',[data,q.status]);
 set(selectionInfo,'String',sprintf('%d/%d valid samples | select a row to open Model',sum(q.valid(:)),numel(q.valid)));
end
function drawDirectionSurface(X,Y,z,names,label,tri)
 colors=lines(size(z,2)); selected=1:size(z,2);
 if preferredComponent>=1&&preferredComponent<=size(z,2), selected=preferredComponent; end
 handles=cell(1,numel(selected));
 for k=1:numel(selected)
    j=selected(k); v=z(:,j); good=isfinite(v); v(~good)=NaN;
    faces=tri(all(good(tri),2),:);
    if isempty(faces)
        h=plot3(plotAx,X,Y,v,'.','Color',colors(j,:),'DisplayName',names{j},'Tag','CalibrationSeries');
    else
        h=trisurf(faces,X,Y,v,'Parent',plotAx,'FaceColor',colors(j,:),'FaceAlpha',.55, ...
            'EdgeColor',colors(j,:),'EdgeAlpha',.35,'DisplayName',names{j},'Tag','CalibrationSeries');
        plot3(plotAx,X(good),Y(good),v(good),'.','Color',colors(j,:),'HandleVisibility','off','Tag','CalibrationSampleMarkers');
    end
    handles{k}=h;
 end
 if size(z,2)>1, legend(plotAx,[handles{:}],reshape(names(selected),1,[]),'Location','best'); end
 zlabel(plotAx,label); view(plotAx,3);
end
function drawSeries(X,Y,z,names,label,isSurface,onPick)
 % Common series selection and rendering for every scalar plot axis mode.
 % Colors identify sensor/component, not magnitude. A fixed color per
 % original column also survives filtering to a single series.
 n=size(z,2); colors=lines(n); selected=1:n;
 if preferredComponent>=1&&preferredComponent<=n, selected=preferredComponent; end
 if n==1, selected=1; end
 handles=cell(1,numel(selected));
 for k=1:numel(selected)
    j=selected(k); v=z(:,j); v(~isfinite(v))=NaN; color=colors(j,:);
    if isSurface
        Z=reshape(v,size(X)); good=isfinite(Z);
        if size(X,1)>1&&size(X,2)>1
            h=surf(plotAx,X,Y,Z,'FaceColor',color,'FaceAlpha',.55, ...
                'EdgeColor',color,'EdgeAlpha',.35,'DisplayName',names{j},'Tag','CalibrationSeries');
            % Retain isolated samples and missing-neighbour boundaries.
            if any(good(:))
                plot3(plotAx,X(good),Y(good),Z(good),'.','Color',color, ...
                    'HandleVisibility','off','MarkerSize',8,'Tag','CalibrationSampleMarkers');
            end
        else
            h=plot3(plotAx,X(:),Y(:),Z(:),'.-','Color',color, ...
                'DisplayName',names{j},'Tag','CalibrationSeries');
        end
    else
        h=plot(plotAx,X(:),v,'.-','Color',color,'LineWidth',1.5, ...
            'DisplayName',names{j},'Tag','CalibrationSeries');
        if ~isempty(onPick), set(h,'ButtonDownFcn',onPick); end
    end
    handles{k}=h;
 end
 if isSurface, zlabel(plotAx,label); view(plotAx,3);
 else, ylabel(plotAx,label); view(plotAx,2); end
 if n>1&&~isempty(handles)
    legend(plotAx,[handles{:}],reshape(names(selected),1,[]),'Location','best');
 end
end
function showCoverage(m)
 if isempty(coverage), coverage=tankCalibrationCoverage(result); end
 if m==10
    q=coverage(selectedPair); rows=q.intervals;
    edges=100*[rows(:,1);rows(end,2)]/result.capacity;
    stairs(plotAx,edges,[rows(:,3);rows(end,3)],'LineWidth',1.8);
    blind=rows(rows(:,3)==0,1:2);
    if ~isempty(blind)
        xx=[100*blind(:,1)/result.capacity,100*blind(:,2)/result.capacity,nan(size(blind,1),1)].';
        yy=[zeros(size(blind)),nan(size(blind,1),1)].';
        plot(plotAx,xx(:),yy(:),'r-','LineWidth',4);
    end
    xlabel(plotAx,'Tank fill, %'); ylabel(plotAx,'Responsive sensors');
    xlim(plotAx,[0 100]); ylim(plotAx,[-.2 max(1,numel(result.sensorIDs))+.2]);
    title(plotAx,sprintf('Blind %.2f%% | largest %.6g %s',q.blindPercent,q.largestBlindVolume*u.volume,u.volumeName));
    set(tableView,'ColumnName',{['V start, ' u.volumeName],['V end, ' u.volumeName],'Start, %','End, %','Responsive'}, ...
        'Data',[rows(:,1:2)*u.volume,100*rows(:,1:2)/result.capacity,rows(:,3)]);
    set(selectionInfo,'String','Select interval to show its midpoint in Model.');
 else
    D=result.directions(1:result.completedPairs,:); a=[coverage.alphaDeg].'; b=[coverage.betaDeg].'; p=[coverage.blindPercent].';
    scatter3(plotAx,D(:,1),D(:,2),D(:,3),65,p,'filled'); colormap(plotAx,parula(64)); caxis(plotAx,[0 100]); colorbar(plotAx);
    xlabel(plotAx,'Ix'); ylabel(plotAx,'Iy'); zlabel(plotAx,'Iz'); axis(plotAx,'equal'); view(plotAx,3);
    title(plotAx,'Blind fraction, % (completed directions)');
    set(tableView,'ColumnName',{'Ix','Iy','Iz','Roll ref, deg','Pitch ref, deg','Blind, %',['Blind, ' u.volumeName],['Largest blind, ' u.volumeName]}, ...
        'Data',[D,a,b,p,[coverage.blindVolume].'*u.volume,[coverage.largestBlindVolume].'*u.volume]);
    set(selectionInfo,'String','Select a direction row to open its intervals.');
 end
 grid(plotAx,'on');
end
function saveMat(~,~)
 if running||isempty(result)||result.completedPairs==0, return; end
 [name,folder]=uiputfile('*.mat','Save calibration snapshot','calibration.mat');
 if isequal(name,0), return; end
 try
    calibration=result; save(fullfile(folder,name),'calibration','-v7');
 catch err
    errordlg(err.message,'Export MAT');
 end
end
function saveCsv(~,~)
 if running||isempty(result)||result.completedPairs==0, return; end
 [name,folder]=uiputfile('*.csv','Save calibration readings','calibration.csv');
 if isequal(name,0), return; end
 try
    exportTankCalibrationCSV(result,fullfile(folder,name));
 catch err
    errordlg(err.message,'Export CSV');
 end
end
end

