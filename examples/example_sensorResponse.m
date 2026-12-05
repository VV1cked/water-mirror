% Launched by run_sensor_response_example after exporting
% Sensor response / Level, % / All to the workspace as
% sensorResponse, with Full domain / Function selected in the export dialog.
% Edit the volume range and unit inertia direction below for your calibration.
% This script preserves sensorResponse and stores its outputs in one struct.
if ~exist('sensorResponse','var')||~isa(sensorResponse,'function_handle')
    error('waterMirror:SensorResponseExample', ...
        ['Export Sensor response / Level, %% / All as Full domain / Function ' ...
         'with the workspace name sensorResponse, then run this script again.']);
end
setup_water_mirror;

% Configuration: SI volumes (m^3), within the tank capacity; calibrated I.
sensorResponseExample=struct();
sensorResponseExample.volume_m3=linspace(0,0.5,51).';
sensorResponseExample.direction=[0 0 -1];
% Optional actual sensor IDs in export order, e.g. [1 2 3].
sensorResponseExample.sensorIDs=[];

[sensorResponseExample.level_pct,sensorResponseExample.figure]=demo_sensorResponse( ...
    sensorResponse,sensorResponseExample.volume_m3, ...
    sensorResponseExample.direction,sensorResponseExample.sensorIDs);
sensorResponseExample.individual_pct=sensorResponseExample.level_pct(:,1:end-1);
sensorResponseExample.total_pct=sensorResponseExample.level_pct(:,end);
disp('Results: sensorResponseExample.volume_m3, .individual_pct, .total_pct');
