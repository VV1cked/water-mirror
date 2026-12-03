function test_waterMirror_mesh
% Run from the directory containing the source files. No GUI required.
mesh=steppedTankMesh;
assert(abs(mesh.capacity-1.593)<1e-12);
[c,A,V]=meshGeometry(mesh,[0;0;1],.55);
assert(abs(V-.819)<1e-12 && abs(A-1.775)<1e-12 && abs(c(3)-.55)<1e-12);
% At a horizontal coplanar floor/ceiling, section is the right limit.
[~,A,V]=meshGeometry(mesh,[0;0;1],.9);
assert(abs(A-.655)<1e-12 && abs(V-1.44025)<1e-12);
% Closed cube with an internal void: reverse the inner shell.
[P,T]=cube; hollow=prepareTankMesh([P;.25+.5*P],[T;T(:,[1 3 2])+8]);
[c,A,V]=meshGeometry(hollow,[0;0;1],.5);
assert(abs(hollow.capacity-.875)<1e-12 && abs(A-.75)<1e-12 && abs(V-.4375)<1e-12);
assert(norm(c-[.5;.5;.5])<1e-12);
% Any orientation: complementary volumes and identical section moments.
for a=[-.71 0 .45]
 for b=[-.63 .21 .8]
  n=[-sin(b);cos(b)*sin(a);cos(b)*cos(a)];
  d=meshLevel(mesh,n,.37*mesh.capacity); assert(d.converged);
  [c,A,V]=meshGeometry(mesh,n,d.h); [cc,AA,VV]=meshGeometry(mesh,-n,-d.h);
  assert(abs(V+VV-mesh.capacity)<1e-12 && abs(A-AA)<1e-12 && norm(c-cc)<1e-12);
  e=1e-5; slope=(meshVolume(mesh,n,d.h+e)-meshVolume(mesh,n,d.h-e))/(2*e);
  assert(abs(slope-A)<1e-7);
 end
end
% Bad topology must fail.
failed=false; try, prepareTankMesh(P,T(1:end-1,:)); catch, failed=true; end; assert(failed);
% Independent ODE/direct comparison over the slider range.
angles=[25 20;-45 -45;45 45;-45 45;45 -45;0 0]*pi/180;
maxODE=0; maxDirect=0; maxH=0; calls=0;
for fill=[.001 .01 .1 .5 .9 .99 .999]
 target=fill*mesh.capacity; r=meshLevel(mesh,[0;0;1],target); assert(r.converged);
 for k=1:size(angles,1)
  ang=angles(k,:).'; a=ang(1); b=ang(2); n=[-sin(b);cos(b)*sin(a);cos(b)*cos(a)];
  d=meshLevel(mesh,n,target); assert(d.converged);
  o=waterMirror(@(nn,hh)meshSection(mesh,nn,hh),r.h,[0;0],ang, ...
      odeset('RelTol',1e-9,'AbsTol',1e-10*mesh.scale,'MaxStep',.025));
  assert(o.stats.completed);
  err=abs(meshVolume(mesh,n,o.hFinal)-target);
  assert(err<1e-5*mesh.capacity);
  maxODE=max(maxODE,err); maxDirect=max(maxDirect,abs(d.volume-target));
  maxH=max(maxH,abs(o.hFinal-d.h)); calls=max(calls,d.calls);
 end
end
fprintf('42 cases passed. Max dV: ODE %.3e, direct %.3e m^3; max dh %.3e m; max direct calls %d\n',maxODE,maxDirect,maxH,calls);
end
function [P,T]=cube
P=[0 0 0;1 0 0;1 1 0;0 1 0;0 0 1;1 0 1;1 1 1;0 1 1];
F=[1 4 3 2;5 6 7 8;1 2 6 5;2 3 7 6;3 4 8 7;4 1 5 8];
T=[F(:,[1 2 3]);F(:,[1 3 4])];
end
