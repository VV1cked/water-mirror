function [heights,cancelled]=meshLevelGrid(mesh,n,targets,sampleH,sampleV,keepGoing)
% Safeguarded Newton for a common volume grid, using exact batched integrals.
% Calibration samples seed brackets only; no interpolated response is used.
% Empty/full targets return limiting plane offsets (no physical mirror).
% Nonregular or unconverged interior roots return NaN heights.
if nargin<6, keepGoing=@()true; end
n=n(:); targets=targets(:); sampleH=sampleH(:); sampleV=sampleV(:);
count=numel(targets); C=mesh.capacity; cancelled=false;
validateattributes(targets,{'numeric'},{'real','finite','vector','>=',0,'<=',C});
validateattributes(sampleH,{'numeric'},{'real','finite','vector'});
validateattributes(sampleV,{'numeric'},{'real','finite','vector','numel',numel(sampleH)});
if numel(sampleH)<2 || any(diff(sampleH)<=0) || any(diff(sampleV)<0)
    error('meshLevelGrid:Samples','Calibration heights/volumes must be ordered.');
end
projection=mesh.Q*n+mesh.anchor*n;
lo=repmat(min(projection),count,1); hi=repmat(max(projection),count,1);
h=lo+(hi-lo).*(targets/C);
for j=1:count
    lower=find(sampleV<targets(j),1,'last');
    upper=find(sampleV>targets(j),1,'first');
    % A repeated exact volume may be a plateau. Retain the independent
    % solver's full bracket rather than selecting an arbitrary height.
    if ~any(sampleV==targets(j)) && ~isempty(lower) && ~isempty(upper)
        lo(j)=sampleH(lower); hi(j)=sampleH(upper);
        f=(targets(j)-sampleV(lower))/(sampleV(upper)-sampleV(lower));
        h(j)=lo(j)+(hi(j)-lo(j))*f;
    end
end
heights=nan(count,1);
heights(targets==0)=min(projection); heights(targets==C)=max(projection);
tol=max(64*eps(C),1e-9*min(targets,C-targets));
active=find(targets>0 & targets<C);
for iteration=1:100
    if isempty(active), break; end
    if ~keepGoing(), cancelled=true; return; end
    [V,A,cancelled]=meshVolumeAreas(mesh,n,h(active),keepGoing);
    if cancelled, return; end
    r=V-targets(active);
    done=abs(r)<=tol(active);
    good=done & A>0; heights(active(good))=h(active(good));
    remaining=~done; active=active(remaining);
    if isempty(active), break; end
    r=r(remaining); A=A(remaining);
    below=r<0;
    lo(active(below))=h(active(below)); hi(active(~below))=h(active(~below));
    next=h(active)-r./A;
    unsafe=A<=0 | ~isfinite(next) | next<=lo(active) | next>=hi(active);
    next(unsafe)=lo(active(unsafe))+(hi(active(unsafe))-lo(active(unsafe)))/2;
    moving=next~=h(active);
    h(active)=next; active=active(moving);
end
end
