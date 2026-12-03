function [mesh,boxes] = steppedTankMesh
% Exact boundary of union of axis-aligned boxes; internal faces omitted.
% Coordinate breakpoints are only used to construct the demo surface.
boxes=[0 1.4 0 .8 0 .9;1.4 2.2 .1 .7 .2 1.2;2.2 2.7 .2 .55 .35 .95];
x=unique(boxes(:,1:2)); y=unique(boxes(:,3:4)); z=unique(boxes(:,5:6));
[X,Y,Z]=ndgrid(x,y,z); P=[X(:),Y(:),Z(:)]; dims=size(X);
occ=false(numel(x)+1,numel(y)+1,numel(z)+1);
for i=1:numel(x)-1
 for j=1:numel(y)-1
  for k=1:numel(z)-1
   m=[mean(x(i:i+1)),mean(y(j:j+1)),mean(z(k:k+1))];
   occ(i+1,j+1,k+1)=any(all(bsxfun(@ge,m,boxes(:,1:2:5)) & bsxfun(@le,m,boxes(:,2:2:6)),2));
  end
 end
end
% Vertices 1..4 bottom CCW from above, 5..8 above them.
faces=[1 4 3 2;5 6 7 8;1 2 6 5;2 3 7 6;3 4 8 7;4 1 5 8];
nb=[0 0 -1;0 0 1;0 -1 0;1 0 0;0 1 0;-1 0 0]; T=zeros(0,3);
for i=1:numel(x)-1
 for j=1:numel(y)-1
  for k=1:numel(z)-1
   if ~occ(i+1,j+1,k+1), continue; end
   ix=[i i+1 i+1 i i i+1 i+1 i]; iy=[j j j+1 j+1 j j j+1 j+1]; iz=[k k k k k+1 k+1 k+1 k+1];
   ids=sub2ind(dims,ix,iy,iz);
   for f=1:6
    q=[i j k]+1+nb(f,:);
    if ~occ(q(1),q(2),q(3))
      v=ids(faces(f,:)); T=[T;v([1 2 3]);v([1 3 4])]; %#ok<AGROW>
    end
   end
  end
 end
end
mesh=prepareTankMesh(P,T);
end
