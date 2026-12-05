function test_meshVolumeAreas
% Compare batched wall integrals with independent contour-based sections.
P=[0 0 0;1 0 0;1 1 0;0 1 0;0 0 1;1 0 1;1 1 1;0 1 1];
F=[1 4 3 2;5 6 7 8;1 2 6 5;2 3 7 6;3 4 8 7;4 1 5 8];
T=[F(:,[1 2 3]);F(:,[1 3 4])];
hollow=prepareTankMesh([P;.25+.5*P],[T;T(:,[1 3 2])+8]);
[P,T]=readTankSTL(fullfile(fileparts(fileparts(mfilename('fullpath'))),'examples','rounded_tank.stl'));
rounded=prepareTankMesh(P,T);
meshes={steppedTankMesh,hollow,rounded,prepareTankMesh(P+1e6,T)};
normals=[0 0 1;1 0 0;1 2 -3;-2 -1 3];
for k=1:numel(meshes)
    mesh=meshes{k};
    for i=1:size(normals,1)
        n=normals(i,:).'; n=n/norm(n);
        projection=mesh.Q*n+mesh.anchor*n;
        % 73 planes force multiple working-array chunks on the rounded tank.
        hh=unique([linspace(min(projection)-.1,max(projection)+.1,73).';projection]);
        [V,A]=meshVolumeAreas(mesh,n,hh);
        for j=1:numel(hh)
            [~,a,v]=meshGeometry(mesh,n,hh(j),'both');
            assert(abs(V(j)-v)<2048*eps(mesh.capacity));
            assert(abs(A(j)-a)<2048*eps(mesh.scale^2));
        end
    end
end
[~,~,cancelled]=meshVolumeAreas(rounded,[0;0;1],linspace(-1,2,100),@()false);
assert(cancelled);
disp('Batched plane volume and area equivalence tests passed.');
end
