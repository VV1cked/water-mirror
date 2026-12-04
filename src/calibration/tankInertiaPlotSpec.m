function s=tankInertiaPlotSpec(mode)
% Coordinate numbers 1/2/3 are Ix/Iy/Iz, 0 denotes volume.
switch mode
 case 2,  s=[1 0 2 3];
 case 3,  s=[2 0 1 3];
 case 4,  s=[3 0 1 2];
 case 5,  s=[0 1 2 3];
 case 6,  s=[0 2 1 3];
 case 7,  s=[0 3 1 2];
 case 8,  s=[1 2 0 3];
 case 9,  s=[1 3 0 2];
 case 10, s=[2 3 0 1];
 otherwise, error('Invalid inertia plot mode.');
end
% [x component, y component, fixed component, hemisphere component]
end
