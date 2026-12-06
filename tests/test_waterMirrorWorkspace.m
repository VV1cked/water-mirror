function test_waterMirrorWorkspace
% Graphics smoke test: workspace switching preserves one model axes.
old=get(0,'DefaultFigureVisible');
cleanup=onCleanup(@()set(0,'DefaultFigureVisible',old)); %#ok<NASGU>
set(0,'DefaultFigureVisible','off');
checkSingleLineTable();
f=run_water_mirror;
closeFigure=onCleanup(@()delete(f)); %#ok<NASGU>
tabs=findall(f,'Tag','WaterMirrorWorkspace');
model=findall(f,'Tag','ModelPage');
cal=findall(f,'Tag','CalibrationPage');
diag=findall(f,'Tag','DiagnosticsPage');
workspace=findall(f,'Tag','SharedModelWorkspace');
ax=findall(f,'Tag','TankAxes');
assert(numel(ax)==1 && get(workspace,'Parent')==model);
assert(numel(findall(tabs,'-regexp','Tag','^(ModelPage|CalibrationPage|DiagnosticsPage)$'))==3 && isempty(findall(f,'Tag','SensorsPage')));
plotModes=findall(f,'Tag','CalibrationPlotAxes'); plotArea=findall(f,'Tag','CalibrationAxes');
assert(numel(get(plotModes,'String'))==10);
pos=get(plotArea,'Position'); assert(pos(2)>=.49);
assert(tankWorkspaceTab(tabs)==model);
if exist('OCTAVE_VERSION','builtin')
    selector=findall(tabs,'Tag','WaterMirrorWorkspaceSelector');
    set(selector,'Value',2); cb=get(selector,'Callback'); cb(selector,[]);
    assert(tankWorkspaceTab(tabs)==cal);
    assert(strcmp(get(cal,'Visible'),'on')&&strcmp(get(model,'Visible'),'off'));
    tankWorkspaceTab(tabs,model);
end
roll=findall(f,'Tag','RollAngle'); pitch=findall(f,'Tag','PitchAngle');
assert(get(roll,'Min')==-180&&get(roll,'Max')==180);
assert(get(pitch,'Min')==-180&&get(pitch,'Max')==180);
assert(~isempty(strfind(get(findall(f,'Tag','AttitudeAxesMenu'),'Label'),'+X, +Y')));
coords=findall(f,'Tag','SensorCoordinates');
readings=findall(f,'Tag','SensorReadings');
assert(numel(coords)==1 && numel(readings)==1);
assert(get(get(coords,'Parent'),'Parent')==model && get(get(readings,'Parent'),'Parent')==model);
assert(isequal(get(workspace,'Position'),[.01 .02 .44 .96]));
for j=1:3
    for target=[cal diag model]
        tankWorkspaceTab(tabs,target);
        assert(numel(findall(f,'Tag','TankAxes'))==1);
        assert(get(ax,'Parent')==workspace && get(workspace,'Parent')==model);
    end
end
% Synchronize table and explicit selection list without changing project data.
tankWorkspaceTab(tabs,model);
selector=findall(f,'Tag','SensorSelector'); table=findall(f,'Tag','SensorCoordinates');
group=findall(f,'Tag','TankSensorGraphics');
if exist('OCTAVE_VERSION','builtin')
    overlay=findall(f,'Tag','TankSensorOverlay');
    assert(numel(overlay)==1&&get(group,'Parent')==overlay);
    assert(get(overlay,'Parent')==workspace&&get(f,'CurrentAxes')~=overlay);
end
before=get(table,'Data'); titleBefore=get(f,'Name');
assert(size(before,1)>0);
set(selector,'Value',2); cb=get(selector,'Callback'); cb(selector,[]);
rows=get(table,'RowName'); assert(strcmp(rows{1},'>'));
assert(isequaln(before,get(table,'Data')) && strcmp(titleBefore,get(f,'Name')));
objects=allchild(group);
assert(any(cellfun(@(x)isequal(x,before{1,1}),get(objects,'UserData'))));
if size(before,1)>1
    cb=get(table,'CellSelectionCallback'); cb(table,struct('Indices',[2 1]));
    assert(get(selector,'Value')==3);
    rows=get(table,'RowName'); assert(strcmp(rows{2},'>') && ~strcmp(rows{1},'>'));
end
set(selector,'Value',1); cb=get(selector,'Callback'); cb(selector,[]);
assert(~any(strcmp(get(table,'RowName'),'>')));
assert(isequaln(before,get(table,'Data')) && strcmp(titleBefore,get(f,'Name')));
% Units switch only affects display, and switching back restores SI.
edit=findall(f,'Tag','VolumeInput'); baseVolume=str2double(get(edit,'String'));
mm=findall(f,'Tag','DisplayUnits4'); cb=get(mm,'Callback'); cb(mm,[]);
scaled=get(table,'Data');
assert(max(max(abs(cell2mat(scaled(:,2:7))-1000*cell2mat(before(:,2:7)))))<1e-10);
assert(abs(str2double(get(edit,'String'))-1000*baseVolume)<1e-9);
assert(strcmp(titleBefore,get(f,'Name')));
si=findall(f,'Tag','DisplayUnits1'); cb=get(si,'Callback'); cb(si,[]);
assert(isequaln(before,get(table,'Data')));
assert(str2double(get(edit,'String'))==baseVolume);
% Both historic workspace codes still open the combined Model.
m=steppedTankMesh;
settings=struct('ranges',[0 0 1;0 0 1],'levelsText','5','metric',1, ...
    'pair',1,'result',[],'stale',false);
project=struct('format','water-mirror-project','version',1,'vertices',m.P, ...
    'faces',m.T,'sensorXYZ',zeros(0,6),'sensorIDs',zeros(0,1),'nextSensorID',1, ...
    'anglesDeg',[240;-135],'attitudeAxes',[-2;3],'volume',0,'solver',3,'driftHistory',0,'showSensors',1, ...
    'history',2,'selectedTab',2,'viewAngles',[30 20],'displayUnits',1,'calibration',settings);
name=[tempname '.mat']; fileCleanup=onCleanup(@()delete(name)); %#ok<NASGU>
for code=[2 4]
    project.selectedTab=code; saveTankProject(name,project);
    loaded=run_water_mirror(name);
    loadedCleanup=onCleanup(@()delete(loaded));
    loadedTabs=findall(loaded,'Tag','WaterMirrorWorkspace');
    assert(tankWorkspaceTab(loadedTabs)==findall(loaded,'Tag','ModelPage'));
    assert(numel(findall(loadedTabs,'-regexp','Tag','^(ModelPage|CalibrationPage|DiagnosticsPage)$'))==3);
    assert(get(findall(loaded,'Tag','RollAngle'),'Value')==240);
    assert(get(findall(loaded,'Tag','PitchAngle'),'Value')==-135);
    assert(~isempty(strfind(get(findall(loaded,'Tag','AttitudeAxesMenu'),'Label'),'-Y, +Z')));
    clear loadedCleanup
end
disp('Workspace, selection and display units smoke test passed.');
end

function checkSingleLineTable()
f=figure('Visible','off'); cleanup=onCleanup(@()delete(f)); %#ok<NASGU>
value=-1.234567890123456e-120;
textValue=['A long value with spaces ' repmat('1234567890',1,5)];
source={value,textValue;pi,sprintf('line one\nline two')};
t=tankTable(f,'Data',source,'ColumnWidth',{40 80}, ...
    'ColumnEditable',[true false]);
data=get(t,'Data');
assert(data{1,1}==value&&data{2,1}==pi);
assert(isequaln(data,source));
assert(isequal(get(t,'ColumnFormat'),{'long g',[]}));
assert(isequal(get(t,'ColumnWidth'),{40 80}));
callback=get(t,'CellSelectionCallback');
callback(t,struct('Indices',[1 1]));
assert(str2double(getappdata(t,'SingleLineTableSelectedValue'))==value);
callback(t,struct('Indices',[1 2]));
assert(strcmp(getappdata(t,'SingleLineTableSelectedValue'),textValue));
% Resize the actual Qt header, as a mouse drag does. No Data assignment or
% refresh is allowed between narrow and wide: native painting must reveal it.
if exist('OCTAVE_VERSION','builtin')
    token=getappdata(t,'SingleLineTableQtToken'); assert(~isempty(token));
    narrow=water_mirror_qt_table(token);
    assert(narrow.found&&~narrow.wordWrap);
    assert(strcmp(narrow.text{2},textValue));
    assert(numel(narrow.visibleText{2})<numel(textValue));
    wide=water_mirror_qt_table(token,2,1600);
    assert(strcmp(wide.visibleText{2},textValue));
    assert(isequaln(get(t,'Data'),source));
    again=water_mirror_qt_table(token,2,80);
    assert(strcmp(again.visibleText{2},narrow.visibleText{2}));
    % Numeric precision becomes visible on expansion too, not just text.
    full=water_mirror_qt_table(token,1,500);
    assert(strcmp(full.visibleText{1},full.text{1}));
    assert(numel(full.text{1})>12&&~full.wordWrap);
end
% Numeric settings remain numeric, including after an edit or data refresh.
numbers=[pi value;1/3 1e150]; set(t,'Data',numbers);
assert(isequal(get(t,'Data'),numbers));
numbers(1,1)=sqrt(2); set(t,'Data',numbers);
assert(isequal(get(t,'Data'),numbers));
if exist('OCTAVE_VERSION','builtin')
    drawnow;
    state=water_mirror_qt_table(token);
    assert(state.found&&~state.wordWrap);
end
% Pure text and mixed numeric/limit columns must use automatic per-cell types.
annotated={1,'valid','+Inf (limit)';2,'incomplete',.25};
set(t,'Data',annotated);
assert(isequal(get(t,'ColumnFormat'),{'long g',[],[]}));
assert(isequal(get(t,'Data'),annotated));
if exist('OCTAVE_VERSION','builtin')
    drawnow; state=water_mirror_qt_table(token);
    assert(strcmp(state.text{2},'valid')&&strcmp(state.text{3},'+Inf (limit)'));
end
end
