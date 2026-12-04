function test_tankAttitude
% Independent checks of all signed coordinate frames, normal and Jacobian.
codes=[1 -1 2 -2 3 -3]; count=0;
for roll=codes
 for pitch=codes(abs(codes)~=abs(roll))
    B=tankAttitudeFrame([roll;pitch]); count=count+1;
    assert(isequal(B.'*B,eye(3))&&det(B)==1);
    assert(isequal(tankAttitudeNormal([0;0],B),B(:,3)));
    assert(isequal(tankAttitudeNormal([pi/2;0],B),B(:,2)));
    assert(isequal(tankAttitudeNormal([0;pi/2],B),-B(:,1)));
    assert(isequal(tankAttitudeNormal([pi;0],B),-B(:,3)));
    a=[.71;-1.23]; [n,J]=tankAttitudeNormal(a,B);
    rx=[1 0 0;0 cos(a(1)) -sin(a(1));0 sin(a(1)) cos(a(1))];
    ry=[cos(a(2)) 0 sin(a(2));0 1 0;-sin(a(2)) 0 cos(a(2))];
    assert(norm(n-B*(ry*rx).'*[0;0;1])<1e-14);
    for j=1:2
        e=zeros(2,1); e(j)=1e-6;
        fd=(tankAttitudeNormal(a+e,B)-tankAttitudeNormal(a-e,B))/(2e-6);
        assert(norm(fd-J(:,j))<1e-8);
    end
 end
end
assert(count==24);
failed=false;
try, tankAttitudeFrame([1;-1]); catch, failed=true; end
assert(failed);
assert(isequal(tankAttitudeRadians([540;-450]),[pi;-pi/2]));
% Unit cube: positive pitch about +Z, roll about +Y makes upright +X.
P=[0 0 0;1 0 0;1 1 0;0 1 0;0 0 1;1 0 1;1 1 1;0 1 1];
F=[1 4 3 2;5 6 7 8;1 2 6 5;2 3 7 6;3 4 8 7;4 1 5 8];
T=[F(:,[1 2 3]);F(:,[1 3 4])]; mesh=prepareTankMesh(P,T);
axes=[2;3]; B=tankAttitudeFrame(axes);
r=calibrateTank(mesh,[.1 .5 .5 .9 .5 .5],1,[0 180 360],0,5,[],axes);
assert(isequal(r.attitudeAxes,axes)&&r.completedPairs==3);
for k=1:3
    c=r.curves(k); j=find(abs(c.volume-.5)<1e-12,1);
    assert(~isempty(j));
    if k==2, expected=[.75 .5 .5]; else, expected=[.25 .5 .5]; end
    assert(norm(c.massCenter(j,:)-expected)<1e-12);
end
% Same nondefault reference frame and target normal for direct and ODE.
ref=meshLevel(mesh,B(:,3),.37);
assert(ref.converged);
for deg=[120 0;0 100;-160 75].'
    ang=tankAttitudeRadians(deg);
    n=tankAttitudeNormal(ang,B); d=meshLevel(mesh,n,.37);
    o=waterMirror(@(nn,h)meshSection(mesh,nn,h),ref.h,[0;0],ang, ...
        odeset('RelTol',1e-9,'AbsTol',1e-10,'MaxStep',.025),axes);
    assert(d.converged&&o.stats.completed&&norm(o.nFinal-n)<1e-14);
    assert(abs(meshVolume(mesh,n,o.hFinal)-.37)<1e-6);
end
disp('Attitude frame and large-angle tests passed.');
end
