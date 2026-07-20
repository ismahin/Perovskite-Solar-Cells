function models = train_regression_models(dataset, params)
%TRAIN_REGRESSION_MODELS Base-MATLAB Random Forest models for thesis targets.

features = {'absorber_thickness_nm','passivation_thickness_nm','absorber_defect_density_cm3', ...
    'passivation_defect_density_cm3','interface_defect_density_cm2','conduction_band_offset_eV', ...
    'valence_band_offset_eV','absorber_mobility','passivation_mobility'};
targets = {'PCE_percent','Voc_V','Jsc_mA_cm2','FF_percent'};

valid = dataset.convergence_status == 1 & dataset.physical_warning_flag == 0;
T = dataset(valid,:);
if height(T) < 30
    warning('Few valid rows available for ML. Using all finite rows.');
    valid = isfinite(dataset.PCE_percent);
    T = dataset(valid,:);
end

X = table2array(T(:,features));
for j = 1:size(X,2)
    if contains(features{j}, 'defect') || contains(features{j}, 'mobility')
        X(:,j) = log10(max(X(:,j), eps));
    end
end
mu = mean(X,1);
sig = std(X,0,1);
sig(sig == 0) = 1;
Xn = (X - mu) ./ sig;

n = size(Xn,1);
idx = randperm(n);
nTest = max(1, round(params.ml.testFraction * n));
nVal = max(1, round(params.ml.validationFraction * n));
testIdx = idx(1:nTest);
valIdx = idx(nTest+1:nTest+nVal);
trainIdx = idx(nTest+nVal+1:end);

models.features = features;
models.targets = targets;
models.transform.mu = mu;
models.transform.sig = sig;
models.split.trainIdx = trainIdx;
models.split.validationIdx = valIdx;
models.split.testIdx = testIdx;
models.validDataset = T;

for t = 1:numel(targets)
    y = T.(targets{t});
    modelTarget.forest = train_forest(Xn(trainIdx,:), y(trainIdx), params.ml.numTrees, params.ml.maxDepth, params.ml.minLeaf);
    models.target.(targets{t}) = modelTarget;
end
end

function forest = train_forest(X, y, nTrees, maxDepth, minLeaf)
n = size(X,1);
forest.trees = cell(nTrees,1);
forest.oobRows = cell(nTrees,1);
mtry = max(1, round(sqrt(size(X,2))));
for i = 1:nTrees
    boot = randi(n, n, 1);
    oob = setdiff((1:n).', unique(boot));
    forest.trees{i} = build_tree(X(boot,:), y(boot), maxDepth, minLeaf, mtry);
    forest.oobRows{i} = oob;
end
end

function tree = build_tree(X, y, depth, minLeaf, mtry)
tree.pred = mean(y);
tree.isLeaf = depth <= 0 || numel(y) <= 2 * minLeaf || std(y) < 1e-10;
tree.feature = [];
tree.threshold = [];
tree.left = [];
tree.right = [];
if tree.isLeaf
    return;
end

p = size(X,2);
feat = randperm(p, min(mtry, p));
bestLoss = inf;
for f = feat
    qs = quantile_local(X(:,f), [0.2 0.35 0.5 0.65 0.8]);
    for q = qs
        left = X(:,f) <= q;
        if sum(left) < minLeaf || sum(~left) < minLeaf
            continue;
        end
        loss = sum((y(left) - mean(y(left))).^2) + sum((y(~left) - mean(y(~left))).^2);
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
tree.left = build_tree(X(bestLeft,:), y(bestLeft), depth - 1, minLeaf, mtry);
tree.right = build_tree(X(~bestLeft,:), y(~bestLeft), depth - 1, minLeaf, mtry);
end

function q = quantile_local(x, probs)
x = sort(x(:));
n = numel(x);
pos = max(1, min(n, round(1 + probs * (n - 1))));
q = unique(x(pos)).';
end
