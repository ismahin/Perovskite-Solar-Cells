function plot_passivation_sweep(dataset, outDir, baseName)
fig = figure('Visible','off','Position',[100 100 760 520]);
valid = isfinite(dataset.PCE_percent);
scatter(dataset.passivation_thickness_nm(valid), dataset.PCE_percent(valid), 24, dataset.conduction_band_offset_eV(valid), 'filled');
xlabel('2D passivation thickness (nm)'); ylabel('PCE (%)');
cb = colorbar; cb.Label.String = 'CBO (eV)';
title('2D Passivation Thickness Window'); grid on; box on;
save_publication_figure(fig, outDir, baseName);
end
