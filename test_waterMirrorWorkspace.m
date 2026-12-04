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
disp('Workspace switching smoke test passed.');
end
