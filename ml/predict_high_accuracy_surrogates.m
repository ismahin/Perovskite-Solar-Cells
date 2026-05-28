function yhat = predict_high_accuracy_surrogates(models, T, target, method)
%PREDICT_HIGH_ACCURACY_SURROGATES Predict using v2 surrogate model.

if nargin < 4, method = 'stacked'; end
[X, ~] = build_surrogate_features(T, models.transform);
targetModel = models.target.(target);
switch method
    case 'stacked'
        P = [local_predict(targetModel, X, 'ridge'), local_predict(targetModel, X, 'forest'), ...
            local_predict(targetModel, X, 'boosted'), local_predict(targetModel, X, 'knn')];
        yhat = [ones(size(P,1),1), P] * targetModel.stackWeights;
    otherwise
        yhat = local_predict(targetModel, X, method);
end
end

function yh = local_predict(targetModel, X, method)
switch method
    case 'ridge'
        yh = [ones(size(X,1),1), X] * targetModel.ridge.beta;
    case 'forest'
        P = zeros(size(X,1), numel(targetModel.forest.trees));
        for i = 1:numel(targetModel.forest.trees), P(:,i) = predict_tree(targetModel.forest.trees{i}, X); end
        yh = mean(P,2);
    case 'boosted'
        yh = targetModel.boosted.base * ones(size(X,1),1);
        for i = 1:numel(targetModel.boosted.trees), yh = yh + targetModel.boosted.lr * predict_tree(targetModel.boosted.trees{i}, X); end
    case 'knn'
        yh = zeros(size(X,1),1);
        for i = 1:size(X,1)
            d = sum((targetModel.knn.X - X(i,:)).^2,2);
            [~, ord] = sort(d, 'ascend');
            k = min(targetModel.knn.k, numel(ord));
            w = 1 ./ max(d(ord(1:k)), 1e-8);
            yh(i) = sum(w .* targetModel.knn.y(ord(1:k))) / sum(w);
        end
    otherwise
        error('Unknown method %s', method);
end
end

function yhat = predict_tree(tree, X)
yhat = tree.pred * ones(size(X,1),1);
if tree.isLeaf || isempty(tree.feature), return; end
left = X(:,tree.feature) <= tree.threshold;
yhat(left) = predict_tree(tree.left, X(left,:));
yhat(~left) = predict_tree(tree.right, X(~left,:));
end
