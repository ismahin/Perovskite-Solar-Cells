function plot_optimization_results(optout, models, outDir, baseName)
fig = figure('Visible','off','Position',[100 100 780 540]);
if isempty(optout)
    T = models.validDataset;
    y = T.PCE_percent(models.split.testIdx);
    yh = predict_regression_models(models, T(models.split.testIdx,:), 'PCE_percent', 'forest');
    scatter(y, yh, 28, 'filled'); hold on;
    lims = [min([y; yh]) max([y; yh])];
    plot(lims, lims, 'k--', 'LineWidth', 1.2);
    xlabel('Simulated PCE (%)'); ylabel('ML predicted PCE (%)');
    title('ML Predicted vs Simulated PCE'); grid on; box on;
else
    score = sort(optout.surrogate.score, 'descend');
    plot(score(1:min(300,numel(score))), 'LineWidth', 2);
    xlabel('Candidate rank'); ylabel('Surrogate objective score');
    title('Global Optimization Candidate Ranking'); grid on; box on;
end
save_publication_figure(fig, outDir, baseName);
end
