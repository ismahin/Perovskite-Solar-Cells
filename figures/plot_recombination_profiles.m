function plot_recombination_profiles(profiles, labels, outDir, baseName)
fig = figure('Visible','off','Position',[100 100 800 520]);
for i = 1:numel(profiles)
    x = profiles{i}.mesh.x * 1e9;
    semilogy(x, max(profiles{i}.recombination.total, 1), 'LineWidth', 2); hold on;
end
xlabel('Position (nm)'); ylabel('Recombination rate (m^{-3} s^{-1})');
legend(labels, 'Location','best');
title('Recombination Profiles'); grid on; box on;
save_publication_figure(fig, outDir, baseName);
end
