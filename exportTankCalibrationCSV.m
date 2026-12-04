function exportTankCalibrationCSV(result,filename)
% Long CSV: one row per completed angle/level/sensor. Coordinates identify
% the sensor snapshot. Undefined optional numeric fields are empty;
% appended status fields explain why. Other numeric fields must be finite.
[fid,msg]=fopen(filename,'wt');
if fid<0, error('exportTankCalibrationCSV:Open','Cannot open CSV: %s',msg); end
cleanup=onCleanup(@()fclose(fid)); %#ok<NASGU>
fprintf(fid,['alpha_deg,beta_deg,h_m,volume_m3,fill_pct,area_m2,sensor_id,' ...
    'x0_m,y0_m,z0_m,x1_m,y1_m,z1_m,wet_m,wet_pct,dL_dV,active_count,' ...
    'completed_pairs,total_pairs,cancelled,area_status,sensitivity_status\n']);
for i=1:numel(result.curves)
    c=result.curves(i);
    for j=1:numel(c.h)
        for k=1:numel(result.sensorIDs)
            values=[c.alphaDeg,c.betaDeg,c.h(j),c.volume(j),100*c.volume(j)/result.capacity, ...
                c.area(j),result.sensorIDs(k),result.sensorXYZ(k,:),c.wetLength(j,k), ...
                100*c.wetFraction(j,k),c.sensitivity(j,k),c.activeCount(j), ...
                result.completedPairs,result.totalPairs,double(result.cancelled)];
            areaStatus='defined';
            if isnan(c.area(j)), areaStatus='N/A: empty/full'; end
            sensitivityStatus=calibrationSensitivityStatus(c.sensitivityState(j,k));
            % Keep existing numeric column order; only area (6) and
            % sensitivity (16) can be undefined by design.
            for col=1:numel(values)
                if isfinite(values(col))
                    fprintf(fid,'%.17g,',values(col));
                elseif isnan(values(col)) && ((col==6 && isnan(c.area(j))) || ...
                        (col==16 && c.sensitivityState(j,k)~=0))
                    fprintf(fid,',');
                else
                    error('exportTankCalibrationCSV:Nonfinite','Unexpected nonfinite value in column %d.',col);
                end
            end
            fprintf(fid,'%s,%s\n',areaStatus,sensitivityStatus);
        end
    end
end
[msg,code]=ferror(fid);
if code~=0, error('exportTankCalibrationCSV:Write','CSV write failed: %s',msg); end
end
