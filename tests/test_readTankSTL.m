function test_readTankSTL
% No built-in stlread or GUI needed.
root=fileparts(fileparts(mfilename('fullpath')));
[P,T]=readTankSTL(fullfile(root,'examples','rounded_tank.stl'));
mesh=prepareTankMesh(P,T);
assert(size(mesh.P,1)==514 && size(mesh.T,1)==1024);
assert(abs(mesh.capacity-1.609949874635883)<1e-10);
% Binary fixture with a misleading "solid" header.
name=[tempname '.stl'];
cleanup=onCleanup(@()delete(name)); %#ok<NASGU>
fid=fopen(name,'wb','ieee-le'); assert(fid>=0);
header=zeros(1,80,'uint8'); header(1:5)=uint8('solid');
fwrite(fid,header,'uint8'); fwrite(fid,1,'uint32');
expected=[0 0 0;1 0 0;0 1 0];
fwrite(fid,[0 0 1 reshape(expected.',1,[])],'single');
fwrite(fid,0,'uint16'); fclose(fid);
[p,t]=readTankSTL(name);
assert(isequal(p,expected)&&isequal(t,[1 2 3]));
% Truncated binary must fail.
fid=fopen(name,'wb'); fwrite(fid,header,'uint8'); fclose(fid);
mustFail(name);
% ASCII scientific notation and CRLF.
fid=fopen(name,'wb');
fprintf(fid,['solid test\r\nfacet normal 0 0 1\r\nouter loop\r\n' ...
    'vertex 0 0 0\r\nvertex +1e0 0 0\r\nvertex 0 1.0E+0 0\r\n' ...
    'endloop\r\nendfacet\r\nendsolid test\r\n']); fclose(fid);
[p,t]=readTankSTL(name);
assert(isequal(p,expected)&&isequal(t,[1 2 3]));
fid=fopen(name,'wb');
fprintf(fid,'solid invalid\nfacet normal 0 0 1\nouter loop\nvertex 0 0 0\nendloop\nendfacet\nendsolid invalid\n');
fclose(fid); mustFail(name);
disp('STL reader tests passed.');
end
function mustFail(name)
failed=false;
try, readTankSTL(name); catch err
    failed=strncmp(err.identifier,'readTankSTL:',12);
end
assert(failed);
end
