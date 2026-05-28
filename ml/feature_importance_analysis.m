function importance = feature_importance_analysis(models, target)
%FEATURE_IMPORTANCE_ANALYSIS Permutation importance for the selected target.

if nargin < 2
    target = 'PCE_percent';
end
T = models.validDataset;
idx = models.split.testIdx;
y = T.(target)(idx);
base = predict_regression_models(models, T(idx,:), target, 'forest');
baseRmse = sqrt(mean((base - y).^2));

scores = zeros(numel(models.features),1);
for j = 1:numel(models.features)
    Tp = T(idx,:);
    perm = randperm(height(Tp));
    Tp.(models.features{j}) = Tp.(models.features{j})(perm);
    yp = predict_regression_models(models, Tp, target, 'forest');
    scores(j) = sqrt(mean((yp - y).^2)) - baseRmse;
end
[scores, order] = sort(scores, 'descend');
importance = table(models.features(order).', scores, 'VariableNames', {'feature','permutation_RMSE_increase'});
end
