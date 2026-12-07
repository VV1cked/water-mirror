function sol = meshLevel(mesh,n,target)
% Safeguarded Newton: independent direct solution of V(n,h)=target.
% History rows are geometry evaluations, including the final evaluation.
n=n(:); C=mesh.capacity;
validateattributes(target,{'numeric'},{'real','finite','scalar','>=',0,'<=',C});
lo=min(mesh.Q*n)+mesh.anchor*n; hi=max(mesh.Q*n)+mesh.anchor*n;
sol=struct('h',NaN,'area',0,'centroid',nan(3,1),'volume',target, ...
    'history',zeros(0,6),'steps',0,'calls',0,'seconds',0,'converged',true,'tolerance',0);
% A limiting plane is well-defined even though no physical free surface exists.
if target==0, sol.h=lo; return; end
if target==C, sol.h=hi; return; end
% Scale residual tolerance to smaller phase, with FP floor.
tol=max(64*eps(C),1e-9*min(target,C-target)); sol.tolerance=tol;
h=lo+(hi-lo)*(target/C); hist=zeros(100,6); timer=tic;
for i=1:100
    [c,A,V]=meshGeometry(mesh,n,h,'both'); r=V-target;
    hist(i,:)=[i,h,r,A,hi-lo,V];
    if abs(r)<=tol, break; end
    if r<0, lo=h; else, hi=h; end
    hn=NaN;
    if A>0, hn=h-r/A; end
    if ~isfinite(hn)||hn<=lo||hn>=hi, hn=lo+(hi-lo)/2; end
    if hn==h, break; end
    if i<100, h=hn; end
end
sol.seconds=toc(timer); sol.h=h; sol.area=A; sol.centroid=c; sol.volume=V;
sol.history=hist(1:i,:); sol.steps=i-1; sol.calls=i;
sol.converged=abs(r)<=tol && A>0;
end
