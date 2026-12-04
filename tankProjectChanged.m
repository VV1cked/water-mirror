function changed = tankProjectChanged(saved,current)
% Compare project content, ignoring navigation-only settings. NaN draft
% coordinates and absent limits compare equal. No geometry recalculation.
if isempty(saved), changed=true; return; end
ignored={'selectedTab','viewAngles','history','showSensors','displayUnits'};
saved=rmfield(saved,intersect(fieldnames(saved),ignored)); current=rmfield(current,intersect(fieldnames(current),ignored));
ignored={'metric','pair','plotAxes','plotBranch','plotComponent','fixedFillText'};
saved.calibration=rmfield(saved.calibration,intersect(fieldnames(saved.calibration),ignored));
current.calibration=rmfield(current.calibration,intersect(fieldnames(current.calibration),ignored));
changed=~isequaln(saved,current);
end
