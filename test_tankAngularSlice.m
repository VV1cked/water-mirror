function test_tankAngularSlice
% Cube, two angles, same V=.5; symmetric centers in opposite inclinations.
P=[0 0 0;1 0 0;1 1 0;0 1 0;0 0 1;1 0 1;1 1 1;0 1 1];
F=[1 4 3 2;5 6 7 8;1 2 6 5;2 3 7 6;3 4 8 7;4 1 5 8];
T=[F(:,[1 2 3]);F(:,[1 3 4])]; mesh=prepareTankMesh(P,T);
xyz=[.5 .5 .1 .5 .5 .9;.2 .5 .1 .2 .5 .9];
r=calibrateTank(mesh,xyz,[1;2],0,[-20 0 20],7);
s=tankAngularSlice(r,.5);
assert(numel(s.rows)==3&&all([s.rows.valid])&&s.targetVolume==.5);
assert(max(abs([s.rows.residual]))<1e-9);
assert(abs(s.rows(2).massCenter(3)-.25)<1e-12);
assert(abs(s.rows(1).massCenter(1)+s.rows(3).massCenter(1)-1)<1e-10);
assert(max(abs([s.rows(1).wetFraction(1),s.rows(2).wetFraction(1),s.rows(3).wetFraction(1)]-.5))<1e-10);
assert(abs(s.rows(1).wetFraction(2)+s.rows(3).wetFraction(2)-1)<1e-10);
e=tankAngularSlice(r,0); assert(all([e.rows.valid])&&all(isnan(e.rows(1).massCenter)));
f=tankAngularSlice(r,1); assert(all([f.rows.valid])&&all(f.rows(1).wetFraction==1));
p=tankAngularSlice(r,.5,@(done,total)done<1);
assert(p.cancelled&&numel(p.rows)==1);
disp('Angular slice tests passed.');
end
