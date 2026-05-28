function plot_device_architecture(outDir, baseName)
fig = figure('Visible','off','Position',[100 100 900 320]);
layers = {'FTO','TiO_2','3D perovskite','2D passivation','Spiro-OMeTAD','Au'};
widths = [0.8 0.55 3.3 0.35 1.2 0.65];
colors = [0.72 0.86 0.95; 0.65 0.72 0.95; 0.96 0.72 0.32; 0.58 0.86 0.55; 0.85 0.62 0.84; 0.95 0.80 0.28];
x0 = 0;
for i = 1:numel(layers)
    rectangle('Position',[x0 0 widths(i) 1], 'FaceColor', colors(i,:), 'EdgeColor','k', 'LineWidth',1.2); hold on;
    text(x0 + widths(i)/2, 0.5, layers{i}, 'HorizontalAlignment','center', 'FontWeight','bold');
    x0 = x0 + widths(i);
end
axis off equal;
xlim([0 x0]); ylim([0 1]);
title('FTO / TiO_2 / 3D Perovskite / 2D Passivation / Spiro-OMeTAD / Au');
save_publication_figure(fig, outDir, baseName);
end
