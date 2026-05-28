function dataset = run_active_learning_sweep(projectRoot, mode, targetValid)
%RUN_ACTIVE_LEARNING_SWEEP Generate v2 high-quality active-learning dataset.

if nargin < 1
    projectRoot = fileparts(fileparts(mfilename('fullpath')));
end
if nargin < 2
    mode = 'debug';
end
addpath(fullfile(projectRoot,'src'));
addpath(fullfile(projectRoot,'configs'));
addpath(fullfile(projectRoot,'ml'));

params = high_performance_single_junction_config();
rng(params.randomSeed);
if nargin < 3 || isempty(targetValid)
    if strcmpi(mode, 'final')
        targetValid = params.sweep.finalCount;
    else
        targetValid = params.sweep.debugCount;
    end
end

outDir = fullfile(projectRoot,'results','sweeps');
logPath = fullfile(outDir,'active_learning_log.csv');
v2Path = fullfile(outDir,'final_dataset_v2.csv');
cleanPath = fullfile(outDir,'final_dataset_cleaned.csv');
checkpoint = fullfile(outDir, sprintf('active_learning_%s_checkpoint.mat', mode));

legacy = readtable(fullfile(projectRoot,'full_outputs','final_dataset.csv'));
legacyClean = legacy(legacy.convergence_status == 1 & legacy.physical_warning_flag == 0 & isfinite(legacy.PCE_percent), :);
writetable(legacyClean, cleanPath);

rows = {};
if exist(checkpoint, 'file')
    s = load(checkpoint, 'rows');
    rows = s.rows;
end

batchSize = 100;
batch = 0;
while count_valid(rows) < targetValid
    batch = batch + 1;
    nNeed = min(batchSize, targetValid - count_valid(rows));
    if batch == 1 && isempty(rows)
        samples = parameter_sampler(params, max(nNeed, 300), 'with_grid');
    else
        current = rows_to_table(rows);
        samples = propose_active_points(params, current, max(nNeed, batchSize));
    end
    newRows = cell(height(samples),1);
    for i = 1:height(samples)
        newRows{i} = simulate_design_row(params, samples(i,:));
    end
    rows = [rows; newRows]; %#ok<AGROW>
    dataset = rows_to_table(rows);
    dataset = dataset(isfinite(dataset.PCE_percent), :);
    writetable(dataset, v2Path);
    save(checkpoint, 'rows');
    logRow = table(datetime('now'), batch, height(dataset), sum(dataset.convergence_status==1 & dataset.physical_warning_flag==0), max(dataset.PCE_percent), ...
        'VariableNames', {'timestamp','batch','rows_total','valid_rows','best_PCE_percent'});
    append_table(logPath, logRow);
    fprintf('Active learning %s batch %d: valid=%d best PCE=%.2f%%.\n', mode, batch, logRow.valid_rows, logRow.best_PCE_percent);
end

dataset = rows_to_table(rows);
dataset = dataset(dataset.convergence_status == 1 & dataset.physical_warning_flag == 0 & isfinite(dataset.PCE_percent), :);
writetable(dataset, v2Path);
end

function samples = propose_active_points(params, current, n)
if isempty(current) || height(current) < 50
    samples = parameter_sampler(params, n, 'lhs');
    return;
end
valid = current(current.convergence_status == 1 & current.physical_warning_flag == 0, :);
valid = sortrows(valid, 'PCE_percent', 'descend');
top = valid(1:min(40,height(valid)),:);
nLocal = round(0.55*n);
nGlobal = n - nLocal;
globalSamples = parameter_sampler(params, nGlobal, 'lhs');
localRows = cell(nLocal,1);
for i = 1:nLocal
    base = top(randi(height(top)), :);
    localRows{i} = jitter_sample(params, base);
end
samples = [vertcat(localRows{:}); globalSamples];
end

function row = jitter_sample(params, base)
r = params.sweep.ranges;
row = base(:, intersect(base.Properties.VariableNames, fieldnames(r), 'stable'));
names = fieldnames(r);
for j = 1:numel(names)
    lo = r.(names{j})(1); hi = r.(names{j})(2);
    val = base.(names{j});
    if contains(names{j}, 'defect') || contains(names{j}, 'mobility')
        val = 10.^(log10(max(val, lo)) + 0.20 * randn);
    else
        val = val + 0.08 * (hi - lo) * randn;
    end
    row.(names{j}) = min(max(val, lo), hi);
end
end

function n = count_valid(rows)
if isempty(rows), n = 0; return; end
T = rows_to_table(rows);
n = sum(T.convergence_status == 1 & T.physical_warning_flag == 0 & isfinite(T.PCE_percent));
end

function T = rows_to_table(rows)
rows = rows(~cellfun(@isempty, rows));
if isempty(rows), T = table(); else, T = vertcat(rows{:}); end
end

function append_table(path, row)
if exist(path, 'file')
    old = readtable(path);
    writetable([old; row], path);
else
    writetable(row, path);
end
end
