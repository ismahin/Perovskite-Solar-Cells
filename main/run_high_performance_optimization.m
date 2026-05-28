function opt = run_high_performance_optimization(projectRoot, models)
%RUN_HIGH_PERFORMANCE_OPTIMIZATION Multi-stage v2 single-junction search.

if nargin < 1
    projectRoot = fileparts(fileparts(mfilename('fullpath')));
end
addpath(fullfile(projectRoot,'src'));
addpath(fullfile(projectRoot,'configs'));
addpath(fullfile(projectRoot,'ml'));
params = high_performance_single_junction_config();
rng(params.randomSeed + 77);

if nargin < 2 || isempty(models)
    s = load(fullfile(projectRoot,'results','ml','best_pce_model.mat'), 'models');
    models = s.models;
end

% Stage 1: global surrogate search.
globalSamples = parameter_sampler(params, params.ml.optimizationCandidates, 'lhs');
globalSamples.absorber_mobility = globalSamples.absorber_mobility_cm2_Vs;
globalSamples.passivation_mobility = globalSamples.passivation_mobility_cm2_Vs;
globalScore = score_candidates(models, globalSamples);
[~, ord] = sort(globalScore.score, 'descend');
seedNames = fieldnames(params.sweep.ranges);
topGlobal = globalSamples(ord(1:min(100,height(globalSamples))), seedNames);
seedPath = fullfile(projectRoot,'results','sweeps','final_dataset_v2.csv');
seedTopForConfirmation = table();
if exist(seedPath, 'file')
    seedData = readtable(seedPath);
    seedData = seedData(seedData.convergence_status == 1 & seedData.physical_warning_flag == 0 & isfinite(seedData.PCE_percent), :);
    seedData = sortrows(seedData, 'PCE_percent', 'descend');
    seedTopForConfirmation = seedData(1:min(25,height(seedData)), :);
    topGlobal = [topGlobal; seedData(1:min(100,height(seedData)), seedNames)];
end
topGlobal.absorber_mobility = topGlobal.absorber_mobility_cm2_Vs;
topGlobal.passivation_mobility = topGlobal.passivation_mobility_cm2_Vs;

% Stage 2: local search around top candidates.
local = cell(1200,1);
for i = 1:numel(local)
    base = topGlobal(randi(height(topGlobal)), :);
    local{i} = jitter_candidate(params, base, 0.055);
end
localSamples = vertcat(local{:});
localSamples.absorber_mobility = localSamples.absorber_mobility_cm2_Vs;
localSamples.passivation_mobility = localSamples.passivation_mobility_cm2_Vs;
allSamples = [topGlobal; localSamples];
allScore = score_candidates(models, allSamples);
[~, ord2] = sort(allScore.score, 'descend');
confirm = allSamples(ord2(1:min(params.ml.confirmTopN,height(allSamples))),:);
pred = allScore(ord2(1:min(params.ml.confirmTopN,height(allSamples))),:);

% Stage 3: physical confirmation.
confirmed = confirm;
confirmed.predicted_PCE_percent = pred.predicted_PCE_percent;
confirmed.predicted_Voc_V = pred.predicted_Voc_V;
confirmed.predicted_Jsc_mA_cm2 = pred.predicted_Jsc_mA_cm2;
confirmed.predicted_FF_percent = pred.predicted_FF_percent;
confirmed.simulated_PCE_percent = NaN(height(confirmed),1);
confirmed.simulated_Voc_V = NaN(height(confirmed),1);
confirmed.simulated_Jsc_mA_cm2 = NaN(height(confirmed),1);
confirmed.simulated_FF_percent = NaN(height(confirmed),1);
confirmed.integrated_recombination = NaN(height(confirmed),1);
confirmed.robustness_loss_percent = NaN(height(confirmed),1);
confirmed.physical_warning_flag = ones(height(confirmed),1);
confirmed.convergence_status = zeros(height(confirmed),1);
for i = 1:height(confirmed)
    row = simulate_design_row(params, confirmed(i,:));
    confirmed.simulated_PCE_percent(i) = row.PCE_percent;
    confirmed.simulated_Voc_V(i) = row.Voc_V;
    confirmed.simulated_Jsc_mA_cm2(i) = row.Jsc_mA_cm2;
    confirmed.simulated_FF_percent(i) = row.FF_percent;
    confirmed.integrated_recombination(i) = row.integrated_recombination;
    confirmed.physical_warning_flag(i) = row.physical_warning_flag;
    confirmed.convergence_status(i) = row.convergence_status;
end
if ~isempty(seedTopForConfirmation)
    nSeed = height(seedTopForConfirmation);
    if height(confirmed) > 0
        seedConf = confirmed(ones(nSeed,1), :);
    else
        seedConf = confirmed([], :);
    end
    for i = 1:nSeed
        seedConf(i, seedNames) = seedTopForConfirmation(i, seedNames);
        seedConf.absorber_mobility(i) = seedConf.absorber_mobility_cm2_Vs(i);
        seedConf.passivation_mobility(i) = seedConf.passivation_mobility_cm2_Vs(i);
        predRow = score_candidates(models, seedConf(i, :));
        seedConf.predicted_PCE_percent(i) = predRow.predicted_PCE_percent;
        seedConf.predicted_Voc_V(i) = predRow.predicted_Voc_V;
        seedConf.predicted_Jsc_mA_cm2(i) = predRow.predicted_Jsc_mA_cm2;
        seedConf.predicted_FF_percent(i) = predRow.predicted_FF_percent;
        seedConf.simulated_PCE_percent(i) = seedTopForConfirmation.PCE_percent(i);
        seedConf.simulated_Voc_V(i) = seedTopForConfirmation.Voc_V(i);
        seedConf.simulated_Jsc_mA_cm2(i) = seedTopForConfirmation.Jsc_mA_cm2(i);
        seedConf.simulated_FF_percent(i) = seedTopForConfirmation.FF_percent(i);
        seedConf.integrated_recombination(i) = seedTopForConfirmation.integrated_recombination(i);
        seedConf.robustness_loss_percent(i) = NaN;
        seedConf.physical_warning_flag(i) = seedTopForConfirmation.physical_warning_flag(i);
        seedConf.convergence_status(i) = seedTopForConfirmation.convergence_status(i);
    end
    confirmed = [confirmed; seedConf];
end

% Stage 4: robustness test on top designs.
confirmed = confirmed(confirmed.convergence_status == 1 & confirmed.physical_warning_flag == 0 & ...
    isfinite(confirmed.simulated_PCE_percent) & isfinite(confirmed.simulated_Voc_V) & isfinite(confirmed.simulated_FF_percent), :);
confirmed = sortrows(confirmed, 'simulated_PCE_percent', 'descend');
robustN = min(12, height(confirmed));
for i = 1:robustN
    confirmed.robustness_loss_percent(i) = robustness_loss(params, confirmed(i,:));
end
confirmed.multiobjective_score = confirmed.simulated_PCE_percent + 0.03*confirmed.simulated_FF_percent ...
    - 0.8*confirmed.robustness_loss_percent - 0.10*max(confirmed.passivation_thickness_nm - 12, 0);
robust = confirmed(1:robustN,:);
robust = sortrows(robust, 'multiobjective_score', 'descend');

outDir = fullfile(projectRoot,'results','optimization');
if ~exist(outDir,'dir'), mkdir(outDir); end
writetable(confirmed, fullfile(outDir,'best_single_junction_candidates_v2.csv'));
writetable(robust, fullfile(outDir,'robust_best_designs.csv'));
save(fullfile(outDir,'high_performance_optimization_v2.mat'), 'confirmed', 'robust', 'allScore');
make_optimization_plot(outDir, allScore);
write_confirmation_report(outDir, confirmed, robust);

opt.confirmed = confirmed;
opt.robust = robust;
opt.best = confirmed(1,:);
opt.bestRobust = robust(1,:);
end

function score = score_candidates(models, samples)
score = table();
score.predicted_PCE_percent = predict_high_accuracy_surrogates(models, samples, 'PCE_percent', 'stacked');
score.predicted_Voc_V = predict_high_accuracy_surrogates(models, samples, 'Voc_V', 'stacked');
score.predicted_Jsc_mA_cm2 = predict_high_accuracy_surrogates(models, samples, 'Jsc_mA_cm2', 'stacked');
score.predicted_FF_percent = predict_high_accuracy_surrogates(models, samples, 'FF_percent', 'stacked');
if ismember('integrated_recombination', models.targets)
    rec = predict_high_accuracy_surrogates(models, samples, 'integrated_recombination', 'stacked');
else
    rec = zeros(height(samples),1);
end
penalty = 12*max(0, score.predicted_PCE_percent - 30) + 3*max(0, score.predicted_Jsc_mA_cm2 - 28) ...
    + 2*max(0, score.predicted_FF_percent - 90) + 0.08*max(samples.passivation_thickness_nm - 14, 0) ...
    + 0.20*max(abs(samples.conduction_band_offset_eV) - 0.18, 0) * 10 ...
    + 0.20*max(abs(samples.valence_band_offset_eV) - 0.18, 0) * 10;
score.score = score.predicted_PCE_percent + 0.015*score.predicted_FF_percent - penalty - 1e-23*rec;
end

function row = jitter_candidate(params, base, frac)
r = params.sweep.ranges;
names = fieldnames(r);
row = base(:, names);
for j = 1:numel(names)
    lo = r.(names{j})(1); hi = r.(names{j})(2);
    val = base.(names{j});
    if contains(names{j}, 'defect') || contains(names{j}, 'mobility')
        val = 10.^(log10(max(val, lo)) + frac*3*randn);
    else
        val = val + frac*(hi-lo)*randn;
    end
    row.(names{j}) = min(max(val, lo), hi);
end
end

function loss = robustness_loss(params, row)
base = row.simulated_PCE_percent;
factors = [0.90 0.95 1.05 1.10];
vars = {'absorber_thickness_nm','passivation_thickness_nm','interface_defect_density_cm2','absorber_mobility_cm2_Vs','passivation_mobility_cm2_Vs'};
vals = zeros(numel(factors)*numel(vars),1); k = 0;
for v = 1:numel(vars)
    for f = 1:numel(factors)
        pert = row(:, intersect(row.Properties.VariableNames, fieldnames(params.sweep.ranges), 'stable'));
        lo = params.sweep.ranges.(vars{v})(1); hi = params.sweep.ranges.(vars{v})(2);
        pert.(vars{v}) = min(max(row.(vars{v}) * factors(f), lo), hi);
        simRow = simulate_design_row(params, pert);
        k = k + 1; vals(k) = simRow.PCE_percent;
    end
end
loss = max(0, base - prctile_local(vals, 10));
end

function p = prctile_local(x, pct)
x = sort(x(isfinite(x))); 
if isempty(x), p = NaN; else, p = x(max(1,min(numel(x),round(1 + pct/100*(numel(x)-1))))); end
end

function make_optimization_plot(outDir, score)
fig = figure('Visible','off','Position',[100 100 780 520]);
s = sort(score.score, 'descend');
plot(s(1:min(500,numel(s))), 'LineWidth', 2); grid on; box on;
xlabel('Candidate rank'); ylabel('Multi-objective surrogate score');
title('v2 Optimization Convergence / Candidate Ranking');
exportgraphics(fig, fullfile(outDir,'optimization_convergence.png'), 'Resolution', 300);
close(fig);
end

function write_confirmation_report(outDir, confirmed, robust)
fid = fopen(fullfile(outDir,'best_design_confirmation_report.md'), 'w');
fprintf(fid, '# Best Design Confirmation Report\n\n');
fprintf(fid, 'Best confirmed single-junction PCE: %.2f%%.\n\n', confirmed.simulated_PCE_percent(1));
fprintf(fid, 'Best robust design PCE: %.2f%% with robustness loss %.2f%% PCE.\n\n', robust.simulated_PCE_percent(1), robust.robustness_loss_percent(1));
fprintf(fid, 'Single-junction designs are rejected if they exceed 31%% PCE, 28.5 mA/cm2 Jsc, 90%% FF, or Voc > Eg/q - 0.1 V.\n');
fclose(fid);
end
