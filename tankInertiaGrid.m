function D=tankInertiaGrid(ranges)
% Unit sphere sampled by all three coordinate-pair charts.
% Rows are requested bounds and steps of direction cosines in STL XYZ.
validateattributes(ranges,{'numeric'},{'real','finite','size',[3 3]});
if any(ranges(:,1)<-1|ranges(:,2)>1|ranges(:,1)>ranges(:,2)|ranges(:,3)<=0)
    error('tankInertiaGrid:Range','Direction cosines require -1 <= start <= end <= 1 and positive step.');
end
a=cell(1,3);
for k=1:3
    lo=ranges(k,1); hi=ranges(k,2); step=ranges(k,3);
    if (hi-lo)/step>2000, error('Too many component samples.'); end
    x=lo:step:hi;
    if hi-x(end)>16*eps, x(end+1)=hi; else, x(end)=hi; end
    a{k}=x;
end
D=zeros(0,3);
for k=1:3
    ij=setdiff(1:3,k);
    if numel(a{ij(1)})*numel(a{ij(2)})>200000, error('Too many direction samples.'); end
    [x,y]=ndgrid(a{ij(1)},a{ij(2)});
    z2=1-x(:).^2-y(:).^2; ok=z2>=-32*eps;
    x=x(ok); y=y(ok); z2=z2(ok); z2(abs(z2)<=32*eps)=0;
    z=sqrt(max(0,z2));
    for signZ=[-1 1]
        q=zeros(numel(x),3); q(:,ij)=[x y]; q(:,k)=signZ*z;
        ok=all(bsxfun(@ge,q,ranges(:,1).'-32*eps)&bsxfun(@le,q,ranges(:,2).'+32*eps),2);
        D=[D;q(ok,:)]; %#ok<AGROW>
    end
end
if isempty(D), error('tankInertiaGrid:Empty','No sampled unit direction in these component ranges.'); end
D=tankInertiaDirections(D); D=sortrows(D,[1 2 3]);
end
