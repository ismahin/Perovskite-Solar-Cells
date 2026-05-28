function plot_jv_curves(baseline, outDir, baseName)
fig = figure('Visible','off','Position',[100 100 760 520]);
plot(baseline.unpassivated.voltage_V, baseline.unpassivated.current_mA_cm2, 'LineWidth', 2); hold on;
plot(baseline.passivated.voltage_V, baseline.passivated.current_mA_cm2, 'LineWidth', 2);
yline(0,'k:');
xlabel('Voltage (V)'); ylabel('Current density (mA cm^{-2})');
legend('3D only','2D/3D passivated','Location','southwest');
title('Baseline J-V Curves'); grid on; box on;
save_publication_figure(fig, outDir, baseName);
end
