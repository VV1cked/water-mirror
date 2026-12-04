function [bounds,included,hBounds]=tankInvertSum(q,S)
% Volume infimum/supremum (m^3), plus whether each bound is attained.
% [NaN NaN] denotes an unreachable signal. No interpolation of V(h).
validateattributes(S,{'numeric'},{'real','finite','scalar','>=',0,'<=',100});
tol=64*eps(100); v=[]; levels=[]; closed=[];
for k=find(abs(q.signal-S)<=tol).'
    v(end+1)=q.volume(k); levels(end+1)=q.h(k); closed(end+1)=true; %#ok<AGROW>
end
for k=1:numel(q.left)
    a=q.left(k); b=q.right(k);
    if abs(b-a)<=tol
        if abs(S-a)<=tol
            v=[v,q.volume(k),q.volume(k+1)]; levels=[levels,q.h(k),q.h(k+1)]; %#ok<AGROW>
            same=q.volume(k)==q.volume(k+1);
            closed=[closed,same,same]; %#ok<AGROW>
        end
    elseif S>a+tol&&S<b-tol
        h=q.h(k)+(q.h(k+1)-q.h(k))*(S-a)/(b-a);
        V=meshVolume(q.mesh,q.n,h);
        v(end+1)=V; levels(end+1)=h; closed(end+1)=true; %#ok<AGROW>
    end
end
bounds=[NaN NaN]; included=[false false]; hBounds=[NaN NaN];
if ~isempty(v)
    bounds=[min(v),max(v)]; hBounds=[min(levels),max(levels)];
    included=[any(closed(v==bounds(1))),any(closed(v==bounds(2)))];
end
end
