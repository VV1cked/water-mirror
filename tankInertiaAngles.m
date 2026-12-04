function angles=tankInertiaAngles(direction,axes)
% Canonical equivalent roll/pitch in degrees, as reference only.
% direction is the effective inertia vector expressed in STL coordinates.
B=tankAttitudeFrame(axes);
validateattributes(direction,{'numeric'},{'real','finite','numel',3});
q=double(direction(:)); scale=max(abs(q));
if scale==0, error('tankInertiaAngles:Zero','Zero inertia has no reference orientation.'); end
q=q/scale; q=q/norm(q);
n=-B.'*q; beta=atan2(-n(1),hypot(n(2),n(3)));
if hypot(n(2),n(3))<=32*eps, alpha=0;
else, alpha=atan2(n(2),n(3)); end
angles=[alpha;beta]*(180/pi);
end
