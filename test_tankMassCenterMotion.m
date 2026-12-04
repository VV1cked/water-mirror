function test_tankMassCenterMotion
% Horizontal unit cube, Gz=h/2. Empty state has no center.
c=struct('volume',[0;.25;.5;1], ...
 'massCenter',[NaN NaN NaN;.5 .5 .125;.5 .5 .25;.5 .5 .5]);
q=tankMassCenterMotion(c);
assert(isequal(q.reference,[.5 .5 .5]));
assert(all(isnan(q.delta(1,:)))&&isnan(q.distance(1)));
assert(isequal(q.delta(2:end,:),[0 0 -.375;0 0 -.25;0 0 0]));
assert(isequal(q.span,[0 0 .375])&&q.maxDistance==.375);
assert(q.maxVolume==.25&&q.maxIndex==2);
% Displacements are invariant under a translation of the coordinate origin.
c.massCenter=bsxfun(@plus,c.massCenter,[3 -2 1]); t=tankMassCenterMotion(c);
assert(isequaln(t.delta,q.delta)&&isequaln(t.distance,q.distance));
% Multiple positive samples with equal volume are permitted.
c.volume=[0;.5;.5;1]; q=tankMassCenterMotion(c);
assert(q.maxVolume==.5);
disp('Mass center motion tests passed.');
end
