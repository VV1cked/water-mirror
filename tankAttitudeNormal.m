function [n,J]=tankAttitudeNormal(angles,B)
% Conventional roll alpha then pitch beta, angles in radians.
% B is the orthonormal tank attitude frame from tankAttitudeFrame.
if nargin<2, B=eye(3); end
a=angles(1); b=angles(2);
[sa,ca]=trig(a); [sb,cb]=trig(b);
n=B*[-sb;cb*sa;cb*ca];
if nargout>1
    J=B*[0,-cb;cb*ca,-sb*sa;-cb*sa,-sb*ca];
end
end
function [s,c]=trig(a)
% Exact cardinal directions when the input is an exact quarter-turn.
q=round(a/(pi/2));
if abs(q)<=flintmax&&a==q*(pi/2)
    ss=[0 1 0 -1]; cc=[1 0 -1 0]; k=mod(q,4)+1;
    s=ss(k); c=cc(k);
else
    s=sin(a); c=cos(a);
end
end
