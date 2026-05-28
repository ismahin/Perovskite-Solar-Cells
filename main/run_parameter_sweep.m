function dataset = run_parameter_sweep(projectRoot, nSamples, mode)
%RUN_PARAMETER_SWEEP Generate resumable coupled absorber/passivation dataset.

if nargin < 1
    projectRoot = fileparts(fileparts(mfilename('fullpath')));
end
if nargin < 3
    mode = 'debug';
end
addpath(fullfile(projectRoot,'src'));

params = default_device_params();
rng(params.randomSeed);
if nargin < 2 || isempty(nSamples)
    if strcmpi(mode, 'final')
        nSamples = params.sweep.finalCount;
    else
        nSamples = params.sweep.debugCount;
    end
end

samples = parameter_sampler(params, nSamples, 'with_grid');
outDir = fullfile(projectRoot,'results','sweeps');
if ~exist(outDir,'dir'), mkdir(outDir); end
checkpoint = fullfile(outDir, sprintf('sweep_%s_checkpoint.mat', mode));
csvOut = fullfile(outDir, sprintf('sweep_%s_dataset.csv', mode));

rows = cell(height(samples), 1);
startIndex = 1;
if exist(checkpoint, 'file')
    loaded = load(checkpoint, 'rows', 'samples', 'startIndex');
    if isfield(loaded, 'rows')
        rows = loaded.rows;
        startIndex = loaded.startIndex;
    end
end

for i = startIndex:height(samples)
    rows{i} = simulate_row(params, samples(i,:));
    if mod(i, params.sweep.saveEvery) == 0 || i == height(samples)
        startIndex = i + 1; %#ok<NASGU>
        dataset = vertcat(rows{~cellfun(@isempty, rows)});
        save(checkpoint, 'rows', 'samples', 'startIndex');
        writetable(dataset, csvOut);
        fprintf('Sweep %s: completed %d/%d simulations.\n', mode, i, height(samples));
    end
end

dataset = vertcat(rows{:});
writetable(dataset, csvOut);
writetable(dataset, fullfile(projectRoot,'full_outputs','final_dataset.csv'));
save(fullfile(outDir, sprintf('sweep_%s_dataset.mat', mode)), 'dataset');
end

function rowOut = simulate_row(baseParams, sample)
try
    p = apply_design_params(baseParams, sample);
    sim = solve_jv_curve(p);
    prof0 = sim.profiles{1};
    rowOut = sample(:, :);
    rowOut.absorber_mobility = sample.absorber_mobility_cm2_Vs;
    rowOut.passivation_mobility = sample.passivation_mobility_cm2_Vs;
    rowOut.Voc_V = sim.metrics.Voc_V;
    rowOut.Jsc_mA_cm2 = sim.metrics.Jsc_mA_cm2;
    rowOut.FF_percent = sim.metrics.FF_percent;
    rowOut.PCE_percent = sim.metrics.PCE_percent;
    rowOut.max_recombination = prof0.recombination.max_m3s;
    rowOut.integrated_recombination = prof0.recombination.integrated_m2s;
    rowOut.convergence_status = double(sim.convergence_status);
    rowOut.solver_iterations = sim.solver_iterations;
    rowOut.physical_warning_flag = double(sim.physical_warning_flag);
catch ME
    rowOut = sample(:, :);
    rowOut.absorber_mobility = sample.absorber_mobility_cm2_Vs;
    rowOut.passivation_mobility = sample.passivation_mobility_cm2_Vs;
    rowOut.Voc_V = NaN;
    rowOut.Jsc_mA_cm2 = NaN;
    rowOut.FF_percent = NaN;
    rowOut.PCE_percent = NaN;
    rowOut.max_recombination = NaN;
    rowOut.integrated_recombination = NaN;
    rowOut.convergence_status = 0;
    rowOut.solver_iterations = 0;
    rowOut.physical_warning_flag = 1;
    rowOut.error_message = string(ME.message);
end
end
