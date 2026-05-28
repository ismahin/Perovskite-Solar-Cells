function mesh = build_device_mesh(params)
%BUILD_DEVICE_MESH Create a layer-aware 1D finite-volume mesh.

db = material_database(params);
dx = params.mesh.defaultDx_nm * 1e-9;

names = {'FTO','TiO2','Perovskite3D'};
thick_nm = [params.geometry.FTO_nm, params.geometry.TiO2_nm, params.geometry.absorber_nm];
if params.usePassivation && params.geometry.passivation_nm > 0
    names{end+1} = 'Passivation2D';
    thick_nm(end+1) = params.geometry.passivation_nm;
end
names = [names, {'Spiro','Au'}];
thick_nm = [thick_nm, params.geometry.Spiro_nm, params.geometry.Au_nm];

x = [];
layerIndex = [];
layerName = {};
edges_m = [0 cumsum(thick_nm) * 1e-9];
for i = 1:numel(names)
    n = max(2, ceil(thick_nm(i) * 1e-9 / dx));
    localEdges = linspace(edges_m(i), edges_m(i+1), n + 1);
    localCenters = 0.5 * (localEdges(1:end-1) + localEdges(2:end));
    x = [x, localCenters]; %#ok<AGROW>
    layerIndex = [layerIndex, i * ones(1, n)]; %#ok<AGROW>
    layerName = [layerName, repmat(names(i), 1, n)]; %#ok<AGROW>
end

N = numel(x);
mesh.x = x(:);
mesh.dx = gradient(mesh.x);
mesh.N = N;
mesh.layerIndex = layerIndex(:);
mesh.layerName = layerName(:);
mesh.layerNames = names;
mesh.layerEdges_m = edges_m(:);
mesh.totalThickness_m = edges_m(end);

fields = {'Eg_eV','chi_eV','epsRel','eps','muN','muP','Dn','Dp','ND','NA','Nt','ni','tauN','tauP','alpha'};
for f = 1:numel(fields)
    mesh.(fields{f}) = zeros(N,1);
end
for i = 1:numel(names)
    mat = db.(names{i});
    idx = mesh.layerIndex == i;
    for f = 1:numel(fields)
        mesh.(fields{f})(idx) = mat.(fields{f});
    end
end

mesh.isAbsorber = strcmp(mesh.layerName, 'Perovskite3D');
mesh.isPassivation = strcmp(mesh.layerName, 'Passivation2D');
mesh.isActive = mesh.isAbsorber | mesh.isPassivation;
end
