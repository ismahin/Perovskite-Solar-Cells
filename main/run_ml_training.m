function mlout = run_ml_training(projectRoot, dataset)
%RUN_ML_TRAINING Train and evaluate custom base-MATLAB ML models.

if nargin < 1
    projectRoot = fileparts(fileparts(mfilename('fullpath')));
end
addpath(fullfile(projectRoot,'src'));
addpath(fullfile(projectRoot,'ml'));
addpath(fullfile(projectRoot,'figures'));
params = default_device_params();
rng(params.randomSeed);

if nargin < 2 || isempty(dataset)
    dataset = readtable(fullfile(projectRoot,'full_outputs','final_dataset.csv'));
end

models = train_regression_models(dataset, params);
performance = evaluate_ml_models(models);
importance = feature_importance_analysis(models, 'PCE_percent');
mlout.models = models;
mlout.performance = performance;
mlout.importance = importance;

outDir = fullfile(projectRoot,'results','ml');
if ~exist(outDir,'dir'), mkdir(outDir); end
save(fullfile(outDir,'trained_models.mat'), 'models');
writetable(performance, fullfile(outDir,'ml_model_performance.csv'));
writetable(importance, fullfile(outDir,'feature_importance.csv'));
writetable(performance, fullfile(projectRoot,'results','tables','Table_5_ml_model_performance.csv'));
writetable(importance, fullfile(projectRoot,'results','tables','Table_6_feature_importance.csv'));

plot_feature_importance(importance, fullfile(projectRoot,'results','figures'), 'Figure_10_feature_importance');
plot_optimization_results([], models, fullfile(projectRoot,'results','figures'), 'Figure_9_predicted_vs_simulated_pce');
end
