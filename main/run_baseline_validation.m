function baseline = run_baseline_validation(projectRoot)
%RUN_BASELINE_VALIDATION Compare unpassivated and 2D-passivated devices.

if nargin < 1
    projectRoot = fileparts(fileparts(mfilename('fullpath')));
end
addpath(fullfile(projectRoot,'src'));
addpath(fullfile(projectRoot,'figures'));

params = default_device_params();
rng(params.randomSeed);

unpass = params;
unpass.usePassivation = false;
unpass = validate_physical_params(unpass);
baseline.unpassivated = solve_jv_curve(unpass);
baseline.passivated = solve_jv_curve(params);

metrics = struct2table([baseline.unpassivated.metrics; baseline.passivated.metrics]);
metrics.device = ["3D only"; "2D/3D passivated"];
metrics = movevars(metrics, 'device', 'Before', 1);

outDir = fullfile(projectRoot,'results','baseline');
if ~exist(outDir,'dir'), mkdir(outDir); end
save(fullfile(outDir,'baseline_results.mat'), 'baseline', 'metrics');
writetable(metrics, fullfile(outDir,'baseline_metrics.csv'));
writetable(metrics, fullfile(projectRoot,'results','tables','Table_2_baseline_validation_results.csv'));

plot_jv_curves(baseline, fullfile(projectRoot,'results','figures'), 'Figure_3_baseline_jv');
plot_band_diagram(baseline.passivated.profiles{1}, fullfile(projectRoot,'results','figures'), 'Figure_2_band_alignment');
plot_recombination_profiles({baseline.unpassivated.profiles{1}, baseline.passivated.profiles{1}}, ...
    {'3D only','2D/3D'}, fullfile(projectRoot,'results','figures'), 'baseline_recombination_profiles');
end
