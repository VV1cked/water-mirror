function D=tankInertiaAngleGrid(ranges,axes)
% Sample standard roll/pitch/yaw Euler angles, degrees, in attitude frame.
% R=Rz(yaw)*Ry(pitch)*Rx(roll); n=R.'*ez in that frame. Yaw cancels
% identically for vertical effective inertia. Sample unique directions only.
if nargin<2, axes=[]; end
B=tankAttitudeFrame(axes);
validateattributes(ranges,{'numeric'},{'real','finite','size',[3 3]});
if any(ranges(:,1)>ranges(:,2)|ranges(:,3)<=0)
    error('tankInertiaAngleGrid:Range','Require start <= end and positive angular step.');
end
a=cell(1,2);
for k=1:2
    lo=ranges(k,1); hi=ranges(k,2); step=ranges(k,3);
    if (hi-lo)/step>2000, error('Too many angular samples.'); end
    x=lo:step:hi;
    if hi-x(end)>16*eps(max(abs([lo hi]))), x(end+1)=hi; else, x(end)=hi; end
    a{k}=x;
end
if numel(a{1})*numel(a{2})>200000, error('Too many direction samples.'); end
[roll,pitch]=ndgrid(a{1},a{2});
D=zeros(numel(roll),3);
for k=1:numel(roll)
    D(k,:)=-tankAttitudeNormal(tankAttitudeRadians([roll(k);pitch(k)]),B).';
end
D=tankInertiaDirections(D);
end
