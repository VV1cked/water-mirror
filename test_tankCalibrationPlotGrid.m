function test_tankCalibrationPlotGrid
% Independent horizontal unit cube, with symmetry at opposite tilts.
P=[0 0 0;1 0 0;1 1 0;0 1 0;0 0 1;1 0 1;1 1 1;0 1 1];
F=[1 4 3 2;5 6 7 8;1 2 6 5;2 3 7 6;3 4 8 7;4 1 5 8];
T=[F(:,[1 2 3]);F(:,[1 3 4])]; mesh=prepareTankMesh(P,T);
r=calibrateTank(mesh,[.5 .5 .1 .5 .5 .9],1,[-20 0 20],[-15 0 15],5);
for mode=2:6
 q=tankCalibrationPlotGrid(r,mode,5,.5);
 assert(all(q.valid(:)));
 if mode<=3, assert(numel(q.x)==3&&all(q.volume(:)==.5));
 elseif mode<=5, assert(isequal(size(q.x),[3 5]));
 else, assert(isequal(size(q.x),[3 3])&&all(q.volume(:)==.5)); end
 if mode==4||mode==5
    assert(all(q.volume(:,1)==0)&&all(q.volume(:,end)==1));
    assert(all(isnan(q.massCenter(q.volume(:)==0,1))));
 end
 [z,names,label]=tankCalibrationPlotValues(q,1,1,1);
 assert(numel(z)==numel(q.x)&&numel(names)==1&&~isempty(label));
 mid=q.alpha(:)==0&q.beta(:)==0&q.volume(:)==.5;
 assert(nnz(mid)==1&&abs(z(mid)-50)<1e-10);
 [area,~,~]=tankCalibrationPlotValues(q,14,1,1);
 assert(abs(area(mid)-1)<1e-10);
 half=q.volume(:)==.5;
 expected=1./(cos(q.alpha(half)*pi/180).*cos(q.beta(half)*pi/180));
 assert(max(abs(area(half)-expected(:)))<1e-8);
 if mode==4||mode==5
    assert(all(area(q.volume(:)==0|q.volume(:)==1)==0));
 end
 [g,~,~]=tankCalibrationPlotValues(q,8,1,4);
 assert(abs(g(mid,3)-250)<1e-8);
end
% Incomplete angle grid remains missing, without bridging it.
partial=r; partial.curves=r.curves(1:5); partial.completedPairs=5;
q=tankCalibrationPlotGrid(partial,6,5,.5);
assert(nnz(q.valid)==5&&nnz(strcmp(q.status,'Angle not calibrated'))==4);
q=tankCalibrationPlotGrid(r,4,5,.5,@(done,total)done<2);
assert(q.cancelled&&nnz(q.valid)==2);
disp('Calibration plot grid tests passed.');
end
