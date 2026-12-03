function [c,A,V,segments] = meshGeometry(mesh,n,h,mode)
% Plane n'*r=h, wet side <=h. Unit n required.
% mode: 'section', 'volume', 'both'. Segment output optional (global XYZ).
% No contour assembly, no volume mesh, no cap triangulation.
if nargin<4, mode='both'; end
n=n(:); validateattributes(n,{'numeric'},{'real','finite','numel',3});
validateattributes(h,{'numeric'},{'real','finite','scalar'});
if abs(norm(n)-1)>1e-12, error('Normal must have unit length.'); end
wantS=strcmp(mode,'section')||strcmp(mode,'both');
wantV=strcmp(mode,'volume')||strcmp(mode,'both');
if ~wantS && ~wantV, error('Unknown geometry mode.'); end
T=mesh.T; Q=mesh.Q; hl=h-mesh.anchor*n;
s=Q*n-hl; D=reshape(s(T(:)),size(T)); dry=D>0; nd=sum(dry,2);
c=nan(3,1); A=NaN; V=NaN; segments=zeros(0,6);
W=0; M=zeros(1,3); o=hl*n.';
if wantV
    flux=mesh.N*n/6;
    wet=nd==0; V=sum(sum(D(wet,:),2).*flux(wet));
end
% A cyclic permutation preserves face orientation. Exactly on-plane
% vertices are wet (right-hand section at a horizontal coplanar face).
for j=1:3
    k=mod(j,3)+1; l=mod(j+1,3)+1;
    for count=1:2
        if count==1, ids=find(nd==1 & dry(:,j));
        else, ids=find(nd==2 & ~dry(:,j)); end
        if isempty(ids), continue; end
        r=Q(T(ids,j),:); u=Q(T(ids,k),:); v=Q(T(ids,l),:);
        dr=D(ids,j); du=D(ids,k); dv=D(ids,l);
        % Use both complementary fractions directly to avoid 1-t cancellation.
        t=dr./(dr-du); z=dr./(dr-dv);
        tbar=-du./(dr-du); zbar=-dv./(dr-dv);
        p=bsxfun(@times,tbar,r)+bsxfun(@times,t,u);
        q=bsxfun(@times,zbar,r)+bsxfun(@times,z,v);
        if count==1 % single dry pivot; wet quadrilateral
            if wantV
                V=V+sum(flux(ids).*(tbar.*(du+dv)+t.*zbar.*dv));
            end
        else % single wet pivot; wet triangle
            if wantV, V=V+sum(flux(ids).*dr.*t.*z); end
            tmp=p; p=q; q=tmp; % cap direction is opposite wall boundary
        end
        if wantS
            a=bsxfun(@minus,p,o); b=bsxfun(@minus,q,o);
            w=cross(a,b,2)*n;
            W=W+sum(w); M=M+sum(bsxfun(@times,a+b,w),1);
            if nargout>=4
                segments=[segments;bsxfun(@plus,p,mesh.anchor), ...
                    bsxfun(@plus,q,mesh.anchor)]; %#ok<AGROW>
            end
        end
    end
end
if wantS
    A=W/2;
    if A>0, c=(mesh.anchor+o+M/(6*A)).'; end
end
if wantV
    % Exact limits avoid cancellation outside the cavity.
    if all(s>=0), V=0; elseif all(s<=0), V=mesh.capacity; end
end
end
