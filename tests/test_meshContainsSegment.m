function test_meshContainsSegment
[P,T]=cube;
mesh=prepareTankMesh(P,T);
assert(meshContainsSegment(mesh,[0 0 0],[1 1 1]));
assert(meshContainsSegment(mesh,[0 .1 .1],[0 .9 .9]));
assert(meshContainsSegment(mesh,[0 0 0],[1 0 0]));
assert(meshContainsSegment(mesh,[.5 .5 .5],[.5 .5 .5]));
assert(meshContainsSegment(mesh,[0 0 0],[0 0 0]));
assert(~meshContainsSegment(mesh,[-.1 .5 .5],[.5 .5 .5]));
assert(~meshContainsSegment(mesh,[.5 .5 .5],[1.1 .5 .5]));
assert(~meshContainsSegment(mesh,[2 2 2],[2 2 2]));
% A segment with both endpoints inside but crossing an inner void.
hollow=prepareTankMesh([P;.25+.5*P],[T;T(:,[1 3 2])+8]);
[ok,t]=meshContainsSegment(hollow,[0 .5 .5],[1 .5 .5]);
assert(~ok && t>.25 && t<.75);
assert(~meshContainsSegment(hollow,[.5 .5 .5],[.5 .5 .5]));
assert(meshContainsSegment(hollow,[0 .1 .5],[1 .1 .5]));
assert(meshContainsSegment(hollow,[0 .25 .5],[1 .25 .5]));
assert(meshContainsSegment(hollow,[0 .25 .25],[1 .25 .25]));
% Contact with a void corner without entering the void.
assert(meshContainsSegment(hollow,[0 .5 .25],[.5 0 .25]));
% A concave stepped cavity: two valid endpoints, invalid connecting line.
stepped=steppedTankMesh;
p0=[1 .4 .05]; p1=[2.6 .4 .36];
assert(meshContainsSegment(stepped,p0,p0));
assert(meshContainsSegment(stepped,p1,p1));
[ok,t]=meshContainsSegment(stepped,p0,p1); assert(~ok && t>0 && t<1);
assert(meshContainsSegment(stepped,[.5 .4 .5],[2.5 .4 .5]));
% Explicit boundary tolerance.
assert(meshContainsSegment(mesh,[0 .2 .3],[1 .2 .3],0));
assert(meshContainsSegment(mesh,[-1e-8 .2 .3],[-1e-8 .8 .3],1e-7));
assert(~meshContainsSegment(mesh,[-1e-8 .2 .3],[-1e-8 .8 .3],1e-9));
% Translated geometry.
shift=[100 -20 30];
m=prepareTankMesh(bsxfun(@plus,P,shift),T);
assert(meshContainsSegment(m,shift+[0 0 0],shift+[1 1 1]));
% The public mirror API must reject invalid segments.
r=mirrorSegment(mesh,[0;0;1],.5,[.5 .5 0],[.5 .5 1]);
assert(strcmp(r.status,'crossing') && abs(r.wetLength-.5)<1e-14);
failed=false;
try
    mirrorSegment(hollow,[0;0;1],.5,[0 .5 .5],[1 .5 .5]);
catch err
    failed=strcmp(err.identifier,'mirrorSegment:OutsideCavity');
end
assert(failed);
disp('meshContainsSegment tests passed.');
end

function [P,T]=cube
P=[0 0 0;1 0 0;1 1 0;0 1 0;0 0 1;1 0 1;1 1 1;0 1 1];
F=[1 4 3 2;5 6 7 8;1 2 6 5;2 3 7 6;3 4 8 7;4 1 5 8];
T=[F(:,[1 2 3]);F(:,[1 3 4])];
end
