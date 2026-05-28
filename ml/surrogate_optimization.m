function opt = surrogate_optimization(models, params)
%SURROGATE_OPTIMIZATION Random global search over surrogate, then caller confirms.

samples = parameter_sampler(params, params.ml.optimizationCandidates, 'lhs');
samples.absorber_mobility = samples.absorber_mobility_cm2_Vs;
samples.passivation_mobility = samples.passivation_mobility_cm2_Vs;
predPCE = predict_regression_models(models, samples, 'PCE_percent', 'forest');
predVoc = predict_regression_models(models, samples, 'Voc_V', 'forest');
predJsc = predict_regression_models(models, samples, 'Jsc_mA_cm2', 'forest');
predFF = predict_regression_models(models, samples, 'FF_percent', 'forest');

penalty = zeros(height(samples),1);
penalty = penalty + 20 * max(0, 0.85 - predVoc);
penalty = penalty + 4 * max(0, 18 - predJsc);
penalty = penalty + 2 * max(0, 55 - predFF);
penalty = penalty + 0.08 * max(0, samples.passivation_thickness_nm - 30);
score = predPCE - penalty;

[~, order] = sort(score, 'descend');
topN = min(params.ml.confirmTopN, numel(order));
top = samples(order(1:topN),:);
top.predicted_PCE_percent = predPCE(order(1:topN));
top.predicted_Voc_V = predVoc(order(1:topN));
top.predicted_Jsc_mA_cm2 = predJsc(order(1:topN));
top.predicted_FF_percent = predFF(order(1:topN));
top.surrogate_score = score(order(1:topN));

opt.allCandidates = samples;
opt.predictedPCE = predPCE;
opt.score = score;
opt.topCandidates = top;
end
