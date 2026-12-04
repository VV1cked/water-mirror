function changed = tankProjectChanged(saved,current)
% Compare project content, ignoring navigation-only settings. NaN draft
% coordinates and absent limits compare equal. No geometry recalculation.
if isempty(saved), changed=true; return; end
ignored={'selectedTab','viewAngles','history','showSensors'};
saved=rmfield(saved,ignored); current=rmfield(current,ignored);
saved.calibration=rmfield(saved.calibration,{'metric','pair'});
current.calibration=rmfield(current.calibration,{'metric','pair'});
changed=~isequaln(saved,current);
end
