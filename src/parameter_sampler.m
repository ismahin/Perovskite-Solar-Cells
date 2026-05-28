function samples = parameter_sampler(params, n, mode)
%PARAMETER_SAMPLER Custom LHS plus optional grid anchors.

if nargin < 3
    mode = 'lhs';
end
ranges = params.sweep.ranges;
names = fieldnames(ranges);
p = numel(names);
U = zeros(n, p);

for j = 1:p
    U(:,j) = (randperm(n).' - rand(n,1)) / n;
end

samples = table();
for j = 1:p
    r = ranges.(names{j});
    if contains(names{j}, 'defect') || contains(names{j}, 'mobility')
        values = safe_numeric_utils('log_sample', r(1), r(2), U(:,j));
    else
        values = r(1) + U(:,j) * (r(2) - r(1));
    end
    samples.(names{j}) = values;
end

if strcmpi(mode, 'with_grid')
    anchors = local_grid_anchors(params);
    samples = [anchors; samples];
end
end

function anchors = local_grid_anchors(params)
absT = [250 450 650 850 1000].';
passT = [2 6 12 25 45].';
n = numel(absT) * numel(passT);
anchors = table();
[A, P] = ndgrid(absT, passT);
anchors.absorber_thickness_nm = A(:);
anchors.passivation_thickness_nm = P(:);
anchors.absorber_defect_density_cm3 = repmat(params.absorber.defectDensity_cm3, n, 1);
anchors.passivation_defect_density_cm3 = repmat(params.passivation.defectDensity_cm3, n, 1);
anchors.interface_defect_density_cm2 = repmat(params.passivation.interfaceDefectDensity_cm2, n, 1);
anchors.conduction_band_offset_eV = repmat(params.passivation.CBO_eV, n, 1);
anchors.valence_band_offset_eV = repmat(params.passivation.VBO_eV, n, 1);
anchors.absorber_mobility_cm2_Vs = repmat(params.absorber.mobility_cm2_Vs, n, 1);
anchors.passivation_mobility_cm2_Vs = repmat(sqrt(params.passivation.muN_cm2_Vs * params.passivation.muP_cm2_Vs), n, 1);
if isfield(params.sweep.ranges, 'absorber_bandgap_eV')
    anchors.absorber_bandgap_eV = repmat(params.absorber.bandGap_eV, n, 1);
end
end
