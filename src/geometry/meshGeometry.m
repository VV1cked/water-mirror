function [c,A,V,segments,g] = meshGeometry(mesh,n,h,mode)
% Plane n'*r=h, wet side <=h. Unit n required.
% mode: 'section', 'volume', 'both', 'moments'. Segment output is global XYZ.
% 'moments' computes A,V,g for calibration; c stays NaN and segments empty.
% Fifth output g: volume centroid (mass center at uniform density), global XYZ.
% Computed only when requested in 'volume', 'both' or 'moments' mode.
% No contour assembly, no volume mesh, no cap triangulation.
if nargin<4, mode='both'; end
n=n(:); validateattributes(n,{'numeric'},{'real','finite','numel',3});
validateattributes(h,{'numeric'},{'real','finite','scalar'});
if abs(norm(n)-1)>1e-12, error('Normal must have unit length.'); end
wantS=strcmp(mode,'section')||strcmp(mode,'both')||strcmp(mode,'moments');
wantV=strcmp(mode,'volume')||strcmp(mode,'both')||strcmp(mode,'moments');
wantSegments=nargout>=4 && ~strcmp(mode,'moments');
wantCentroid=~strcmp(mode,'moments');
if ~wantS && ~wantV, error('Unknown geometry mode.'); end
T=mesh.T; Q=mesh.Q; hl=h-mesh.anchor*n;
s=Q*n-hl; D=reshape(s(T(:)),size(T)); dry=D>0; nd=sum(dry,2);
c=nan(3,1); A=NaN; V=NaN; segments=zeros(0,6);
W=0; M=zeros(1,3); o=hl*n.';
g=nan(3,1); G=zeros(1,3);
full=all(s<=0); empty=all(s>=0);
wantG=wantV && nargout>=5 && ~full && ~empty;
if wantV
    flux=mesh.N*n/6;
    wet=nd==0; V=sum(sum(D(wet,:),2).*flux(wet));
    if wantG && any(wet)
        G=triangleMoment(Q(T(wet,1),:),Q(T(wet,2),:),Q(T(wet,3),:), ...
            D(wet,1),D(wet,2),D(wet,3),3*flux(wet),n);
    end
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
            if wantG
                zero=zeros(size(dr)); f=3*flux(ids);
                G=G+triangleMoment(p,u,v,zero,du,dv,f.*tbar,n) ...
                   +triangleMoment(p,v,q,zero,dv,zero,f.*t.*zbar,n);
            end
        else % single wet pivot; wet triangle
            if wantV, V=V+sum(flux(ids).*dr.*t.*z); end
            if wantG
                zero=zeros(size(dr));
                G=G+triangleMoment(r,p,q,dr,zero,zero,3*flux(ids).*t.*z,n);
            end
            tmp=p; p=q; q=tmp; % cap direction is opposite wall boundary
        end
        if wantS
            a=bsxfun(@minus,p,o); b=bsxfun(@minus,q,o);
            % Explicit scalar triple product avoids cross's shape checks in
            % this hot loop; a and b are always N-by-3 coordinate arrays.
            w=(a(:,2).*b(:,3)-a(:,3).*b(:,2))*n(1) ...
             +(a(:,3).*b(:,1)-a(:,1).*b(:,3))*n(2) ...
             +(a(:,1).*b(:,2)-a(:,2).*b(:,1))*n(3);
            W=W+sum(w);
            if wantCentroid, M=M+sum(bsxfun(@times,a+b,w),1); end
            if wantSegments
                segments=[segments;bsxfun(@plus,p,mesh.anchor), ...
                    bsxfun(@plus,q,mesh.anchor)]; %#ok<AGROW>
            end
        end
    end
end
if wantS
    A=W/2;
    if A>0 && wantCentroid, c=(mesh.anchor+o+M/(6*A)).'; end
end
if wantV
    % Exact limits avoid cancellation outside the cavity.
    if empty, V=0; elseif full, V=mesh.capacity; end
    if nargout>=5 && ~empty
        if full
            % Full cavity: signed tetrahedral moments about the cached anchor.
            % No dependence on an arbitrary plane above the tank.
            a=Q(T(:,1),:); b=Q(T(:,2),:); d=Q(T(:,3),:);
            vol=sum(a.*mesh.N,2)/6;
            g=(mesh.anchor+sum(bsxfun(@times,a+b+d,vol),1)/(4*V)).';
        elseif V>0
            g=(mesh.anchor+G/V).';
        end
    end
end
end

function G=triangleMoment(a,b,c,sa,sb,sc,projectedArea,n)
% Exact integral of (s*q - s^2*n/2) (n dot N) over wet triangles.
% q is relative to mesh.anchor, s=n'*q-hl. The vector field's
% componentwise divergence is q, and its flux on the water plane is zero.
% projectedArea is the signed area times n dot the unit wall normal.
if isempty(sa), G=zeros(1,3); return; end
% Explicit column shape for scalar and singleton batches on older MATLAB.
sa=sa(:); sb=sb(:); sc=sc(:); projectedArea=projectedArea(:);
S=sa+sb+sc;
SQ=bsxfun(@times,a,sa)+bsxfun(@times,b,sb)+bsxfun(@times,c,sc);
meanSQ=(bsxfun(@times,a+b+c,S)+SQ)/12;
meanSS=(S.^2+sa.^2+sb.^2+sc.^2)/12;
G=sum(bsxfun(@times,meanSQ-.5*meanSS*n.',projectedArea),1);
end
