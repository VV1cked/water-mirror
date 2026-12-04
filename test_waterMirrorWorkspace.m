function test_waterMirrorWorkspace
% Graphics smoke test: workspace switching preserves one model axes.
old=get(0,'DefaultFigureVisible');
cleanup=onCleanup(@()set(0,'DefaultFigureVisible',old)); %#ok<NASGU>
set(0,'DefaultFigureVisible','off');
f=demo_waterMirror;
closeFigure=onCleanup(@()delete(f)); %#ok<NASGU>
tabs=findall(f,'Tag','WaterMirrorWorkspace');
model=findall(f,'Tag','ModelPage');
sensors=findall(f,'Tag','SensorsPage');
cal=findall(f,'Tag','CalibrationPage');
diag=findall(f,'Tag','DiagnosticsPage');
workspace=findall(f,'Tag','SharedModelWorkspace');
ax=findall(f,'Tag','TankAxes');
assert(numel(ax)==1 && get(workspace,'Parent')==model);
callback=get(tabs,'SelectionChangedFcn');
for j=1:3
    for target=[sensors cal diag model]
        set(tabs,'SelectedTab',target); callback(tabs,[]);
        assert(numel(findall(f,'Tag','TankAxes'))==1);
        assert(get(ax,'Parent')==workspace);
        if target==model||target==sensors
            assert(get(workspace,'Parent')==target && strcmp(get(workspace,'Visible'),'on'));
        else
            assert(strcmp(get(workspace,'Visible'),'off'));
        end
    end
end
% Synchronize table and explicit selection list without changing project data.
set(tabs,'SelectedTab',sensors); callback(tabs,[]);
selector=findall(f,'Tag','SensorSelector'); table=findall(f,'Tag','SensorCoordinates');
group=findall(f,'Tag','TankSensorGraphics');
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
disp('Workspace, selection and display units smoke test passed.');
end
