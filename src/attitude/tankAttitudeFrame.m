function [B,axes]=tankAttitudeFrame(axes)
% Signed coordinate directions: +/-1=X, +/-2=Y, +/-3=Z.
% Columns of B: positive roll, pitch and upright directions in tank coordinates.
if nargin==0||isempty(axes), axes=[1;2]; end
validateattributes(axes,{'numeric'},{'real','finite','integer','numel',2});
axes=double(axes(:));
if any(abs(axes)<1|abs(axes)>3)||abs(axes(1))==abs(axes(2))
    error('tankAttitudeFrame:Axes','Roll and pitch must be distinct signed coordinate axes.');
end
E=eye(3);
r=sign(axes(1))*E(:,abs(axes(1))); p=sign(axes(2))*E(:,abs(axes(2)));
B=[r,p,cross(r,p)];
end
