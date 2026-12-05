function [volume,area,cancelled]=meshVolumeAreas(mesh,n,heights,keepGoing)
% Exact clipped-wall volume and section area at many parallel planes.
% Area = - integral(n dot wall normal) over the wetted wall. This avoids
% building section centroids/contours in a common-volume response grid.
% Bound the face-by-plane working arrays for large meshes or fine grids.
% Optional keepGoing is checked per chunk; cancelled results are incomplete.
if nargin<4, keepGoing=@()true; end
n=n(:); heights=heights(:); cancelled=false;
validateattributes(n,{'numeric'},{'real','finite','numel',3});
validateattributes(heights,{'numeric'},{'real','finite','vector'});
if abs(norm(n)-1)>1e-12, error('Normal must have unit length.'); end
volume=zeros(size(heights)); area=volume;
projection=mesh.Q*n; flux=mesh.N*n/6; T=mesh.T;
faces=size(T,1); chunk=max(1,floor(65536/faces));
for first=1:chunk:numel(heights)
    if ~keepGoing(), cancelled=true; return; end
    ix=first:min(first+chunk-1,numel(heights)); count=numel(ix);
    h=heights(ix).'-mesh.anchor*n;
    D=cell(1,3); dry=D;
    for j=1:3
        D{j}=bsxfun(@minus,projection(T(:,j)),h); dry{j}=D{j}>0;
    end
    nd=dry{1}+dry{2}+dry{3}; wet=nd==0;
    weights=bsxfun(@times,wet,flux);
    V=sum((D{1}+D{2}+D{3}).*weights,1).';
    A=-3*sum(weights,1).';
    for j=1:3
        k=mod(j,3)+1; l=mod(j+1,3)+1;
        for pivot=1:2
            if pivot==1, ids=find(nd==1 & dry{j});
            else, ids=find(nd==2 & ~dry{j}); end
            if isempty(ids), continue; end
            rows=mod(ids-1,faces)+1; columns=floor((ids-1)/faces)+1;
            dr=D{j}(ids); du=D{k}(ids); dv=D{l}(ids);
            t=dr./(dr-du); z=dr./(dr-dv);
            if pivot==1
                tbar=-du./(dr-du); zbar=-dv./(dr-dv);
                v=flux(rows).*(tbar.*(du+dv)+t.*zbar.*dv);
                a=-3*flux(rows).*(tbar+t.*zbar);
            else
                v=flux(rows).*dr.*t.*z;
                a=-3*flux(rows).*t.*z;
            end
            V=V+accumarray(columns,v,[count 1]);
            A=A+accumarray(columns,a,[count 1]);
        end
    end
    % A gap between disconnected components has exactly zero section, even
    % if summing the normals of fully wet closed shells leaves roundoff.
    A(~any(nd==1 | nd==2,1).')=0;
    V(h.'<=min(projection))=0; V(h.'>=max(projection))=mesh.capacity;
    volume(ix)=V; area(ix)=A;
end
end
