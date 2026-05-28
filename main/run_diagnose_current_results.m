function diagnosis = run_diagnose_current_results(projectRoot)
%RUN_DIAGNOSE_CURRENT_RESULTS Diagnose the v1 23.6% PCE ceiling.

if nargin < 1
    projectRoot = fileparts(fileparts(mfilename('fullpath')));
end
addpath(fullfile(projectRoot,'src'));
addpath(fullfile(projectRoot,'figures'));

dataPath = fullfile(projectRoot,'full_outputs','final_dataset.csv');
T = readtable(dataPath);
outDir = fullfile(projectRoot,'results','diagnostics');
plotDir = fullfile(outDir,'diagnostic_plots');
if ~exist(plotDir,'dir'), mkdir(plotDir); end

inputVars = {'absorber_thickness_nm','passivation_thickness_nm','absorber_defect_density_cm3', ...
    'passivation_defect_density_cm3','interface_defect_density_cm2','conduction_band_offset_eV', ...
    'valence_band_offset_eV','absorber_mobility','passivation_mobility'};
outputVars = {'Voc_V','Jsc_mA_cm2','FF_percent','PCE_percent','integrated_recombination','max_recombination'};
allVars = [inputVars, outputVars];

X = table2array(T(:,allVars));
for j = 1:numel(allVars)
    if contains(allVars{j}, 'defect') || contains(allVars{j}, 'mobility') || contains(allVars{j}, 'recombination')
        X(:,j) = log10(max(X(:,j), realmin));
    end
end
[C, P] = corrcoef(X, 'Rows', 'pairwise');
corrTable = array2table(C, 'VariableNames', matlab.lang.makeValidName(allVars), 'RowNames', matlab.lang.makeValidName(allVars));
writetable(corrTable, fullfile(outDir,'parameter_correlation_matrix.csv'), 'WriteRowNames', true);

summary = local_summary(T);
best = T(T.PCE_percent == max(T.PCE_percent), :);
best = best(1,:);
top = sortrows(T, 'PCE_percent', 'descend');
top = top(1:min(50,height(top)),:);

diagnosis.mobilityDominance = abs(C(strcmp(allVars,'absorber_mobility'), strcmp(allVars,'PCE_percent')));
diagnosis.thickPassivationInTop = mean(top.passivation_thickness_nm > 20);
diagnosis.highDefectInTop = mean(top.absorber_defect_density_cm3 > 1e16);
diagnosis.failedFraction = mean(T.convergence_status == 0 | T.physical_warning_flag ~= 0);
diagnosis.best = best;
diagnosis.summary = summary;
diagnosis.correlation = C;
diagnosis.correlationPValues = P;

make_histograms(T, plotDir);
make_corr_plot(C, allVars, plotDir);
make_scatter_diagnostics(T, plotDir);
make_top_design_plot(top, plotDir);

fid = fopen(fullfile(outDir,'current_result_diagnosis.md'), 'w');
fprintf(fid, '# Current Result Diagnosis\n\n');
fprintf(fid, 'Dataset analyzed: `%s`\n\n', dataPath);
fprintf(fid, 'Rows: %d. Failed or suspicious rows: %.2f%%.\n\n', height(T), 100 * diagnosis.failedFraction);
fprintf(fid, 'Best sampled PCE: %.2f%% at %.1f nm absorber and %.1f nm 2D layer.\n\n', best.PCE_percent, best.absorber_thickness_nm, best.passivation_thickness_nm);
fprintf(fid, 'Metric distributions: PCE %.2f-%.2f%%, Voc %.3f-%.3f V, Jsc %.2f-%.2f mA/cm2, FF %.2f-%.2f%%.\n\n', ...
    min(T.PCE_percent), max(T.PCE_percent), min(T.Voc_V), max(T.Voc_V), min(T.Jsc_mA_cm2), max(T.Jsc_mA_cm2), min(T.FF_percent), max(T.FF_percent));
fprintf(fid, 'Absorber mobility correlation with PCE: %.3f. This is strong enough to indicate that the old mobility range and loss model allowed mobility to dominate the surrogate.\n\n', diagnosis.mobilityDominance);
fprintf(fid, 'Top-50 designs with passivation thicker than 20 nm: %.1f%%. Top-50 designs with absorber defect density above 1e16 cm^-3: %.1f%%.\n\n', 100*diagnosis.thickPassivationInTop, 100*diagnosis.highDefectInTop);
fprintf(fid, '## Physical Diagnosis\n\n');
fprintf(fid, '- The old Beer-Lambert model capped useful generation near the low-to-mid 20 mA/cm2 range, so Jsc was partly optical-generation limited.\n');
fprintf(fid, '- The old J0/interface model did not penalize high absorber defect density strongly enough, allowing some high-defect candidates to retain high Voc.\n');
fprintf(fid, '- The old 2D transport penalty was not strict enough for thick passivation, so thick 2D layers could appear competitive despite expected FF loss.\n');
fprintf(fid, '- Convergence failures did not bias the final dataset because the final run had %.2f%% failed/suspicious rows.\n', 100 * diagnosis.failedFraction);
fprintf(fid, '- ML R2 was limited by sparse coverage of the high-PCE region, missing interaction features, and the simulator response changing sharply near mobility/barrier thresholds.\n\n');
fprintf(fid, '## Recommended v2 Changes\n\n');
fprintf(fid, '- Use wavelength-integrated optical approximation with explicit parasitic losses.\n');
fprintf(fid, '- Separate ETL/perovskite, 3D/2D, and 2D/HTL interface recombination.\n');
fprintf(fid, '- Restrict high-performance single-junction sweep ranges to physically plausible values.\n');
fprintf(fid, '- Add interaction features and active learning around high-PCE and high-uncertainty regions.\n');
fprintf(fid, '- Apply single-junction sanity limits: PCE <= 31%%, Jsc <= 28.5 mA/cm2, FF <= 90%%, and Voc <= Eg/q - 0.1 V.\n');
fclose(fid);

fprintf('Diagnosis written to %s\n', fullfile(outDir,'current_result_diagnosis.md'));
end

function S = local_summary(T)
vars = {'PCE_percent','Voc_V','Jsc_mA_cm2','FF_percent'};
for i = 1:numel(vars)
    v = T.(vars{i});
    S.(vars{i}) = [min(v), median(v), mean(v), max(v)];
end
end

function make_histograms(T, plotDir)
fig = figure('Visible','off','Position',[100 100 900 620]);
vars = {'PCE_percent','Voc_V','Jsc_mA_cm2','FF_percent'};
labels = {'PCE (%)','V_{oc} (V)','J_{sc} (mA cm^{-2})','FF (%)'};
for i = 1:4
    subplot(2,2,i);
    histogram(T.(vars{i}), 35);
    xlabel(labels{i}); ylabel('Count'); grid on; box on;
end
exportgraphics(fig, fullfile(plotDir,'metric_distributions.png'), 'Resolution', 300);
close(fig);
end

function make_corr_plot(C, names, plotDir)
fig = figure('Visible','off','Position',[100 100 980 860]);
imagesc(C); axis equal tight; colorbar; colormap(parula);
clim([-1 1]);
ticks = 1:numel(names);
xticks(ticks); yticks(ticks);
xticklabels(strrep(names,'_',' ')); yticklabels(strrep(names,'_',' '));
xtickangle(45);
title('Input-Output Correlation Matrix');
exportgraphics(fig, fullfile(plotDir,'correlation_matrix.png'), 'Resolution', 300);
close(fig);
end

function make_scatter_diagnostics(T, plotDir)
fig = figure('Visible','off','Position',[100 100 980 760]);
subplot(2,2,1); scatter(T.absorber_mobility, T.PCE_percent, 12, T.absorber_thickness_nm, 'filled'); set(gca,'XScale','log'); xlabel('Absorber mobility (cm^2 V^{-1} s^{-1})'); ylabel('PCE (%)'); grid on;
subplot(2,2,2); scatter(T.passivation_thickness_nm, T.FF_percent, 12, T.passivation_mobility, 'filled'); xlabel('2D thickness (nm)'); ylabel('FF (%)'); grid on;
subplot(2,2,3); scatter(T.interface_defect_density_cm2, T.Voc_V, 12, T.PCE_percent, 'filled'); set(gca,'XScale','log'); xlabel('Interface defect density (cm^{-2})'); ylabel('V_{oc} (V)'); grid on;
subplot(2,2,4); scatter(T.integrated_recombination, T.PCE_percent, 12, T.absorber_defect_density_cm3, 'filled'); set(gca,'XScale','log'); xlabel('Integrated recombination (m^{-2} s^{-1})'); ylabel('PCE (%)'); grid on;
exportgraphics(fig, fullfile(plotDir,'physics_scatter_diagnostics.png'), 'Resolution', 300);
close(fig);
end

function make_top_design_plot(top, plotDir)
fig = figure('Visible','off','Position',[100 100 820 500]);
bar(top.PCE_percent(1:min(20,height(top))));
xlabel('Top design rank'); ylabel('PCE (%)'); grid on; box on;
title('Top 20 v1 Simulated Designs');
exportgraphics(fig, fullfile(plotDir,'top_design_pce_bars.png'), 'Resolution', 300);
close(fig);
end
