function yhat = predict_regression_models(models, Xraw, target, method)
%PREDICT_REGRESSION_MODELS Predict with custom base-MATLAB models.

if istable(Xraw)
    X = table2array(Xraw(:,models.features));
else
    X = Xraw;
end
for j = 1:numel(models.features)
    if contains(models.features{j}, 'defect') || contains(models.features{j}, 'mobility')
        X(:,j) = log10(max(X(:,j), eps));
    end
end
Xn = (X - models.transform.mu) ./ models.transform.sig;

if nargin < 4
    method = 'forest';
end
m = models.target.(target).(method);
switch lower(method)
    case 'linear'
        yhat = [ones(size(Xn,1),1), Xn] * m.beta;
    case 'forest'
        allPred = zeros(size(Xn,1), numel(m.trees));
        for i = 1:numel(m.trees)
            allPred(:,i) = local_predict_tree(m.trees{i}, Xn);
        end
        yhat = mean(allPred, 2);
    case 'boosted'
        yhat = m.base * ones(size(Xn,1),1);
        for i = 1:numel(m.stumps)
            yhat = yhat + m.lr * local_predict_tree(m.stumps{i}, Xn);
        end
    otherwise
        error('Unknown model method: %s', method);
end
end

function yhat = local_predict_tree(tree, X)
yhat = tree.pred * ones(size(X,1),1);
if tree.isLeaf || isempty(tree.feature)
    return;
end
left = X(:,tree.feature) <= tree.threshold;
yhat(left) = local_predict_tree(tree.left, X(left,:));
yhat(~left) = local_predict_tree(tree.right, X(~left,:));
end
