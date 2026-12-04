function a=tankAttitudeRadians(degrees)
% Equivalent principal orientation for degree-based model and calibration.
% Preserve the original angle values in UI and project data; only reduce
% the periodic trigonometric argument and the Model's zero-to-pose ODE path.
q=rem(double(degrees),360);
q(q>180)=q(q>180)-360; q(q<-180)=q(q<-180)+360;
a=q*(pi/180);
end
