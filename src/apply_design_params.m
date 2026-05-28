function params = apply_design_params(params, row)
%APPLY_DESIGN_PARAMS Insert one sweep/optimization row into params.

params.geometry.absorber_nm = row.absorber_thickness_nm;
params.geometry.passivation_nm = row.passivation_thickness_nm;
params.passivation.thickness_nm = row.passivation_thickness_nm;
params.absorber.defectDensity_cm3 = row.absorber_defect_density_cm3;
params.passivation.defectDensity_cm3 = row.passivation_defect_density_cm3;
params.passivation.interfaceDefectDensity_cm2 = row.interface_defect_density_cm2;
params.passivation.CBO_eV = row.conduction_band_offset_eV;
params.passivation.VBO_eV = row.valence_band_offset_eV;
params.absorber.mobility_cm2_Vs = row.absorber_mobility_cm2_Vs;
params.passivation.muN_cm2_Vs = row.passivation_mobility_cm2_Vs;
params.passivation.muP_cm2_Vs = row.passivation_mobility_cm2_Vs;
if any(strcmp(row.Properties.VariableNames, 'absorber_bandgap_eV'))
    params.absorber.bandGap_eV = row.absorber_bandgap_eV;
end
params.usePassivation = row.passivation_thickness_nm > 0;
params = validate_physical_params(params);
end
