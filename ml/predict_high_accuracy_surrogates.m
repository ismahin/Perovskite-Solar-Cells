function yhat = predict_high_accuracy_surrogates(models, T, target, method)
%PREDICT_HIGH_ACCURACY_SURROGATES Predict using the v2 Random Forest model.

if nargin < 4
    method = 'forest';
end
if ~strcmpi(method, 'forest')
    error('Only Random Forest prediction is supported. Requested method: %s', method);
end

[X, ~] = build_surrogate_features(T, models.transform);
targetModel = models.target.(target);
P = zeros(size(X,1), numel(targetModel.forest.trees));
for i = 1:numel(targetModel.forest.trees)
    P(:,i) = predict_tree(targetModel.forest.trees{i}, X);
end
yhat = mean(P, 2);
end

function yhat = predict_tree(tree, X)
yhat = tree.pred * ones(size(X,1),1);
if tree.isLeaf || isempty(tree.feature)
    return;
end
left = X(:,tree.feature) <= tree.threshold;
yhat(left) = predict_tree(tree.left, X(left,:));
yhat(~left) = predict_tree(tree.right, X(~left,:));
end
