function plot_thickness_sweep(dataset, outDir, baseName)
fig = figure('Visible','off','Position',[100 100 900 620]);
valid = isfinite(dataset.PCE_percent);
x = dataset.absorber_thickness_nm(valid);
metrics = {'PCE_percent','Jsc_mA_cm2','Voc_V','FF_percent'};
labels = {'PCE (%)','J_{sc} (mA cm^{-2})','V_{oc} (V)','FF (%)'};
for i = 1:4
    subplot(2,2,i);
    scatter(x, dataset.(metrics{i})(valid), 18, dataset.passivation_thickness_nm(valid), 'filled');
    xlabel('Absorber thickness (nm)'); ylabel(labels{i}); grid on; box on;
end
cb = colorbar('Position',[0.93 0.11 0.02 0.8]); cb.Label.String = '2D thickness (nm)';
save_publication_figure(fig, outDir, baseName);
end
