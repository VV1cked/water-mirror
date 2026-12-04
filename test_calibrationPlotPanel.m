function test_calibrationPlotPanel
% Exercise the actual plot controls and surface renderer without a desktop.
fig=figure('Visible','off'); cleanup=onCleanup(@()delete(fig)); %#ok<NASGU>
tabs=uitabgroup('Parent',fig); page=uitab('Parent',tabs);
mesh=steppedTankMesh; xyz=[.5 .4 .1 .5 .4 .8;1 .4 .1 1 .4 .8]; ids=[1;2];
r=calibrateTank(mesh,xyz,ids,[-10 0 10],[-10 0 10],5);
[~,io]=createCalibrationPanel(page,@snapshot,[],@()[]);
state=struct('ranges',[-10 10 10;-10 10 10],'levelsText','5','metric',1, ...
    'pair',5,'result',r,'stale',false);
io.restore(state);
modes=findall(page,'Tag','CalibrationPlotAxes'); ax=findall(page,'Tag','CalibrationAxes');
build=findall(page,'Tag','CalibrationBuildPlot'); table=findall(page,'Tag','CalibrationResults');
metric=findall(page,'Tag','CalibrationMetric');
assert(numel(get(modes,'String'))==6);
series=findall(page,'Tag','CalibrationComponent');
settings=findall(page,'Tag','CalibrationPlotSettings');
for tag={'CalibrationPlotAxes','CalibrationMetric','CalibrationComponent','CalibrationFixedAngles','CalibrationFixedFill','CalibrationBuildPlot'}
    assert(get(findall(page,'Tag',tag{1}),'Parent')==settings);
end
for k=1:6
    set(modes,'Value',k); cb=get(modes,'Callback'); cb(modes,[]);
    if k>1
        assert(strcmp(get(build,'Enable'),'on'));
        cb=get(build,'Callback'); cb(build,[]);
    end
    assert(~io.isRunning());
    assert(~isempty(get(table,'Data')));
    assert(numel(findall(ax,'Tag','CalibrationSeries'))==2);
    if k>=4, assert(numel(findall(ax,'Type','surface'))==2);
    else, assert(isempty(findall(ax,'Type','surface'))); end
    options=get(series,'String'); assert(isequal(options(:),{'All';'S1';'S2'}));
    before=get(table,'Data');
    set(series,'Value',3); cb=get(series,'Callback'); cb(series,[]);
    plotted=findall(ax,'Tag','CalibrationSeries');
    assert(numel(plotted)==1&&strcmp(get(plotted,'DisplayName'),'S2'));
    assert(isequaln(before,get(table,'Data')));
    set(series,'Value',1); cb(series,[]);
    assert(numel(findall(ax,'Tag','CalibrationSeries'))==2);
end
% Change only the characteristic without rebuilding the grid.
set(metric,'Value',14); cb=get(metric,'Callback'); cb(metric,[]);
assert(~isempty(findall(ax,'Type','surface')));
saved=io.capture(); assert(saved.metric==15&&saved.plotAxes==6&&saved.plotComponent==0);
% Legacy angular metric still restores as a two-angle plot.
state.metric=14; io.restore(state); assert(get(modes,'Value')==6&&get(metric,'Value')==8);
pos=get(ax,'Position'); tb=get(table,'Position'); assert(pos(2)>tb(2)+tb(4)+.1);
disp('Calibration plot panel smoke test passed.');
function [m,x,i]=snapshot
 m=mesh; x=xyz; i=ids;
end
end
