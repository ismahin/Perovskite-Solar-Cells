function mlout = train_high_accuracy_surrogates(projectRoot, dataset)
%TRAIN_HIGH_ACCURACY_SURROGATES Train v2 stacked surrogate models.

if nargin < 1
    projectRoot = fileparts(fileparts(mfilename('fullpath')));
end
addpath(fullfile(projectRoot,'ml'));
addpath(fullfile(projectRoot,'src'));
if nargin < 2 || isempty(dataset)
    dataset = readtable(fullfile(projectRoot,'results','sweeps','final_dataset_v2.csv'));
end

T = dataset(dataset.convergence_status == 1 & dataset.physical_warning_flag == 0 & isfinite(dataset.PCE_percent), :);
rng(244);
[X, featureNames, transform] = build_surrogate_features(T);
targets = {'PCE_percent','Voc_V','Jsc_mA_cm2','FF_percent','integrated_recombination','recombination_loss_score'};
targets = targets(ismember(targets, T.Properties.VariableNames));

n = height(T);
idx = randperm(n);
nTest = max(1, round(0.10*n));
nVal = max(1, round(0.10*n));
testIdx = idx(1:nTest);
valIdx = idx(nTest+1:nTest+nVal);
trainIdx = idx(nTest+nVal+1:end);

models.dataset = T;
models.features = featureNames;
models.transform = transform;
models.targets = targets;
models.split.trainIdx = trainIdx;
models.split.validationIdx = valIdx;
models.split.testIdx = testIdx;

rows = {};
for t = 1:numel(targets)
    y = T.(targets{t});
    yTrain = y(trainIdx);
    targetModel.ridge = local_ridge(X(trainIdx,:), yTrain, 1e-4);
    targetModel.forest = local_forest(X(trainIdx,:), yTrain, 110, 8, max(4, round(0.006*numel(trainIdx))));
    targetModel.boosted = local_boosted(X(trainIdx,:), yTrain, 160, 0.045);
    targetModel.knn = local_knn(X(trainIdx,:), yTrain, 18);
    targetModel.stackWeights = fit_stack(targetModel, X(valIdx,:), y(valIdx));
    models.target.(targets{t}) = targetModel;
    for split = ["validation","test"]
        if split == "validation", ii = valIdx; else, ii = testIdx; end
        for method = ["ridge","forest","boosted","knn","stacked"]
            yh = predict_high_accuracy_surrogates(models, T(ii,:), targets{t}, char(method));
            rows(end+1,:) = metric_row(targets{t}, char(method), char(split), y(ii), yh); %#ok<AGROW>
        end
    end
end

comparison = cell2table(rows, 'VariableNames', {'target','model','split','R2','RMSE','MAE','MAPE_percent'});
mlout.models = models;
mlout.comparison = comparison;

outDir = fullfile(projectRoot,'results','ml');
if ~exist(outDir,'dir'), mkdir(outDir); end
save(fullfile(outDir,'best_pce_model.mat'), 'models');
writetable(comparison, fullfile(outDir,'model_comparison_v2.csv'));
write_ml_summary(projectRoot, comparison);
make_ml_plots(projectRoot, models, comparison);
end

function model = local_ridge(X, y, lambda)
X1 = [ones(size(X,1),1), X];
model.beta = (X1' * X1 + lambda * eye(size(X1,2))) \ (X1' * y);
end

function forest = local_forest(X, y, nTrees, maxDepth, minLeaf)
forest.trees = cell(nTrees,1);
n = size(X,1); mtry = max(3, round(sqrt(size(X,2))));
for i = 1:nTrees
    boot = randi(n,n,1);
    forest.trees{i} = build_tree(X(boot,:), y(boot), maxDepth, minLeaf, mtry);
end
end

function boosted = local_boosted(X, y, rounds, lr)
boosted.base = mean(y); boosted.lr = lr; boosted.trees = cell(rounds,1);
pred = boosted.base * ones(size(y));
for i = 1:rounds
    tree = build_tree(X, y - pred, 2, 8, size(X,2));
    boosted.trees{i} = tree;
    pred = pred + lr * predict_tree(tree, X);
end
end

function knn = local_knn(X, y, k)
knn.X = X; knn.y = y; knn.k = k;
end

function w = fit_stack(targetModel, Xv, yv)
P = [predict_model(targetModel, Xv, 'ridge'), predict_model(targetModel, Xv, 'forest'), ...
    predict_model(targetModel, Xv, 'boosted'), predict_model(targetModel, Xv, 'knn')];
P1 = [ones(size(P,1),1), P];
b = (P1' * P1 + 1e-3 * eye(size(P1,2))) \ (P1' * yv);
w = b;
end

function tree = build_tree(X, y, depth, minLeaf, mtry)
tree.pred = mean(y); tree.isLeaf = depth <= 0 || numel(y) <= 2*minLeaf || std(y) < 1e-10;
tree.feature = []; tree.threshold = []; tree.left = []; tree.right = [];
if tree.isLeaf, return; end
p = size(X,2); feat = randperm(p, min(mtry,p)); bestLoss = inf; bestLeft = [];
for f = feat
    qs = local_quantile(X(:,f), [0.12 0.25 0.38 0.50 0.62 0.75 0.88]);
    for q = qs
        left = X(:,f) <= q;
        if sum(left) < minLeaf || sum(~left) < minLeaf, continue; end
        loss = sum((y(left)-mean(y(left))).^2) + sum((y(~left)-mean(y(~left))).^2);
        if loss < bestLoss, bestLoss = loss; tree.feature = f; tree.threshold = q; bestLeft = left; end
    end
end
if isempty(tree.feature), tree.isLeaf = true; return; end
tree.left = build_tree(X(bestLeft,:), y(bestLeft), depth-1, minLeaf, mtry);
tree.right = build_tree(X(~bestLeft,:), y(~bestLeft), depth-1, minLeaf, mtry);
end

function yhat = predict_tree(tree, X)
yhat = tree.pred * ones(size(X,1),1);
if tree.isLeaf || isempty(tree.feature), return; end
left = X(:,tree.feature) <= tree.threshold;
yhat(left) = predict_tree(tree.left, X(left,:));
yhat(~left) = predict_tree(tree.right, X(~left,:));
end

function yh = predict_model(targetModel, X, method)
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
        error('Unknown method.');
end
end

function q = local_quantile(x, probs)
x = sort(x(:)); n = numel(x);
q = unique(x(max(1,min(n,round(1 + probs*(n-1)))))).';
end

function row = metric_row(target, method, split, y, yh)
err = yh - y; ssRes = sum(err.^2); ssTot = sum((y-mean(y)).^2);
row = {target, method, split, 1 - ssRes/max(ssTot,eps), sqrt(mean(err.^2)), mean(abs(err)), mean(abs(err)./max(abs(y),1e-9))*100};
end

function write_ml_summary(projectRoot, comparison)
pce = comparison(strcmp(comparison.target,'PCE_percent') & strcmp(comparison.split,'test'), :);
[~, k] = max(pce.R2);
fid = fopen(fullfile(projectRoot,'results','ml','ml_accuracy_summary.md'), 'w');
fprintf(fid, '# ML Accuracy Summary\n\nBest PCE test model: `%s` with R2 = %.3f, RMSE = %.3f%% PCE, MAE = %.3f%% PCE.\n', string(pce.model(k)), pce.R2(k), pce.RMSE(k), pce.MAE(k));
if pce.R2(k) < 0.90
    fprintf(fid, '\nR2 did not exceed 0.90. The likely causes are limited v2 dataset size, active-learning concentration near optima, and sharp physical thresholds from band offsets and 2D-layer transport penalties.\n');
end
fclose(fid);
end

function make_ml_plots(projectRoot, models, comparison)
out = fullfile(projectRoot,'results','ml');
T = models.dataset; idx = models.split.testIdx; y = T.PCE_percent(idx);
yh = predict_high_accuracy_surrogates(models, T(idx,:), 'PCE_percent', 'stacked');
err = yh - y;
pce = comparison(strcmp(comparison.target,'PCE_percent') & strcmp(comparison.model,'stacked') & strcmp(comparison.split,'test'), :);
fig = figure('Visible','off'); scatter(y,yh,18,'filled'); hold on; lim=[min([y;yh]) max([y;yh])]; plot(lim,lim,'k--'); grid on; xlabel('Simulated PCE (%)'); ylabel('Predicted PCE (%)'); title(sprintf('PCE parity: R2 %.3f RMSE %.3f', pce.R2, pce.RMSE)); exportgraphics(fig, fullfile(out,'predicted_vs_simulated_PCE.png'), 'Resolution', 300); close(fig);
fig = figure('Visible','off'); histogram(err,35); grid on; xlabel('Prediction residual (% PCE)'); ylabel('Count'); title('PCE residual distribution'); exportgraphics(fig, fullfile(out,'residual_plot_PCE.png'), 'Resolution', 300); close(fig);
fig = figure('Visible','off','Position',[100 100 900 700]);
targets = models.targets;
for i=1:min(4,numel(targets))
    subplot(2,2,i); yy=T.(targets{i})(idx); pp=predict_high_accuracy_surrogates(models,T(idx,:),targets{i},'stacked'); scatter(yy,pp,12,'filled'); hold on; lm=[min([yy;pp]) max([yy;pp])]; plot(lm,lm,'k--'); title(strrep(targets{i},'_',' ')); grid on;
end
exportgraphics(fig, fullfile(out,'parity_plot_all_outputs.png'), 'Resolution', 300); close(fig);
end
