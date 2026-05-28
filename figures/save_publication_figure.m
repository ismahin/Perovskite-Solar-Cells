function save_publication_figure(fig, outDir, baseName)
%SAVE_PUBLICATION_FIGURE Save FIG, PNG, PDF and TIFF when supported.

if ~exist(outDir, 'dir'), mkdir(outDir); end
set(fig, 'Color', 'w');
try
    set(findall(fig, '-property', 'FontName'), 'FontName', 'Arial');
    set(findall(fig, '-property', 'FontSize'), 'FontSize', 11);
catch
end
savefig(fig, fullfile(outDir, [baseName '.fig']));
exportgraphics(fig, fullfile(outDir, [baseName '.png']), 'Resolution', 300);
exportgraphics(fig, fullfile(outDir, [baseName '.pdf']), 'ContentType', 'vector');
try
    exportgraphics(fig, fullfile(outDir, [baseName '.tif']), 'Resolution', 300);
catch
end
close(fig);
end
