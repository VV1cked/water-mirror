function test_calibrationPlotPanel
% Exercise the direction-based controls, all ten modes and reference frames.
fig=figure('Visible','off'); cleanup=onCleanup(@()delete(fig)); %#ok<NASGU>
[~,pages]=tankWorkspacePages(fig,{'Calibration'},{'CalibrationPage'}); page=pages(1);
P=[0 0 0;1 0 0;1 1 0;0 1 0;0 0 1;1 0 1;1 1 1;0 1 1];
F=[1 4 3 2;5 6 7 8;1 2 6 5;2 3 7 6;3 4 8 7;4 1 5 8];
mesh=prepareTankMesh(P,[F(:,[1 2 3]);F(:,[1 3 4])]);
xyz=[.4 .5 .1 .4 .5 .9;.6 .5 .1 .6 .5 .9]; ids=[1;2];
ranges=[-1 1 1;-1 1 1;-1 1 1];
r=calibrateTankDirections(mesh,xyz,ids,tankInertiaGrid(ranges),5);
[~,pair]=min(sum(bsxfun(@minus,r.directions,[0 0 -1]).^2,2));
axes=[1;2];
[~,io]=createCalibrationPanel(page,@snapshot,[],@()[],@currentAxes);
state=struct('ranges',ranges,'levelsText','5','metric',1,'pair',pair,'result',r,'stale',false);
io.restore(state);
modes=findall(page,'Tag','CalibrationPlotAxes'); ax=findall(page,'Tag','CalibrationAxes');
table=findall(page,'Tag','CalibrationResults'); metric=findall(page,'Tag','CalibrationMetric');
series=findall(page,'Tag','CalibrationComponent'); fill=findall(page,'Tag','CalibrationFixedFill');
branch=findall(page,'Tag','CalibrationDirectionBranch'); fixed=findall(page,'Tag','CalibrationFixedDirection');
assert(numel(get(modes,'String'))==10);
labels=get(fixed,'String');
assert(~isempty(strfind(labels{pair},'R'))&&~isempty(strfind(labels{pair},'('))); %#ok<STREMP>
rangeMode=findall(page,'Tag','CalibrationRangeMode');
rangeTable=findall(page,'Tag','CalibrationDirectionRanges');
set(rangeMode,'Value',2); cb=get(rangeMode,'Callback'); cb(rangeMode,[]);
ar=[-15 15 15;-10 10 10;0 90 30];
set(rangeTable,'Data',ar);
saved=io.capture(); assert(saved.rangeMode==2&&isequal(saved.angleRanges,ar)&&isequal(saved.ranges,ranges));
set(rangeMode,'Value',1); cb(rangeMode,[]);
assert(isequal(get(rangeTable,'Data'),ranges));
io.restore(saved); assert(get(rangeMode,'Value')==2&&isequal(get(rangeTable,'Data'),ar));
set(rangeMode,'Value',1); cb(rangeMode,[]);
for k=1:10
 set(modes,'Value',k); cb=get(modes,'Callback'); cb(modes,[]);
 assert(~io.isRunning()&&~isempty(get(table,'Data')));
 assert(numel(findall(ax,'Tag','CalibrationSeries'))==3);
 before=get(table,'Data'); set(series,'Value',3); cb=get(series,'Callback'); cb(series,[]);
 plotted=findall(ax,'Tag','CalibrationSeries'); assert(numel(plotted)==1&&strcmp(get(plotted,'DisplayName'),'S2'));
 assert(isequaln(before,get(table,'Data')));
 set(series,'Value',1); cb(series,[]);
 if k>1
    assert(strcmp(get(branch,'Enable'),'on'));
    if k<=7, assert(strcmp(get(fixed,'Enable'),'on')); else, assert(strcmp(get(fixed,'Enable'),'off')); end
    b=get(branch,'UserData'); set(branch,'Value',numel(b)); cb=get(branch,'Callback'); cb(branch,[]);
    data=get(table,'Data'); spec=tankInertiaPlotSpec(k);
    assert(all(b(end)*cell2mat(data(:,spec(4)))>=-1e-12));
    if k<=4||k>=8
       set(fill,'String','35'); cb=get(fill,'Callback'); cb(fill,[]);
       data=get(table,'Data'); assert(all(abs(cell2mat(data(:,7))-35)<1e-10));
    end
 end
end
% All direction-axis modes also support scalar mirror area.
set(metric,'Value',14); cb=get(metric,'Callback'); cb(metric,[]);
assert(numel(findall(ax,'Tag','CalibrationSeries'))==1);
for k=1:10
 set(modes,'Value',k); cb=get(modes,'Callback'); cb(modes,[]);
 assert(numel(findall(ax,'Tag','CalibrationSeries'))==1&&~isempty(get(table,'Data')));
end
set(fill,'String','101'); cb=get(fill,'Callback'); cb(fill,[]);
assert(isempty(findall(ax,'Tag','CalibrationSeries')));
set(fill,'String','50'); cb=get(fill,'Callback'); cb(fill,[]);
assert(numel(findall(ax,'Tag','CalibrationSeries'))==1);
before=io.capture(); axes=[-2;3]; io.setAxes(axes); after=io.capture();
assert(~after.stale&&isequal(before.result.directions,after.result.directions));
assert(isequaln(before.result.curves(1).wetLength,after.result.curves(1).wetLength));
assert(isequal(after.result.attitudeAxes,axes));
set(metric,'Value',1); cb=get(metric,'Callback'); cb(metric,[]);
T=io.workspace('Full domain','Table','Exact');
assert((isstruct(T)||istable(T))&&numel(T.V_m3)==r.sampleCount);
f=io.workspace('Full domain','Function','Exact');
y=f(.5,0,0,-1); assert(numel(y)==3&&max(abs(y-50))<1e-8);
set(metric,'Value',17); cb=get(metric,'Callback'); cb(metric,[]);
f=io.workspace('Full domain','Function','Exact'); bounds=f(50,0,0,-1);
assert(max(abs(bounds-.5))<1e-8);
T=io.workspace('Full domain','Table','Exact'); assert(isstruct(T)||istable(T));
% Run a new calibration from the angular table, not a cosine box.
set(metric,'Value',1); cb=get(metric,'Callback'); cb(metric,[]);
set(modes,'Value',1); cb=get(modes,'Callback'); cb(modes,[]);
set(rangeMode,'Value',2); cb=get(rangeMode,'Callback'); cb(rangeMode,[]);
ar=[-15 15 15;-10 10 10;0 90 30];
set(rangeTable,'Data',ar);
runButton=findall(page,'Tag','CalibrationRun'); cb=get(runButton,'Callback'); cb(runButton,[]);
state=io.capture(); expected=tankInertiaAngleGrid(ar,axes);
assert(state.rangeMode==2&&isequal(state.angleRanges,ar));
assert(state.result.completedPairs==size(expected,1)&&state.result.completedPairs==9);
assert(max(abs(state.result.directions(:)-expected(:)))<1e-12);
disp('Direction calibration plot panel smoke test passed.');
function [m,x,i]=snapshot
 m=mesh; x=xyz; i=ids;
end
function a=currentAxes
 a=axes;
end
end
