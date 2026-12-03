function mesh = prepareTankMesh(P,T)
% Closed, consistently outward oriented triangulated INTERNAL cavity.
% Exact duplicate vertices are welded; no geometric repair is attempted.
validateattributes(P,{'numeric'},{'real','finite','2d','ncols',3,'nonempty'});
validateattributes(T,{'numeric'},{'real','finite','integer','positive','2d','ncols',3,'nonempty'});
P=double(P); T=double(T);
if max(T(:))>size(P,1), error('Invalid face index.'); end
[P,~,map]=unique(P,'rows'); T=reshape(map(T(:)),size(T));
used=unique(T(:)); remap=zeros(size(P,1),1); remap(used)=1:numel(used);
P=P(used,:); T=reshape(remap(T(:)),size(T));
anchor=(min(P,[],1)+max(P,[],1))/2; Q=bsxfun(@minus,P,anchor);
scale=norm(max(Q,[],1)-min(Q,[],1));
if ~isfinite(scale)||scale<=0, error('Invalid geometry scale.'); end
N=cross(Q(T(:,2),:)-Q(T(:,1),:),Q(T(:,3),:)-Q(T(:,1),:),2);
if any(sum(N.^2,2)==0), error('Degenerate triangle.'); end
E=[T(:,[1 2]); T(:,[2 3]); T(:,[3 1])];
[~,~,eid]=unique(sort(E,2),'rows');
if any(accumarray(eid,1)~=2) || any(accumarray(eid,2*(E(:,1)<E(:,2))-1)~=0)
    error('Mesh must be closed, with exactly two oppositely oriented faces per edge.');
end
C=sum(sum(Q(T(:,1),:).*N,2))/6;
if ~isfinite(C)||C<=0, error('Nonpositive signed capacity: check outward face orientation.'); end
mesh=struct('P',P,'T',T,'Q',Q,'anchor',anchor,'N',N,'scale',scale,'capacity',C);
end
