function artifacts = run_generate_figures_tables(projectRoot, baseline, dataset, mlout, optout)
%RUN_GENERATE_FIGURES_TABLES Generate requested figures, tables and docs.

if nargin < 1
    projectRoot = fileparts(fileparts(mfilename('fullpath')));
end
addpath(fullfile(projectRoot,'src'));
addpath(fullfile(projectRoot,'figures'));
addpath(fullfile(projectRoot,'ml'));

if nargin < 2 || isempty(baseline)
    s = load(fullfile(projectRoot,'results','baseline','baseline_results.mat'), 'baseline');
    baseline = s.baseline;
end
if nargin < 3 || isempty(dataset)
    dataset = readtable(fullfile(projectRoot,'full_outputs','final_dataset.csv'));
end
if nargin < 4 || isempty(mlout)
    s = load(fullfile(projectRoot,'results','ml','trained_models.mat'), 'models');
    mlout.models = s.models;
    mlout.performance = readtable(fullfile(projectRoot,'results','ml','ml_model_performance.csv'));
    mlout.importance = readtable(fullfile(projectRoot,'results','ml','feature_importance.csv'));
end
if nargin < 5 || isempty(optout)
    s = load(fullfile(projectRoot,'results','optimization','optimization_results.mat'), 'optout');
    optout = s.optout;
end

figDir = fullfile(projectRoot,'results','figures');
tabDir = fullfile(projectRoot,'results','tables');
plot_device_architecture(figDir, 'Figure_1_device_architecture');
plot_jv_curves(baseline, figDir, 'Figure_3_baseline_jv');
plot_thickness_sweep(dataset, figDir, 'Figure_4_absorber_thickness_sweep');
plot_passivation_sweep(dataset, figDir, 'Figure_5_passivation_thickness_sweep');
plot_contour_maps(dataset, figDir, 'Figure_6_pce_absorber_passivation_heatmap', 'absorber_thickness_nm', 'passivation_thickness_nm');
plot_contour_maps(dataset, figDir, 'Figure_7_pce_absorber_interface_heatmap', 'absorber_thickness_nm', 'interface_defect_density_cm2');
plot_recombination_profiles({baseline.unpassivated.profiles{1}, baseline.passivated.profiles{1}}, {'3D only','2D/3D'}, figDir, 'Figure_8_recombination_profiles');
plot_feature_importance(mlout.importance, figDir, 'Figure_10_feature_importance');
plot_optimization_results(optout, mlout.models, figDir, 'Figure_11_optimization_convergence');
plot_design_map(dataset, figDir, 'Figure_12_design_rule_map');

params = default_device_params();
matTable = material_table(params);
rangeTable = range_table(params);
baselineTable = readtable(fullfile(projectRoot,'results','baseline','baseline_metrics.csv'));
writetable(matTable, fullfile(tabDir,'Table_1_material_parameters.csv'));
writetable(rangeTable, fullfile(tabDir,'Table_3_parameter_sweep_ranges.csv'));
write_latex_table(matTable, fullfile(tabDir,'Table_1_material_parameters.tex'));
write_latex_table(baselineTable, fullfile(tabDir,'Table_2_baseline_validation_results.tex'));
write_latex_table(rangeTable, fullfile(tabDir,'Table_3_parameter_sweep_ranges.tex'));
write_latex_table(optout.confirmedCandidates, fullfile(tabDir,'Table_4_best_10_simulated_device_configurations.tex'));
write_latex_table(mlout.performance, fullfile(tabDir,'Table_5_ml_model_performance.tex'));
write_latex_table(mlout.importance, fullfile(tabDir,'Table_6_feature_importance.tex'));
recommendationTable = write_recommendation_table(dataset, fullfile(tabDir,'Table_7_optimized_design_recommendation_by_absorber_thickness.csv'));

excelOut = fullfile(projectRoot,'full_outputs','final_results_tables.xlsx');
writetable(matTable, excelOut, 'Sheet','Material parameters');
writetable(baselineTable, excelOut, 'Sheet','Baseline');
writetable(rangeTable, excelOut, 'Sheet','Sweep ranges');
writetable(optout.confirmedCandidates, excelOut, 'Sheet','Best candidates');
writetable(mlout.performance, excelOut, 'Sheet','ML performance');
writetable(mlout.importance, excelOut, 'Sheet','Feature importance');
writetable(recommendationTable, excelOut, 'Sheet','Recommendations');

write_docs(projectRoot, baseline, dataset, mlout, optout);
artifacts.figures = dir(fullfile(figDir,'*.png'));
artifacts.tables = dir(fullfile(tabDir,'*.csv'));
end

function T = material_table(params)
db = material_database(params);
names = fieldnames(db);
layer = strings(numel(names),1);
Eg_eV = zeros(numel(names),1);
electron_affinity_eV = zeros(numel(names),1);
eps_rel = zeros(numel(names),1);
muN_cm2_Vs = zeros(numel(names),1);
muP_cm2_Vs = zeros(numel(names),1);
Nt_cm3 = zeros(numel(names),1);
alpha_m1 = zeros(numel(names),1);
for i = 1:numel(names)
    m = db.(names{i});
    layer(i) = names{i};
    Eg_eV(i) = m.Eg_eV;
    electron_affinity_eV(i) = m.chi_eV;
    eps_rel(i) = m.epsRel;
    muN_cm2_Vs(i) = m.muN * 1e4;
    muP_cm2_Vs(i) = m.muP * 1e4;
    Nt_cm3(i) = m.Nt / 1e6;
    alpha_m1(i) = m.alpha;
end
T = table(layer, Eg_eV, electron_affinity_eV, eps_rel, muN_cm2_Vs, muP_cm2_Vs, Nt_cm3, alpha_m1);
end

function T = range_table(params)
names = fieldnames(params.sweep.ranges);
parameter = strings(numel(names),1);
minimum = zeros(numel(names),1);
maximum = zeros(numel(names),1);
for i = 1:numel(names)
    r = params.sweep.ranges.(names{i});
    parameter(i) = names{i};
    minimum(i) = r(1);
    maximum(i) = r(2);
end
T = table(parameter, minimum, maximum);
end

function write_latex_table(T, path)
fid = fopen(path, 'w');
fprintf(fid, '%% Auto-generated LaTeX table\n\\begin{tabular}{%s}\\hline\n', repmat('l',1,width(T)));
fprintf(fid, '%s \\\\ \\hline\n', strjoin(T.Properties.VariableNames, ' & '));
for i = 1:height(T)
    vals = strings(1,width(T));
    for j = 1:width(T)
        v = T{i,j};
        if isnumeric(v), vals(j) = sprintf('%.4g', v); else, vals(j) = string(v); end
    end
    fprintf(fid, '%s \\\\ \n', strjoin(vals, ' & '));
end
fprintf(fid, '\\hline\n\\end{tabular}\n');
fclose(fid);
end

function T = write_recommendation_table(dataset, path)
edges = [200 400 650 850 1000];
labels = ["Thin 200-400 nm"; "Medium 400-650 nm"; "Thick 650-850 nm"; "Very thick 850-1000 nm"];
absorber_region = strings(numel(labels),1);
recommended_passivation_nm = NaN(numel(labels),1);
recommended_CBO_eV = NaN(numel(labels),1);
recommended_VBO_eV = NaN(numel(labels),1);
best_PCE_percent = NaN(numel(labels),1);
for i = 1:numel(labels)
    idx = dataset.absorber_thickness_nm >= edges(i) & dataset.absorber_thickness_nm <= edges(i+1);
    if any(idx)
        subset = dataset(idx,:);
        [~, k] = max(subset.PCE_percent);
        absorber_region(i) = labels(i);
        recommended_passivation_nm(i) = subset.passivation_thickness_nm(k);
        recommended_CBO_eV(i) = subset.conduction_band_offset_eV(k);
        recommended_VBO_eV(i) = subset.valence_band_offset_eV(k);
        best_PCE_percent(i) = subset.PCE_percent(k);
    end
end
T = table(absorber_region, recommended_passivation_nm, recommended_CBO_eV, recommended_VBO_eV, best_PCE_percent);
writetable(T, path);
write_latex_table(T, strrep(path, '.csv', '.tex'));
end

function write_docs(projectRoot, baseline, dataset, mlout, optout)
docs = fullfile(projectRoot,'docs');
full = fullfile(projectRoot,'full_outputs');
best = optout.best;
basePCE = baseline.passivated.metrics.PCE_percent;
maxPCE = max(dataset.PCE_percent);
fid = fopen(fullfile(docs,'README.md'), 'w');
fprintf(fid, '# MATLAB 2D/3D Perovskite Thesis Project\n\nRun `main/run_full_project.m` from the project root. Use `run_full_project(''final'')` for the 2000-case sweep when runtime allows.\n');
fclose(fid);
fid = fopen(fullfile(docs,'methodology_summary.md'), 'w');
fprintf(fid, '# Methodology Summary\n\nThe project uses a 1D layer-resolved finite-volume numerical simulator with Beer-Lambert generation, SRH/radiative/Auger recombination, explicit 2D passivation transport and interface-recombination factors, custom Latin hypercube sampling, base-MATLAB Random Forest regression, permutation feature importance, and surrogate-assisted optimization.\n');
fclose(fid);
fid = fopen(fullfile(docs,'results_interpretation.md'), 'w');
fprintf(fid, '# Results Interpretation\n\nBaseline passivated PCE: %.2f%%. Best sweep PCE: %.2f%%. The best confirmed optimization candidate reached %.2f%% PCE with %.1f nm absorber and %.1f nm 2D layer.\n', basePCE, maxPCE, best.simulated_PCE_percent, best.absorber_thickness_nm, best.passivation_thickness_nm);
fprintf(fid, '\nSupported design rule: optimum passivation depends on absorber thickness because generation, bulk recombination, interface recombination, and 2D transport barriers trade off across the sampled design space.\n');
fclose(fid);
fid = fopen(fullfile(docs,'figure_captions.md'), 'w');
fprintf(fid, '# Figure Captions\n\nFigures 1-12 show architecture, band alignment, baseline J-V curves, thickness trends, contour maps, recombination profiles, ML validation, feature importance, optimization convergence, and final design map.\n');
fclose(fid);
fid = fopen(fullfile(docs,'limitations_and_validation.md'), 'w');
fprintf(fid, '# Limitations and Validation\n\nThe simulator is a MATLAB-based 1D numerical replacement for SCAPS-style thesis exploration. It uses physically meaningful equations and units but a reduced-order stable J-V closure for high-throughput sweeps. Results should be validated against measured or SCAPS reference devices before publication claims.\n');
fclose(fid);
fid = fopen(fullfile(full,'final_summary_report.md'), 'w');
fprintf(fid, '# Final Summary Report\n\nRows simulated: %d\n\nBaseline 2D/3D PCE: %.2f%%\n\nBest sampled PCE: %.2f%%\n\nBest confirmed optimized PCE: %.2f%%\n\nTop ML feature for PCE: %s\n', height(dataset), basePCE, maxPCE, best.simulated_PCE_percent, string(mlout.importance.feature(1)));
fclose(fid);
end
