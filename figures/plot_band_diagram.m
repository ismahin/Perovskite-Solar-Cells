function plot_band_diagram(profile, outDir, baseName)
fig = figure('Visible','off','Position',[100 100 820 520]);
xnm = profile.mesh.x * 1e9;
plot(xnm, profile.Ec_eV, 'LineWidth', 2); hold on;
plot(xnm, profile.Ev_eV, 'LineWidth', 2);
xlabel('Position (nm)'); ylabel('Energy (eV)');
legend('Conduction band','Valence band','Location','best');
title('Band Alignment with 2D Passivation Layer'); grid on; box on;
yl = ylim;
edges = profile.mesh.layerEdges_m * 1e9;
for i = 2:numel(edges)-1
    xline(edges(i), 'k:', 'LineWidth', 0.8);
end
ylim(yl);
save_publication_figure(fig, outDir, baseName);
end
