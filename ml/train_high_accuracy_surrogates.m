function mlout = train_high_accuracy_surrogates(projectRoot, dataset)
%TRAIN_HIGH_ACCURACY_SURROGATES Train v2 Random Forest surrogate models.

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
    targetModel.forest = local_forest(X(trainIdx,:), y(trainIdx), 110, 8, max(4, round(0.006*numel(trainIdx))));
    models.target.(targets{t}) = targetModel;
    for split = ["validation","test"]
        if split == "validation"
            ii = valIdx;
        else
            ii = testIdx;
        end
        yh = predict_high_accuracy_surrogates(models, T(ii,:), targets{t}, 'forest');
        rows(end+1,:) = metric_row(targets{t}, 'forest', char(split), y(ii), yh); %#ok<AGROW>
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

function forest = local_forest(X, y, nTrees, maxDepth, minLeaf)
forest.trees = cell(nTrees,1);
n = size(X,1);
mtry = max(3, round(sqrt(size(X,2))));
for i = 1:nTrees
    boot = randi(n,n,1);
    forest.trees{i} = build_tree(X(boot,:), y(boot), maxDepth, minLeaf, mtry);
end
end

function tree = build_tree(X, y, depth, minLeaf, mtry)
tree.pred = mean(y);
tree.isLeaf = depth <= 0 || numel(y) <= 2*minLeaf || std(y) < 1e-10;
tree.feature = [];
tree.threshold = [];
tree.left = [];
tree.right = [];
if tree.isLeaf
    return;
end
p = size(X,2);
feat = randperm(p, min(mtry,p));
bestLoss = inf;
bestLeft = [];
for f = feat
    qs = local_quantile(X(:,f), [0.12 0.25 0.38 0.50 0.62 0.75 0.88]);
    for q = qs
        left = X(:,f) <= q;
        if sum(left) < minLeaf || sum(~left) < minLeaf
            continue;
        end
        loss = sum((y(left)-mean(y(left))).^2) + sum((y(~left)-mean(y(~left))).^2);
        if loss < bestLoss
            bestLoss = loss;
            tree.feature = f;
            tree.threshold = q;
            bestLeft = left;
        end
    end
end
if isempty(tree.feature)
    tree.isLeaf = true;
    return;
end
tree.left = build_tree(X(bestLeft,:), y(bestLeft), depth-1, minLeaf, mtry);
tree.right = build_tree(X(~bestLeft,:), y(~bestLeft), depth-1, minLeaf, mtry);
end

function q = local_quantile(x, probs)
x = sort(x(:));
n = numel(x);
q = unique(x(max(1,min(n,round(1 + probs*(n-1)))))).';
end

function row = metric_row(target, method, split, y, yh)
err = yh - y;
ssRes = sum(err.^2);
ssTot = sum((y-mean(y)).^2);
row = {target, method, split, 1 - ssRes/max(ssTot,eps), sqrt(mean(err.^2)), mean(abs(err)), mean(abs(err)./max(abs(y),1e-9))*100};
end

function write_ml_summary(projectRoot, comparison)
pce = comparison(strcmp(comparison.target,'PCE_percent') & strcmp(comparison.split,'test'), :);
fid = fopen(fullfile(projectRoot,'results','ml','ml_accuracy_summary.md'), 'w');
fprintf(fid, '# ML Accuracy Summary\n\nRandom Forest PCE test performance: R2 = %.3f, RMSE = %.3f%% PCE, MAE = %.3f%% PCE.\n', pce.R2, pce.RMSE, pce.MAE);
if pce.R2 < 0.90
    fprintf(fid, '\nR2 did not exceed 0.90. The likely causes are limited v2 dataset size, active-learning concentration near optima, and sharp physical thresholds from band offsets and 2D-layer transport penalties.\n');
end
fclose(fid);
end

function make_ml_plots(projectRoot, models, comparison)
out = fullfile(projectRoot,'results','ml');
T = models.dataset;
idx = models.split.testIdx;
y = T.PCE_percent(idx);
yh = predict_high_accuracy_surrogates(models, T(idx,:), 'PCE_percent', 'forest');
err = yh - y;
pce = comparison(strcmp(comparison.target,'PCE_percent') & strcmp(comparison.model,'forest') & strcmp(comparison.split,'test'), :);
fig = figure('Visible','off');
scatter(y,yh,18,'filled');
hold on;
lim = [min([y;yh]) max([y;yh])];
plot(lim,lim,'k--');
grid on;
xlabel('Simulated PCE (%)');
ylabel('Predicted PCE (%)');
title(sprintf('Random Forest PCE parity: R2 %.3f RMSE %.3f', pce.R2, pce.RMSE));
exportgraphics(fig, fullfile(out,'predicted_vs_simulated_PCE.png'), 'Resolution', 300);
close(fig);

fig = figure('Visible','off');
histogram(err,35);
grid on;
xlabel('Prediction residual (% PCE)');
ylabel('Count');
title('Random Forest PCE residual distribution');
exportgraphics(fig, fullfile(out,'residual_plot_PCE.png'), 'Resolution', 300);
close(fig);

fig = figure('Visible','off','Position',[100 100 900 700]);
targets = models.targets;
for i=1:min(4,numel(targets))
    subplot(2,2,i);
    yy = T.(targets{i})(idx);
    pp = predict_high_accuracy_surrogates(models,T(idx,:),targets{i},'forest');
    scatter(yy,pp,12,'filled');
    hold on;
    lm = [min([yy;pp]) max([yy;pp])];
    plot(lm,lm,'k--');
    title(strrep(targets{i},'_',' '));
    grid on;
end
exportgraphics(fig, fullfile(out,'parity_plot_all_outputs.png'), 'Resolution', 300);
close(fig);
end
