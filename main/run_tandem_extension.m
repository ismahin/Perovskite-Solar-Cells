function tandemOut = run_tandem_extension(projectRoot, nSamples)
%RUN_TANDEM_EXTENSION Optional perovskite/silicon tandem workflow.

if nargin < 1, projectRoot = fileparts(fileparts(mfilename('fullpath'))); end
if nargin < 2, nSamples = 300; end
addpath(fullfile(projectRoot,'src'));
addpath(fullfile(projectRoot,'configs'));

params = tandem_35_percent_config();
rng(params.randomSeed + 350);
samples = parameter_sampler(params, nSamples, 'with_grid');
rows = table();
for i = 1:height(samples)
    p = apply_design_params(params, samples(i,:));
    top = solve_jv_curve(p);
    td = tandem_current_matching_model(top, p);
    r = samples(i,:);
    r.top_PCE_percent = top.metrics.PCE_percent;
    r.top_Jsc_mA_cm2 = top.metrics.Jsc_mA_cm2;
    r.top_Voc_V = top.metrics.Voc_V;
    r.Jtop_mA_cm2 = td.Jtop_mA_cm2;
    r.Jbottom_mA_cm2 = td.Jbottom_mA_cm2;
    r.Jtandem_mA_cm2 = td.Jtandem_mA_cm2;
    r.Voc_tandem_V = td.Voc_tandem_V;
    r.FF_tandem_percent = td.FF_tandem_percent;
    r.PCE_tandem_percent = td.PCE_tandem_percent;
    r.currentMismatch_mA_cm2 = td.currentMismatch_mA_cm2;
    rows = [rows; r]; %#ok<AGROW>
end
rows = sortrows(rows, 'PCE_tandem_percent', 'descend');
outDir = fullfile(projectRoot,'results','tandem');
if ~exist(outDir,'dir'), mkdir(outDir); end
writetable(rows, fullfile(outDir,'tandem_dataset.csv'));
writetable(rows(1:min(20,height(rows)),:), fullfile(outDir,'tandem_best_candidates.csv'));
make_tandem_plots(rows, outDir);
fid = fopen(fullfile(outDir,'tandem_summary.md'), 'w');
fprintf(fid, '# Tandem Summary\n\nBest tandem PCE: %.2f%%. This result belongs only to the optional perovskite/silicon tandem mode and must not be reported as a single-junction 2D/3D PSC result.\n', rows.PCE_tandem_percent(1));
fclose(fid);
tandemOut.dataset = rows;
tandemOut.best = rows(1,:);
end

function make_tandem_plots(T, outDir)
fig = figure('Visible','off'); scatter(T.Jtop_mA_cm2,T.Jbottom_mA_cm2,24,T.PCE_tandem_percent,'filled'); hold on; lim=[min([T.Jtop_mA_cm2;T.Jbottom_mA_cm2]) max([T.Jtop_mA_cm2;T.Jbottom_mA_cm2])]; plot(lim,lim,'k--'); xlabel('Top-cell Jsc (mA cm^{-2})'); ylabel('Silicon bottom-cell Jsc (mA cm^{-2})'); colorbar; grid on; title('Tandem current matching'); exportgraphics(fig, fullfile(outDir,'tandem_current_matching_plot.png'), 'Resolution', 300); close(fig);
best = T(1,:);
V = linspace(0,best.Voc_tandem_V,80).';
J = best.Jtandem_mA_cm2 * max(0, 1 - exp((V-best.Voc_tandem_V)/(0.09*best.Voc_tandem_V)));
fig = figure('Visible','off'); plot(V,J,'LineWidth',2); xlabel('Voltage (V)'); ylabel('Current density (mA cm^{-2})'); grid on; title('Approximate tandem J-V curve'); exportgraphics(fig, fullfile(outDir,'tandem_JV_curve.png'), 'Resolution', 300); close(fig);
end
