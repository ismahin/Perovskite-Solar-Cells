function plot_design_map(dataset, outDir, baseName)
fig = figure('Visible','off','Position',[100 100 780 540]);
valid = isfinite(dataset.PCE_percent);
scatter(dataset.absorber_thickness_nm(valid), dataset.passivation_thickness_nm(valid), 30, dataset.PCE_percent(valid), 'filled');
xlabel('Absorber thickness (nm)'); ylabel('Recommended/passivating 2D thickness candidates (nm)');
cb = colorbar; cb.Label.String = 'PCE (%)';
title('Final Design Map: Thickness-Dependent Passivation Strategy'); grid on; box on;
save_publication_figure(fig, outDir, baseName);
end
