function plot_contour_maps(dataset, outDir, baseName, xvar, yvar)
fig = figure('Visible','off','Position',[100 100 760 560]);
valid = isfinite(dataset.PCE_percent);
x = dataset.(xvar)(valid); y = dataset.(yvar)(valid); z = dataset.PCE_percent(valid);
if contains(yvar, 'defect')
    yPlot = log10(y);
    ylab = [strrep(yvar,'_',' ') ' log_{10}'];
else
    yPlot = y;
    ylab = strrep(yvar,'_',' ');
end
scatter(x, yPlot, 28, z, 'filled');
xlabel(strrep(xvar,'_',' ')); ylabel(ylab);
cb = colorbar; cb.Label.String = 'PCE (%)';
title('PCE Design Map'); grid on; box on;
save_publication_figure(fig, outDir, baseName);
end
