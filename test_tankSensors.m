function test_tankSensors
% Tests the same validation/readout pipeline used by the GUI, without GUI.
mesh=steppedTankMesh;
xyz=[.5 .4 .1 .5 .4 .9; .5 .4 .9 .5 .4 .1; ...
 .5 .4 .1 .5 .4 .3; .5 .4 .7 .5 .4 .8; ...
 .5 .4 .5 .6 .4 .5; 1 .4 .05 2.6 .4 .36; ...
 NaN 0 0 0 0 1; .5 .4 .5 .5 .4 .5; ...
 .5 .4 .1 .5 .4 .5];
s=prepareTankSensors(mesh,xyz);
assert(isequal([s.valid],[true true true true true false false false true]));
assert(strcmp(s(6).status,'outside cavity') && isfinite(s(6).tOutside));
assert(strcmp(s(7).status,'incomplete') && strcmp(s(8).status,'invalid length'));
r=readTankSensors(s,[0;0;1],.5,'plane');
assert(strcmp(r(1).status,'crossing') && abs(r(1).wetLength-.4)<1e-14);
assert(abs(r(1).wetFraction-.5)<1e-14 && norm(r(1).point-[.5;.4;.5])<1e-14);
assert(abs(r(2).wetLength-.4)<1e-14 && norm(r(2).point-r(1).point)<1e-14);
assert(strcmp(r(3).status,'below') && r(3).wetFraction==1);
assert(strcmp(r(4).status,'above') && r(4).wetFraction==0);
assert(strcmp(r(5).status,'coplanar') && r(5).wetFraction==1 && isnan(r(5).t));
assert(strcmp(r(6).status,'outside cavity') && isnan(r(6).wetLength));
assert(strcmp(r(9).status,'touching') && r(9).t==1);
for state={'empty','full','unavailable','disabled'}
 q=readTankSensors(s,[0;0;1],NaN,state{1});
 assert(isnan(q(1).t) && all(isnan(q(1).point)) && all(isnan(q(1).depths)));
 assert(isnan(q(6).wetLength) && strcmp(q(6).status,'outside cavity'));
 if strcmp(state{1},'empty')
  assert(q(1).wetFraction==0 && isempty(find(isfinite(q(1).wetInterval),1)));
 elseif strcmp(state{1},'full')
  assert(q(1).wetFraction==1 && isequal(q(1).wetInterval,[0 1]));
 else
  assert(isnan(q(1).wetLength));
 end
end
% Same prepared geometry, changed angle/level, compare public checked API.
n=[1;2;3]/sqrt(14); sol=meshLevel(mesh,n,.4*mesh.capacity); assert(sol.converged);
q=readTankSensors(s,n,sol.h,'plane');
for j=find([s.valid])
 expected=mirrorSegment(mesh,n,sol.h,s(j).p0,s(j).p1);
 assert(strcmp(q(j).status,expected.status) && abs(q(j).wetLength-expected.wetLength)<1e-14);
end
% No sensors is a valid UI state.
assert(isempty(readTankSensors(prepareTankSensors(mesh,zeros(0,6)),n,sol.h,'plane')));
disp('Tank sensor tests passed.');
end
