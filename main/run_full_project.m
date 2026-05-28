function outputs = run_full_project(mode)
%RUN_FULL_PROJECT Execute the complete thesis pipeline.

if nargin < 1
    mode = 'debug';
end
projectRoot = fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(projectRoot,'src'));
addpath(fullfile(projectRoot,'ml'));
addpath(fullfile(projectRoot,'figures'));

params = default_device_params();
rng(params.randomSeed);
fprintf('Running MATLAB 2D/3D perovskite thesis pipeline in %s mode.\n', mode);

baseline = run_baseline_validation(projectRoot);
if strcmpi(mode, 'final')
    dataset = run_parameter_sweep(projectRoot, params.sweep.finalCount, 'final');
else
    dataset = run_parameter_sweep(projectRoot, params.sweep.debugCount, 'debug');
end
mlout = run_ml_training(projectRoot, dataset);
optout = run_global_optimization(projectRoot, mlout.models);
artifacts = run_generate_figures_tables(projectRoot, baseline, dataset, mlout, optout);

outputs.baseline = baseline;
outputs.dataset = dataset;
outputs.ml = mlout;
outputs.optimization = optout;
outputs.artifacts = artifacts;
fprintf('Pipeline complete. Final report: %s\n', fullfile(projectRoot,'full_outputs','final_summary_report.md'));
end
