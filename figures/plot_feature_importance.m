function plot_feature_importance(importance, outDir, baseName)
fig = figure('Visible','off','Position',[100 100 780 520]);
barh(flip(importance.permutation_RMSE_increase));
yticks(1:height(importance));
yticklabels(flip(strrep(importance.feature,'_',' ')));
xlabel('Permutation RMSE increase');
title('PCE Feature Importance'); grid on; box on;
save_publication_figure(fig, outDir, baseName);
end
