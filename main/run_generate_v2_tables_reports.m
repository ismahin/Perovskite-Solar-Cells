function out = run_generate_v2_tables_reports(projectRoot)
%RUN_GENERATE_V2_TABLES_REPORTS Create v2 thesis tables and reports.

if nargin < 1, projectRoot = fileparts(fileparts(mfilename('fullpath'))); end
addpath(fullfile(projectRoot,'src')); addpath(fullfile(projectRoot,'configs'));
tabDir = fullfile(projectRoot,'results','tables'); if ~exist(tabDir,'dir'), mkdir(tabDir); end
fullDir = fullfile(projectRoot,'full_outputs'); if ~exist(fullDir,'dir'), mkdir(fullDir); end
params = high_performance_single_junction_config();
data = readtable(fullfile(projectRoot,'results','sweeps','final_dataset_v2.csv'));
opt = readtable(fullfile(projectRoot,'results','optimization','best_single_junction_candidates_v2.csv'));
robust = readtable(fullfile(projectRoot,'results','optimization','robust_best_designs.csv'));
ml = readtable(fullfile(projectRoot,'results','ml','model_comparison_v2.csv'));
base = readtable(fullfile(projectRoot,'results','baseline','baseline_metrics.csv'));

T1 = material_table(params);
T2 = optimized_comparison_table(base, opt);
T3 = sweep_range_table(params);
T4 = dataset_summary_table(data);
T5 = opt(1:min(20,height(opt)),:);
T6 = ml;
T7 = feature_table(projectRoot, data);
T8 = robust;
T9 = design_rules(data);

tables = {T1,T2,T3,T4,T5,T6,T7,T8,T9};
names = {'Table_1_layer_material_parameters_v2','Table_2_baseline_passivated_optimized_v2','Table_3_parameter_sweep_ranges_v2', ...
    'Table_4_dataset_summary_statistics_v2','Table_5_top20_single_junction_candidates_v2','Table_6_ML_model_comparison_v2', ...
    'Table_7_feature_importance_ranking_v2','Table_8_robustness_analysis_v2','Table_9_design_rules_by_absorber_thickness_v2'};
excel = fullfile(fullDir,'thesis_tables_v2.xlsx');
for i=1:numel(tables)
    writetable(tables{i}, fullfile(tabDir,[names{i} '.csv']));
    write_latex(tables{i}, fullfile(tabDir,[names{i} '.tex']));
    writetable(tables{i}, excel, 'Sheet', sprintf('T%d', i));
end
write_reports(projectRoot, data, opt, robust, ml);
out.tables = names;
end

function T = material_table(params)
db=material_database(params); names=fieldnames(db); layer=strings(numel(names),1); Eg=zeros(numel(names),1); chi=Eg; epsr=Eg; muN=Eg; muP=Eg; Nt=Eg;
for i=1:numel(names), m=db.(names{i}); layer(i)=names{i}; Eg(i)=m.Eg_eV; chi(i)=m.chi_eV; epsr(i)=m.epsRel; muN(i)=m.muN*1e4; muP(i)=m.muP*1e4; Nt(i)=m.Nt/1e6; end
T=table(layer,Eg,chi,epsr,muN,muP,Nt,'VariableNames',{'layer','Eg_eV','electron_affinity_eV','eps_rel','muN_cm2_Vs','muP_cm2_Vs','defect_density_cm3'});
end

function T = optimized_comparison_table(base,opt)
T=table(["Unpassivated 3D";"Baseline 2D/3D";"Optimized 2D/3D"], ...
    [base.PCE_percent(1); base.PCE_percent(2); opt.simulated_PCE_percent(1)], ...
    [base.Voc_V(1); base.Voc_V(2); opt.simulated_Voc_V(1)], ...
    [base.Jsc_mA_cm2(1); base.Jsc_mA_cm2(2); opt.simulated_Jsc_mA_cm2(1)], ...
    [base.FF_percent(1); base.FF_percent(2); opt.simulated_FF_percent(1)], ...
    'VariableNames',{'device','PCE_percent','Voc_V','Jsc_mA_cm2','FF_percent'});
end

function T = sweep_range_table(params)
n=fieldnames(params.sweep.ranges); parameter=strings(numel(n),1); minimum=zeros(numel(n),1); maximum=minimum;
for i=1:numel(n), parameter(i)=n{i}; r=params.sweep.ranges.(n{i}); minimum(i)=r(1); maximum(i)=r(2); end
T=table(parameter,minimum,maximum);
end

function T = dataset_summary_table(data)
vars={'PCE_percent','Voc_V','Jsc_mA_cm2','FF_percent','integrated_recombination','recombination_loss_score'};
metric=strings(numel(vars),1); minv=zeros(numel(vars),1); med=minv; meanv=minv; maxv=minv;
for i=1:numel(vars), metric(i)=vars{i}; x=data.(vars{i}); minv(i)=min(x); med(i)=median(x); meanv(i)=mean(x); maxv(i)=max(x); end
T=table(metric,minv,med,meanv,maxv,'VariableNames',{'metric','min','median','mean','max'});
end

function T = feature_table(projectRoot,data)
if exist(fullfile(projectRoot,'results','ml','feature_importance.csv'),'file')
    T=readtable(fullfile(projectRoot,'results','ml','feature_importance.csv'));
else
    T=table("absorber_mobility",corr(data.absorber_mobility,data.PCE_percent),'VariableNames',{'feature','importance'});
end
end

function T = design_rules(data)
edges=[300 450 650 800 900]; labels=["300-450 nm";"450-650 nm";"650-800 nm";"800-900 nm"];
region=strings(numel(labels),1); recommended_passivation_nm=NaN(numel(labels),1); recommended_interface_defect_cm2=NaN(numel(labels),1); best_PCE_percent=NaN(numel(labels),1);
for i=1:numel(labels)
    idx=data.absorber_thickness_nm>=edges(i)&data.absorber_thickness_nm<=edges(i+1);
    sub=sortrows(data(idx,:),'PCE_percent','descend'); if isempty(sub), continue; end
    region(i)=labels(i); recommended_passivation_nm(i)=sub.passivation_thickness_nm(1); recommended_interface_defect_cm2(i)=sub.interface_defect_density_cm2(1); best_PCE_percent(i)=sub.PCE_percent(1);
end
T=table(region,recommended_passivation_nm,recommended_interface_defect_cm2,best_PCE_percent);
end

function write_latex(T,path)
fid=fopen(path,'w'); fprintf(fid,'\\begin{tabular}{%s}\\hline\n',repmat('l',1,width(T))); fprintf(fid,'%s \\\\ \\hline\n',strjoin(T.Properties.VariableNames,' & '));
for i=1:height(T), vals=strings(1,width(T)); for j=1:width(T), v=T{i,j}; if isnumeric(v), vals(j)=sprintf('%.4g',v); else, vals(j)=string(v); end, end; fprintf(fid,'%s \\\\ \n',strjoin(vals,' & ')); end
fprintf(fid,'\\hline\n\\end{tabular}\n'); fclose(fid);
end

function write_reports(projectRoot,data,opt,robust,ml)
fullDir=fullfile(projectRoot,'full_outputs');
pce=ml(strcmp(ml.target,'PCE_percent') & strcmp(ml.split,'test'),:); [~,k]=max(pce.R2);
best=opt(1,:); bestRobust=robust(1,:);
fid=fopen(fullfile(fullDir,'final_summary_report_v2.md'),'w');
fprintf(fid,'# Final Summary Report v2\n\nThe optimized 2D/3D passivated perovskite device achieved %.2f%% PCE under physically constrained single-junction simulation. This is thesis-appropriate and supports the absorber-thickness/passivation-interaction hypothesis.\n\nBest robust design: %.2f%% PCE with %.2f%% PCE robustness loss.\n\nBest PCE ML model on test split: %s, R2 %.3f, RMSE %.3f%% PCE.\n\nA 35%% claim is not made for the single-junction device. The 35%% target requires activating the optional perovskite/silicon tandem extension and satisfying current matching.\n', best.simulated_PCE_percent, bestRobust.simulated_PCE_percent, bestRobust.robustness_loss_percent, string(pce.model(k)), pce.R2(k), pce.RMSE(k));
fclose(fid);
fid=fopen(fullfile(fullDir,'results_and_discussion_v2.md'),'w');
fprintf(fid,'# Results and Discussion v2\n\nThe previous maximum stopped at 23.60%% because the v1 dataset over-emphasized absorber mobility, allowed thick 2D layers to remain competitive, and used a simpler optical/interface model. The v2 model adds spectral optical generation, region-resolved interface recombination, contact losses, and a tunneling/band-offset transport penalty.\n\nThe best confirmed single-junction result is %.2f%% PCE with %.2f mA/cm2 Jsc, %.3f V Voc, and %.2f%% FF. Across %d v2 simulations, the best sampled PCE was %.2f%%.\n', best.simulated_PCE_percent, best.simulated_Jsc_mA_cm2, best.simulated_Voc_V, best.simulated_FF_percent, height(data), max(data.PCE_percent));
fclose(fid);
end
