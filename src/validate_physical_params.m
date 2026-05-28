function params = validate_physical_params(params)
%VALIDATE_PHYSICAL_PARAMS Clamp impossible values and keep warnings explicit.

params.validationWarnings = {};
params = clampField(params, 'geometry', 'absorber_nm', 50, 2000);
params = clampField(params, 'geometry', 'passivation_nm', 0, 100);
params = clampField(params, 'absorber', 'defectDensity_cm3', 1e8, 1e20);
params = clampField(params, 'passivation', 'defectDensity_cm3', 1e6, 1e20);
params = clampField(params, 'passivation', 'interfaceDefectDensity_cm2', 1e6, 1e16);
params = clampField(params, 'passivation', 'muN_cm2_Vs', 1e-8, 1e3);
params = clampField(params, 'passivation', 'muP_cm2_Vs', 1e-8, 1e3);
params = clampField(params, 'absorber', 'mobility_cm2_Vs', 1e-5, 1e3);

if ~params.usePassivation
    params.geometry.passivation_nm = 0;
    params.passivation.thickness_nm = 0;
end
end

function params = clampField(params, group, field, lo, hi)
v = params.(group).(field);
if v < lo || v > hi || ~isfinite(v)
    params.validationWarnings{end+1} = sprintf('%s.%s clamped from %.3g to valid range [%.3g, %.3g].', group, field, v, lo, hi);
    params.(group).(field) = min(max(v, lo), hi);
end
end
