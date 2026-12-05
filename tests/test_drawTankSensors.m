function test_drawTankSensors
% Invisible-figure regression for hidden graphic handle accumulation.
% Requires MATLAB graphics or Octave Qt, but no interactive window.
root=get(0,'ShowHiddenHandles');
rootCleanup=onCleanup(@()set(0,'ShowHiddenHandles',root)); %#ok<NASGU>
set(0,'ShowHiddenHandles','off');
fig=figure('Visible','off');
figCleanup=onCleanup(@()delete(fig)); %#ok<NASGU>
ax=axes('Parent',fig);
hold(ax,'on');
other=line('Parent',ax,'XData',[0 1],'YData',[0 1],'ZData',[0 0]);
group=hggroup('Parent',ax);
mesh=steppedTankMesh;
s=prepareTankSensors(mesh,[.5 .4 .1 .5 .4 .8; .6 .4 .1 .6 .4 .8]);
ids=[1;2];
assert(all([s.valid]));
n=[0;0;1];
for i=1:20
    h=.3+.01*i;
    ro=readTankSensors(s,n,h,'plane');
    rd=readTankSensors(s,n,h+.01,'plane');
    drawTankSensors(group,s,ids,ro,rd,true);
    % Each sensor has one full line, one text, two wetted lines and
    % two point markers. The count must be constant across all refreshes.
    objects=allchild(group);
    assert(numel(objects)==12);
    assert(sum(strcmp(get(objects,'Type'),'line'))==10);
    assert(ishandle(other));
end
% Selected sensor is highlighted without adding graphic objects.
drawTankSensors(group,s,ids,ro,rd,true,2);
objects=allchild(group); assert(numel(objects)==12);
lines=objects(strcmp(get(objects,'Type'),'line'));
assert(sum(cell2mat(get(lines,'LineWidth'))==4.2)==1);
% Every sensor primitive dispatches its stable sensor ID (not row index).
clicked=[]; drawTankSensors(group,s,[10;30],ro,rd,true,[],@recordClick);
objects=allchild(group);
assert(numel(objects)==12);
for k=1:numel(objects)
 cb=get(objects(k),'ButtonDownFcn'); cb(objects(k),[]);
 assert(clicked==get(objects(k),'UserData'));
end
% Hide must remove every object, including hidden handles.
drawTankSensors(group,s,ids,ro,rd,false);
assert(isempty(allchild(group)) && ishandle(other));
% One method disabled: full line, text, wet line and intersection marker.
rd=readTankSensors(s,n,NaN,'disabled');
drawTankSensors(group,s,ids,ro,rd,true);
assert(numel(allchild(group))==8);
% Removal and invalid geometry must leave no stale graphics.
drawTankSensors(group,s(1),ids(1),ro(1),rd(1),true);
assert(numel(allchild(group))==4);
s(1).valid=false;
drawTankSensors(group,s(1),ids(1),ro(1),rd(1),true);
assert(isempty(allchild(group)));
drawTankSensors(group,s([]),ids([]),ro([]),rd([]),true);
assert(isempty(allchild(group)) && ishandle(other));
disp('Tank sensor graphics lifecycle tests passed.');
function recordClick(id)
 clicked=id;
end
end
