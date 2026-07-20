function metrics = perovskite_simulink_runner(projectRoot)
%PEROVSKITE_SIMULINK_RUNNER Execute the MATLAB PSC simulator for Simulink.
% The Simulink model calls this function from its InitFcn callback. Results
% are saved under results/simulink and exported to base-workspace variables
% so Display and To Workspace blocks can show the latest run.

if nargin < 1 || isempty(projectRoot)
    thisFile = mfilename('fullpath');
    projectRoot = fileparts(fileparts(thisFile));
end

addpath(fullfile(projectRoot, 'src'));
addpath(fullfile(projectRoot, 'configs'));
addpath(fullfile(projectRoot, 'ml'));
addpath(fullfile(projectRoot, 'figures'));

params = high_performance_single_junction_config();
candidatePath = fullfile(projectRoot, 'results', 'optimization', 'best_single_junction_candidates_v2.csv');
if exist(candidatePath, 'file')
    candidates = readtable(candidatePath);
    design = candidates(1, :);
else
    design = default_design_row(params);
end

params = apply_design_params(params, design);
sim = solve_jv_curve(params);
profile0 = sim.profiles{1};

metrics = sim.metrics;
metrics.absorber_thickness_nm = params.geometry.absorber_nm;
metrics.passivation_thickness_nm = params.geometry.passivation_nm;
metrics.interface_defect_density_cm2 = params.passivation.interfaceDefectDensity_cm2;
metrics.CBO_eV = params.passivation.CBO_eV;
metrics.VBO_eV = params.passivation.VBO_eV;
metrics.generation_current_mA_cm2 = profile0.optical.generatedJ_mA_cm2;
metrics.collection_efficiency = profile0.collectionEfficiency;
metrics.integrated_recombination_m2s = profile0.recombination.integrated_m2s;
metrics.Rs_ohm_m2 = profile0.Rs_ohm_m2;
metrics.Rsh_ohm_m2 = profile0.Rsh_ohm_m2;
metrics.timestamp = string(datetime('now'));

outDir = fullfile(projectRoot, 'results', 'simulink');
if ~exist(outDir, 'dir')
    mkdir(outDir);
end

jv = table(sim.voltage_V, sim.current_mA_cm2, ...
    'VariableNames', {'Voltage_V', 'Current_mA_cm2'});
summary = struct2table(rmfield(metrics, 'warnings'), 'AsArray', true);

save(fullfile(outDir, 'perovskite_simulink_results.mat'), 'sim', 'metrics', 'design', 'params');
writetable(summary, fullfile(outDir, 'perovskite_simulink_summary.csv'));
writetable(jv, fullfile(outDir, 'perovskite_simulink_jv_curve.csv'));

assignin('base', 'sim_PCE_percent', metrics.PCE_percent);
assignin('base', 'sim_Voc_V', metrics.Voc_V);
assignin('base', 'sim_Jsc_mA_cm2', metrics.Jsc_mA_cm2);
assignin('base', 'sim_FF_percent', metrics.FF_percent);
assignin('base', 'sim_generation_current_mA_cm2', metrics.generation_current_mA_cm2);
assignin('base', 'sim_collection_efficiency', metrics.collection_efficiency);
assignin('base', 'sim_integrated_recombination_m2s', metrics.integrated_recombination_m2s);
assignin('base', 'sim_absorber_thickness_nm', metrics.absorber_thickness_nm);
assignin('base', 'sim_passivation_thickness_nm', metrics.passivation_thickness_nm);
assignin('base', 'sim_interface_defect_density_cm2', metrics.interface_defect_density_cm2);
assignin('base', 'sim_CBO_eV', metrics.CBO_eV);
assignin('base', 'sim_VBO_eV', metrics.VBO_eV);
assignin('base', 'sim_Rs_ohm_m2', metrics.Rs_ohm_m2);
assignin('base', 'sim_Rsh_ohm_m2', metrics.Rsh_ohm_m2);
assignin('base', 'sim_Vmp_V', metrics.Vmp_V);
assignin('base', 'sim_Jmp_mA_cm2', metrics.Jmp_mA_cm2);
assignin('base', 'sim_metrics', metrics);
assignin('base', 'sim_jv_curve', jv);
end

function design = default_design_row(params)
design = table();
design.absorber_thickness_nm = params.geometry.absorber_nm;
design.passivation_thickness_nm = params.geometry.passivation_nm;
design.absorber_defect_density_cm3 = params.absorber.defectDensity_cm3;
design.passivation_defect_density_cm3 = params.passivation.defectDensity_cm3;
design.interface_defect_density_cm2 = params.passivation.interfaceDefectDensity_cm2;
design.conduction_band_offset_eV = params.passivation.CBO_eV;
design.valence_band_offset_eV = params.passivation.VBO_eV;
design.absorber_mobility_cm2_Vs = params.absorber.mobility_cm2_Vs;
design.passivation_mobility_cm2_Vs = sqrt(params.passivation.muN_cm2_Vs * params.passivation.muP_cm2_Vs);
design.absorber_bandgap_eV = params.absorber.bandGap_eV;
end
