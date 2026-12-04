function exportTankCalibrationCSV(result,filename)
% Long CSV. Primary sensitivity is a one-sided limit; the additional
% left/right columns preserve both sides, absent side blank, Inf explicit.
if isfield(result,'attitudeAxes'), axes=result.attitudeAxes; else, axes=[1;2]; end
[~,axes]=tankAttitudeFrame(axes);
L=tankSensorLengths(result);
[fid,msg]=fopen(filename,'wt');
if fid<0, error('exportTankCalibrationCSV:Open','Cannot open CSV: %s',msg); end
cleanup=onCleanup(@()fclose(fid)); %#ok<NASGU>
fprintf(fid,['alpha_deg,beta_deg,h_m,volume_m3,fill_pct,area_m2,sensor_id,' ...
    'x0_m,y0_m,z0_m,x1_m,y1_m,z1_m,wet_m,wet_pct,dL_dV,active_count,' ...
    'completed_pairs,total_pairs,cancelled,area_status,sensitivity_status,' ...
    'dL_dV_left,dL_dV_right,Gx_m,Gy_m,Gz_m,roll_axis,pitch_axis,Ix,Iy,Iz,total_level_pct\n']);
for i=1:numel(result.curves)
    c=result.curves(i);
    for j=1:numel(c.h)
        for k=1:numel(result.sensorIDs)
            values=[c.alphaDeg,c.betaDeg,c.h(j),c.volume(j),100*c.volume(j)/result.capacity, ...
                c.area(j),result.sensorIDs(k),result.sensorXYZ(k,:),c.wetLength(j,k), ...
                100*c.wetFraction(j,k),c.sensitivity(j,k),c.activeCount(j), ...
                result.completedPairs,result.totalPairs,double(result.cancelled)];
            for col=1:numel(values)
                if isfinite(values(col)) || (col==16 && isinf(values(col)))
                    fprintf(fid,'%.17g,',values(col));
                else
                    error('exportTankCalibrationCSV:Nonfinite','Unexpected nonfinite value in column %d.',col);
                end
            end
            areaStatus='defined';
            if c.volume(j)==0 || c.volume(j)==result.capacity
                areaStatus='no free surface';
            end
            fprintf(fid,'%s,%s,%s,%s,%s,%s,%s,%d,%d,%.17g,%.17g,%.17g,%.17g\n',areaStatus, ...
                calibrationSensitivityStatus(c.sensitivityState(j,k)), ...
                limitField(c.sensitivityLeft(j,k)),limitField(c.sensitivityRight(j,k)), ...
                limitField(c.massCenter(j,1)),limitField(c.massCenter(j,2)),limitField(c.massCenter(j,3)),axes(1),axes(2),-c.n,100*sum(c.wetLength(j,:))/sum(L));
        end
    end
end
[msg,code]=ferror(fid);
if code~=0, error('exportTankCalibrationCSV:Write','CSV write failed: %s',msg); end
end
function field=limitField(x)
if isnan(x), field=''; else, field=sprintf('%.17g',x); end
end
