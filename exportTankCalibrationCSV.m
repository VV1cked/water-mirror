function exportTankCalibrationCSV(result,filename)
% Long CSV: one row per completed angle/level/sensor. Coordinates identify
% the sensor snapshot; NaN means unavailable/undefined.
[fid,msg]=fopen(filename,'wt');
if fid<0, error('exportTankCalibrationCSV:Open','Cannot open CSV: %s',msg); end
cleanup=onCleanup(@()fclose(fid)); %#ok<NASGU>
fprintf(fid,['alpha_deg,beta_deg,h_m,volume_m3,fill_pct,area_m2,sensor_id,' ...
    'x0_m,y0_m,z0_m,x1_m,y1_m,z1_m,wet_m,wet_pct,dL_dV,active_count,' ...
    'completed_pairs,total_pairs,cancelled\n']);
for i=1:numel(result.curves)
    c=result.curves(i);
    for j=1:numel(c.h)
        for k=1:numel(result.sensorIDs)
            values=[c.alphaDeg,c.betaDeg,c.h(j),c.volume(j),100*c.volume(j)/result.capacity, ...
                c.area(j),result.sensorIDs(k),result.sensorXYZ(k,:),c.wetLength(j,k), ...
                100*c.wetFraction(j,k),c.sensitivity(j,k),c.activeCount(j), ...
                result.completedPairs,result.totalPairs,double(result.cancelled)];
            fprintf(fid,[repmat('%.17g,',1,numel(values)-1) '%.17g\n'],values);
        end
    end
end
[msg,code]=ferror(fid);
if code~=0, error('exportTankCalibrationCSV:Write','CSV write failed: %s',msg); end
end
