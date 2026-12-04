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
for tag={'CalibrationPlotAxes','CalibrationMetric','CalibrationComponent','CalibrationFixedAlpha','CalibrationFixedBeta','CalibrationFixedFill','CalibrationBuildPlot'}
    assert(get(findall(page,'Tag',tag{1}),'Parent')==settings);
end
for k=1:6
    set(modes,'Value',k); cb=get(modes,'Callback'); cb(modes,[]);
    if k>1, assert(strcmp(get(build,'Enable'),'on')); end
    % The axes callback alone must calculate and display the grid.
    assert(~io.isRunning());
    assert(~isempty(get(table,'Data')));
    assert(numel(findall(ax,'Tag','CalibrationSeries'))==2);
    if k>=4, assert(numel(findall(ax,'Tag','CalibrationSampleMarkers'))==2); end
    if k>=4, assert(numel(findall(ax,'Type','surface'))==2);
    else, assert(isempty(findall(ax,'Type','surface'))); end
    options=get(series,'String'); assert(isequal(options(:),{'All';'S1';'S2'}));
    before=get(table,'Data');
    set(series,'Value',3); cb=get(series,'Callback'); cb(series,[]);
    plotted=findall(ax,'Tag','CalibrationSeries');
    assert(numel(plotted)==1&&strcmp(get(plotted,'DisplayName'),'S2'));
    if k>=4, assert(numel(findall(ax,'Tag','CalibrationSampleMarkers'))==1); end
    assert(isequaln(before,get(table,'Data')));
    set(series,'Value',1); cb(series,[]);
    assert(numel(findall(ax,'Tag','CalibrationSeries'))==2);
end
% Changing percent to metres must remove hidden percent markers and
% release the fixed [0 100] limit. Each marker must lie on its own surface.
assert(isequal(zlim(ax),[0 100]));
for cycle=1:3
    set(metric,'Value',2); cb=get(metric,'Callback'); cb(metric,[]);
    assert(strcmp(get(ax,'ZLimMode'),'auto')&&max(zlim(ax))<2);
    surfaces=findall(ax,'Tag','CalibrationSeries');
    markers=findall(ax,'Tag','CalibrationSampleMarkers');
    assert(numel(surfaces)==2&&numel(markers)==2);
    for j=1:numel(surfaces)
        z=get(surfaces(j),'ZData'); good=isfinite(z);
        color=get(surfaces(j),'FaceColor');
        matching=markers(arrayfun(@(h)isequal(get(h,'Color'),color),markers));
        assert(numel(matching)==1);
        points=get(matching,'ZData'); assert(isequal(points(:),z(good)));
    end
    set(metric,'Value',1); cb=get(metric,'Callback'); cb(metric,[]);
    assert(isequal(zlim(ax),[0 100]));
end
% Unit changes must remove previous SI markers as well.
set(metric,'Value',2); cb=get(metric,'Callback'); cb(metric,[]);
io.setUnits(4);
assert(min(zlim(ax))>=-100&&max(zlim(ax))>100);
assert(numel(findall(ax,'Tag','CalibrationSampleMarkers'))==2);
io.setUnits(1);
assert(max(zlim(ax))<2);
% Change only the characteristic without rebuilding the grid.
set(metric,'Value',14); cb=get(metric,'Callback'); cb(metric,[]);
assert(~isempty(findall(ax,'Type','surface')));
saved=io.capture(); assert(saved.metric==15&&saved.plotAxes==6&&saved.plotComponent==0);
% Mirror area is a scalar field available in every axis mode. No rebuild
% button may be needed after changing axes, fill or the fixed angle.
fill=findall(page,'Tag','CalibrationFixedFill');
alpha=findall(page,'Tag','CalibrationFixedAlpha'); beta=findall(page,'Tag','CalibrationFixedBeta');
for k=1:6
    set(modes,'Value',k); cb=get(modes,'Callback'); cb(modes,[]);
    plotted=findall(ax,'Tag','CalibrationSeries');
    assert(numel(plotted)==1&&~isempty(get(table,'Data')));
    if k>=4, assert(strcmp(get(plotted,'Type'),'surface'));
    else, assert(strcmp(get(plotted,'Type'),'line')); end
    if any(k==[2 3 6])
        set(fill,'String','35'); cb=get(fill,'Callback'); cb(fill,[]);
        d=get(table,'Data'); assert(all(abs(cell2mat(d(:,4))-35)<1e-10));
        assert(all(isfinite(cell2mat(d(:,5))))&&all(strcmp(d(:,end),'OK')));
        set(fill,'String','0'); cb(fill,[]);
        d=get(table,'Data'); assert(all(cell2mat(d(:,4))==0)&&all(cell2mat(d(:,5))==0));
        set(fill,'String','50'); cb(fill,[]);
    end
    if any(k==[2 4])
        assert(strcmp(get(alpha,'Enable'),'off')&&strcmp(get(beta,'Enable'),'on'));
        fixed=2; angle=beta;
    elseif any(k==[3 5])
        assert(strcmp(get(alpha,'Enable'),'on')&&strcmp(get(beta,'Enable'),'off'));
        fixed=1; angle=alpha;
    elseif k==1
        assert(strcmp(get(alpha,'Enable'),'on')&&strcmp(get(beta,'Enable'),'on'));
        set(alpha,'Value',3); cb=get(alpha,'Callback'); cb(alpha,[]);
        set(beta,'Value',1); cb=get(beta,'Callback'); cb(beta,[]);
        st=io.capture(); c=r.curves(st.pair);
        assert(c.alphaDeg==10&&c.betaDeg==-10);
        set(alpha,'Value',2); cb=get(alpha,'Callback'); cb(alpha,[]);
        set(beta,'Value',2); cb=get(beta,'Callback'); cb(beta,[]);
        continue;
    else
        assert(strcmp(get(alpha,'Enable'),'off')&&strcmp(get(beta,'Enable'),'off'));
        continue;
    end
    assert(isequal(get(angle,'UserData'),[-10 0 10]));
    for j=[1 3 2]
        set(angle,'Value',j); cb=get(angle,'Callback'); cb(angle,[]);
        d=get(table,'Data'); expected=-10+(j-1)*10;
        assert(all(cell2mat(d(:,fixed))==expected));
    end
end
% Invalid draft fill must not display a previous surface as new data.
set(fill,'String','101'); cb=get(fill,'Callback'); cb(fill,[]);
assert(isempty(findall(ax,'Tag','CalibrationSeries'))&&isempty(get(table,'Data')));
set(fill,'String','50'); cb(fill,[]);
assert(numel(findall(ax,'Tag','CalibrationSeries'))==1);
% Loading a project with an angular view rebuilds that plot automatically.
io.restore(saved); assert(~isempty(findall(ax,'Type','surface')));
% Partial calibration: beta choices for V-alpha must include all completed
% beta values, even if they are missing at the previously selected alpha.
partial=saved; partial.plotAxes=4; partial.pair=4;
partial.result.curves=partial.result.curves(1:4);
partial.result.completedPairs=4; partial.result.cancelled=true;
io.restore(partial);
assert(strcmp(get(beta,'Enable'),'on')&&isequal(get(beta,'UserData'),[-10 0 10]));
set(beta,'Value',3); cb=get(beta,'Callback'); cb(beta,[]);
d=get(table,'Data'); assert(all(cell2mat(d(:,2))==10));
assert(any(strcmp(d(:,end),'Angle not calibrated')));
io.restore(saved);
% Legacy angular metric still restores as a two-angle plot.
state.metric=14; io.restore(state); assert(get(modes,'Value')==6&&get(metric,'Value')==8);
assert(~isempty(findall(ax,'Type','surface')));
pos=get(ax,'Position'); tb=get(table,'Position'); assert(pos(2)>tb(2)+tb(4)+.1);
disp('Calibration plot panel smoke test passed.');
function [m,x,i]=snapshot
 m=mesh; x=xyz; i=ids;
end
end
