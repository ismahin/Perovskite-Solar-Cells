function optout = run_global_optimization(projectRoot, models)
%RUN_GLOBAL_OPTIMIZATION Optimize surrogate then confirm candidates physically.

if nargin < 1
    projectRoot = fileparts(fileparts(mfilename('fullpath')));
end
addpath(fullfile(projectRoot,'src'));
addpath(fullfile(projectRoot,'ml'));
addpath(fullfile(projectRoot,'figures'));
params = default_device_params();
rng(params.randomSeed + 5);

if nargin < 2 || isempty(models)
    s = load(fullfile(projectRoot,'results','ml','trained_models.mat'), 'models');
    models = s.models;
end

opt = surrogate_optimization(models, params);
confirmed = opt.topCandidates;
confirmed.simulated_PCE_percent = NaN(height(confirmed),1);
confirmed.simulated_Voc_V = NaN(height(confirmed),1);
confirmed.simulated_Jsc_mA_cm2 = NaN(height(confirmed),1);
confirmed.simulated_FF_percent = NaN(height(confirmed),1);
confirmed.surrogate_simulator_delta_PCE = NaN(height(confirmed),1);

for i = 1:height(confirmed)
    p = apply_design_params(params, confirmed(i,:));
    sim = solve_jv_curve(p);
    confirmed.simulated_PCE_percent(i) = sim.metrics.PCE_percent;
    confirmed.simulated_Voc_V(i) = sim.metrics.Voc_V;
    confirmed.simulated_Jsc_mA_cm2(i) = sim.metrics.Jsc_mA_cm2;
    confirmed.simulated_FF_percent(i) = sim.metrics.FF_percent;
    confirmed.surrogate_simulator_delta_PCE(i) = confirmed.predicted_PCE_percent(i) - sim.metrics.PCE_percent;
end
[~, order] = sort(confirmed.simulated_PCE_percent, 'descend');
confirmed = confirmed(order,:);

optout.surrogate = opt;
optout.confirmedCandidates = confirmed;
optout.best = confirmed(1,:);

outDir = fullfile(projectRoot,'results','optimization');
if ~exist(outDir,'dir'), mkdir(outDir); end
save(fullfile(outDir,'optimization_results.mat'), 'optout');
writetable(confirmed, fullfile(outDir,'best_design_candidates.csv'));
writetable(confirmed, fullfile(projectRoot,'results','tables','Table_4_best_10_simulated_device_configurations.csv'));
plot_optimization_results(optout, models, fullfile(projectRoot,'results','figures'), 'Figure_11_optimization_convergence');
end
