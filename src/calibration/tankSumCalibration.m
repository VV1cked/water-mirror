function q=tankSumCalibration(mesh,sensors,n,samples)
% Exact ideal total-signal branches in plane height. Event values are
% separate from open interval limits, so jumps never become ramps.
if nargin<4, samples=[]; end
lo=min(mesh.Q*n)+mesh.anchor*n; hi=max(mesh.Q*n)+mesh.anchor*n;
L=[sensors.length]; a=zeros(size(L)); b=a; parallel=false(size(L));
for k=1:numel(sensors)
    p=sensors(k); t=[n.'*p.p0,n.'*p.p1];
    a(k)=min(t); b(k)=max(t);
    tol=16*eps(max(abs([p.p0(:);p.p1(:);t(:)])));
    parallel(k)=b(k)-a(k)<=tol;
    if parallel(k), a(k)=b(k); end
end
h=unique([lo;hi;min(hi,max(lo,[a(:);b(:);samples(:)]))]);
V=zeros(size(h)); actual=V;
for k=1:numel(h)
    if k==1, state='empty'; V(k)=0;
    elseif k==numel(h), state='full'; V(k)=mesh.capacity;
    else, state='plane'; V(k)=meshVolume(mesh,n,h(k)); end
    if V(k)==0, state='empty'; elseif V(k)==mesh.capacity, state='full'; end
    r=readTankSensors(sensors,n,h(k),state);
    actual(k)=100*sum([r.wetLength])/sum(L);
end
left=zeros(numel(h)-1,1); right=left;
for k=1:numel(left)
    mid=h(k)+(h(k+1)-h(k))/2;
    left(k)=limit(h(k),mid); right(k)=limit(h(k+1),mid);
end
q=struct('mesh',mesh,'n',n,'h',h,'volume',V,'signal',actual,'left',left,'right',right);
function S=limit(x,mid)
    f=zeros(size(L)); moving=~parallel;
    f(moving)=max(0,min(1,(x-a(moving))./(b(moving)-a(moving))));
    f(parallel)=double(mid>=a(parallel));
    S=100*sum(L.*f)/sum(L);
end
end
