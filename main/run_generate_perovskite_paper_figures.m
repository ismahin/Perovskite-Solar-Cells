function figs = run_generate_perovskite_paper_figures(projectRoot)
%RUN_GENERATE_PEROVSKITE_PAPER_FIGURES Create v2 paper-ready figures.

if nargin < 1, projectRoot = fileparts(fileparts(mfilename('fullpath'))); end
addpath(fullfile(projectRoot,'src')); addpath(fullfile(projectRoot,'configs')); addpath(fullfile(projectRoot,'ml'));
figDir = fullfile(projectRoot,'figures');
if ~exist(figDir,'dir'), mkdir(figDir); end
data = readtable(fullfile(projectRoot,'results','sweeps','final_dataset_v2.csv'));
opt = readtable(fullfile(projectRoot,'results','optimization','best_single_junction_candidates_v2.csv'));
robust = readtable(fullfile(projectRoot,'results','optimization','robust_best_designs.csv'));
s = load(fullfile(projectRoot,'results','ml','best_pce_model.mat'),'models'); models = s.models;
params = high_performance_single_junction_config();
bestParams = apply_design_params(params, opt(1,:));
bestSim = solve_jv_curve(bestParams);
base = load(fullfile(projectRoot,'results','baseline','baseline_results.mat'),'baseline');

fig_architecture(figDir);
fig_band(bestSim.profiles{1}, figDir, 'Fig2_energy_band_alignment');
fig_jv(base.baseline, bestSim, figDir);
fig_metric_vs_absorber(params, opt(1,:), figDir);
fig_metric_vs_passivation(params, opt(1,:), figDir);
fig_contour(data,'absorber_thickness_nm','passivation_thickness_nm','PCE_percent',figDir,'Fig6_PCE_absorber_passivation');
fig_contour(data,'absorber_thickness_nm','interface_defect_density_cm2','PCE_percent',figDir,'Fig7_PCE_absorber_interface_defect');
fig_contour(data,'passivation_thickness_nm','conduction_band_offset_eV','FF_percent',figDir,'Fig8_FF_passivation_band_offset');
fig_profiles(params, opt(1,:), figDir);
fig_generation_recombination(bestSim.profiles{1}, figDir);
fig_ml(models, figDir);
fig_importance(projectRoot, figDir);
fig_optimization(opt, robust, figDir);
fig_design_map(data, figDir);
write_caption_file(projectRoot);
figs = dir(fullfile(figDir,'Fig*.png'));
end

function savefig600(fig, outDir, name)
set(fig,'Color','w'); set(findall(fig,'-property','FontSize'),'FontSize',11);
savefig(fig, fullfile(outDir,[name '.fig']));
exportgraphics(fig, fullfile(outDir,[name '.png']), 'Resolution', 600);
exportgraphics(fig, fullfile(outDir,[name '.pdf']), 'ContentType','vector');
close(fig);
end

function fig_architecture(outDir)
fig = figure('Visible','off','Position',[100 100 1050 420]);
layers = {'Glass','FTO','c-TiO_2','3D perovskite','2D perovskite','Spiro-OMeTAD','Au'};
w = [0.7 0.55 0.45 2.8 0.22 0.9 0.55]; c = lines(numel(layers)); x=0;
for i=1:numel(layers), rectangle('Position',[x 0 w(i) 1],'FaceColor',c(i,:),'EdgeColor','k'); text(x+w(i)/2,0.5,layers{i},'HorizontalAlignment','center','FontWeight','bold'); x=x+w(i); end
annotation('textarrow',[0.18 0.30],[0.88 0.72],'String','AM1.5G sunlight');
annotation('textarrow',[0.48 0.30],[0.25 0.25],'String','electron extraction');
annotation('textarrow',[0.57 0.75],[0.22 0.22],'String','hole extraction');
annotation('textbox',[0.48 0.78 0.28 0.1],'String','2D passivation reduces interface recombination','EdgeColor','none','FontWeight','bold');
axis off equal; title('2D/3D Passivated Perovskite Solar Cell Architecture');
savefig600(fig,outDir,'Fig1_device_architecture');
end

function fig_band(profile,outDir,name)
fig=figure('Visible','off','Position',[100 100 850 520]); x=profile.mesh.x*1e9;
plot(x,profile.Ec_eV,'LineWidth',2); hold on; plot(x,profile.Ev_eV,'LineWidth',2);
for e=profile.mesh.layerEdges_m'*1e9, xline(e,'k:'); end
xlabel('Position (nm)'); ylabel('Energy (eV)'); legend('CBM','VBM'); title('Energy Band Alignment with CBO/VBO at 3D/2D Interface'); grid on;
text(mean(x), max(profile.Ec_eV)-0.1, 'electron extraction \leftarrow'); text(mean(x), min(profile.Ev_eV)+0.1, '\rightarrow hole extraction');
savefig600(fig,outDir,name);
end

function fig_jv(base,bestSim,outDir)
fig=figure('Visible','off'); plot(base.unpassivated.voltage_V,base.unpassivated.current_mA_cm2,'LineWidth',2); hold on; plot(base.passivated.voltage_V,base.passivated.current_mA_cm2,'LineWidth',2); plot(bestSim.voltage_V,bestSim.current_mA_cm2,'LineWidth',2); yline(0,'k:'); xlabel('Voltage (V)'); ylabel('Current density (mA cm^{-2})'); legend('Unpassivated','Baseline 2D/3D','Optimized 2D/3D'); grid on; title('Baseline and Optimized J-V Curves'); savefig600(fig,outDir,'Fig3_baseline_optimized_JV');
end

function fig_metric_vs_absorber(params,best,outDir)
vals=linspace(300,900,25)'; T=table(); for i=1:numel(vals), r=best; r.absorber_thickness_nm=vals(i); rr=simulate_design_row(params,r); T=[T;rr]; end %#ok<AGROW>
plot_metric_grid(T,'absorber_thickness_nm','Absorber thickness (nm)',outDir,'Fig4_metrics_vs_absorber_thickness');
end

function fig_metric_vs_passivation(params,best,outDir)
vals=linspace(0.5,20,25)'; T=table(); for i=1:numel(vals), r=best; r.passivation_thickness_nm=vals(i); rr=simulate_design_row(params,r); T=[T;rr]; end %#ok<AGROW>
plot_metric_grid(T,'passivation_thickness_nm','2D passivation thickness (nm)',outDir,'Fig5_metrics_vs_2D_passivation_thickness');
end

function plot_metric_grid(T,xv,xlab,outDir,name)
fig=figure('Visible','off','Position',[100 100 900 620]); m={'PCE_percent','Voc_V','Jsc_mA_cm2','FF_percent'}; y={'PCE (%)','V_{oc} (V)','J_{sc} (mA cm^{-2})','FF (%)'}; for i=1:4, subplot(2,2,i); plot(T.(xv),T.(m{i}),'o-','LineWidth',1.6); xlabel(xlab); ylabel(y{i}); grid on; end; savefig600(fig,outDir,name);
end

function fig_contour(T,xv,yv,zv,outDir,name)
fig=figure('Visible','off'); valid=isfinite(T.(zv)); y=T.(yv); if contains(yv,'defect'), y=log10(y); yl=[strrep(yv,'_',' ') ' log10']; else, yl=strrep(yv,'_',' '); end
scatter(T.(xv)(valid),y(valid),22,T.(zv)(valid),'filled'); colorbar; xlabel(strrep(xv,'_',' ')); ylabel(yl); title(strrep(name,'_',' ')); grid on; savefig600(fig,outDir,name);
end

function fig_profiles(params,best,outDir)
th=[320 best.absorber_thickness_nm 890]; labs={'thin absorber','optimal absorber','thick absorber'}; fig=figure('Visible','off'); hold on;
for i=1:3, r=best; r.absorber_thickness_nm=th(i); sim=solve_jv_curve(apply_design_params(params,r)); semilogy(sim.profiles{1}.mesh.x*1e9,max(sim.profiles{1}.recombination.total,1),'LineWidth',1.8); end
xlabel('Position (nm)'); ylabel('Recombination rate (m^{-3} s^{-1})'); legend(labs); grid on; title('Recombination Profiles'); savefig600(fig,outDir,'Fig9_recombination_profiles');
sim=solve_jv_curve(apply_design_params(params,best)); p=sim.profiles{1}; fig=figure('Visible','off'); semilogy(p.mesh.x*1e9,p.n,'LineWidth',2); hold on; semilogy(p.mesh.x*1e9,p.p,'LineWidth',2); xlabel('Position (nm)'); ylabel('Carrier density (m^{-3})'); legend('n','p'); grid on; title('Carrier Density Profile'); savefig600(fig,outDir,'Fig10_carrier_density_profile');
end

function fig_generation_recombination(p,outDir)
fig=figure('Visible','off'); yyaxis left; plot(p.mesh.x*1e9,p.generation,'LineWidth',2); ylabel('Generation (m^{-3} s^{-1})'); yyaxis right; semilogy(p.mesh.x*1e9,max(p.recombination.total,1),'LineWidth',2); ylabel('Recombination (m^{-3} s^{-1})'); xlabel('Position (nm)'); grid on; title('Generation and Recombination Profiles'); savefig600(fig,outDir,'Fig11_generation_vs_recombination');
end

function fig_ml(models,outDir)
T=models.dataset; idx=models.split.testIdx; y=T.PCE_percent(idx); yh=predict_high_accuracy_surrogates(models,T(idx,:),'PCE_percent','stacked'); e=yh-y; R2=1-sum(e.^2)/sum((y-mean(y)).^2); RMSE=sqrt(mean(e.^2)); MAE=mean(abs(e));
fig=figure('Visible','off'); scatter(y,yh,20,'filled'); hold on; lm=[min([y;yh]) max([y;yh])]; plot(lm,lm,'k--'); text(lm(1),lm(2),sprintf('R^2=%.3f\nRMSE=%.2f\nMAE=%.2f',R2,RMSE,MAE),'VerticalAlignment','top','Interpreter','none'); xlabel('Simulated PCE (%)'); ylabel('Predicted PCE (%)'); grid on; title('ML Parity Plot'); savefig600(fig,outDir,'Fig12_ML_predicted_vs_simulated_PCE');
fig=figure('Visible','off'); histogram(e,35); xlabel('Residual (% PCE)'); ylabel('Count'); grid on; title('PCE Residual Distribution'); savefig600(fig,outDir,'Fig13_PCE_residual_distribution');
end

function fig_importance(projectRoot,outDir)
imp=readtable(fullfile(projectRoot,'results','ml','feature_importance.csv')); fig=figure('Visible','off'); barh(flip(imp.permutation_RMSE_increase)); yticklabels(flip(strrep(imp.feature,'_',' '))); xlabel('Permutation importance'); grid on; title('Feature Importance'); savefig600(fig,outDir,'Fig14_feature_importance');
fig=figure('Visible','off'); T=readtable(fullfile(projectRoot,'results','sweeps','final_dataset_v2.csv')); scatter(T.absorber_thickness_nm,T.passivation_thickness_nm,24,T.PCE_percent,'filled'); colorbar; xlabel('Absorber thickness (nm)'); ylabel('2D passivation thickness (nm)'); grid on; title('Absorber thickness x passivation thickness interaction'); savefig600(fig,outDir,'Fig15_interaction_absorber_passivation');
end

function fig_optimization(opt,~,outDir)
fig=figure('Visible','off'); plot(sort(opt.simulated_PCE_percent,'descend'),'LineWidth',2); xlabel('Confirmed candidate rank'); ylabel('PCE (%)'); grid on; title('Optimization Convergence'); savefig600(fig,outDir,'Fig16_optimization_convergence');
fig=figure('Visible','off'); bar(opt.simulated_PCE_percent(1:min(10,height(opt)))); xlabel('Top design rank'); ylabel('Confirmed PCE (%)'); grid on; title('Top 10 Optimized Designs'); savefig600(fig,outDir,'Fig17_top10_optimized_designs');
end

function fig_design_map(T,outDir)
fig=figure('Visible','off'); scatter(T.absorber_thickness_nm,T.passivation_thickness_nm,24,log10(T.interface_defect_density_cm2),'filled'); colorbar; xlabel('Absorber thickness (nm)'); ylabel('2D passivation thickness (nm)'); grid on; title('Recommended Passivation and Interface Quality Map'); savefig600(fig,outDir,'Fig18_final_design_map');
end

function write_caption_file(projectRoot)
fid=fopen(fullfile(projectRoot,'full_outputs','figure_captions_v2.md'),'w');
for i=1:18, fprintf(fid,'**Figure %d.** Auto-generated paper-ready figure derived from v2 simulation, ML, or optimization outputs.\\n\\n',i); end
fclose(fid);
end
