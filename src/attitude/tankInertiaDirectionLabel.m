function name=tankInertiaDirectionLabel(direction,axes)
% Canonical angles (yaw is unobservable, conventionally zero), then XYZ.
a=tankInertiaAngles(direction,axes);
% Avoid negative zero after rounding for display; leave physical data intact.
a(abs(a)<.005)=0; direction(abs(direction)<.00005)=0;
name=sprintf('R%+.2f P%+.2f Y0 (%+.4f, %+.4f, %+.4f)',a(1),a(2),direction(:));
end
