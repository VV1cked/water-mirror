function u=tankDisplayUnits(mode)
% Multipliers from SI to displayed numeric values. Independent length
% and volume choices; area and dL/dV follow those choices.
validateattributes(mode,{'numeric'},{'real','finite','scalar','integer','>=',1,'<=',4});
lengthNames={'m','m','mm','mm'}; volumeNames={'m^3','L','m^3','L'};
lengthFactors=[1 1 1000 1000]; volumeFactors=[1 1000 1 1000];
u.length=lengthFactors(mode); u.volume=volumeFactors(mode);
u.area=u.length^2; u.sensitivity=u.length/u.volume;
u.lengthName=lengthNames{mode}; u.volumeName=volumeNames{mode};
u.areaName=[u.lengthName '^2']; u.sensitivityName=[u.lengthName '/' u.volumeName];
end
