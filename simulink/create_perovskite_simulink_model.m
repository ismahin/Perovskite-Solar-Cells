function modelPath = create_perovskite_simulink_model(projectRoot)
%CREATE_PEROVSKITE_SIMULINK_MODEL Build a rich PSC Simulink dashboard.

if nargin < 1 || isempty(projectRoot)
    projectRoot = fileparts(fileparts(mfilename('fullpath')));
end

addpath(fullfile(projectRoot, 'simulink'));
addpath(fullfile(projectRoot, 'src'));
addpath(fullfile(projectRoot, 'configs'));

model = 'Perovskite_2D3D_Simulation_Dashboard';
modelPath = fullfile(projectRoot, 'simulink', [model '.slx']);
if bdIsLoaded(model)
    close_system(model, 0);
end
if exist(modelPath, 'file')
    delete(modelPath);
end

new_system(model);
open_system(model);
set_param(model, ...
    'StopTime', '0', ...
    'Solver', 'FixedStepDiscrete', ...
    'FixedStep', '1', ...
    'SimulationMode', 'normal', ...
    'ZoomFactor', 'FitSystem');

initFcn = sprintf([ ...
    'projectRoot = ''%s'';' ...
    'addpath(fullfile(projectRoot,''simulink''));' ...
    'addpath(fullfile(projectRoot,''src''));' ...
    'addpath(fullfile(projectRoot,''configs''));' ...
    'addpath(fullfile(projectRoot,''ml''));' ...
    'addpath(fullfile(projectRoot,''figures''));' ...
    'perovskite_simulink_runner(projectRoot);'], strrep(projectRoot, '''', ''''''));
set_param(model, 'InitFcn', initFcn);

add_header(model);
add_architecture_strip(model);
add_flow_map(model);
add_metric_dashboard(model);
add_output_panel(model);
add_result_signals(model);

save_system(model, modelPath);
end

function add_header(model)
add_note(model, [35 20 1420 82], ...
    '2D/3D Perovskite Solar Cell Simulation Dashboard', 23, 'bold', 'darkBlue', 'white');
add_note(model, [45 88 1410 132], ...
    'Run button workflow: load RF-optimized design -> build physical parameters -> solve the 1D device model -> extract metrics -> save J-V and summary files.', ...
    11, 'normal', 'black', 'lightBlue');
end

function add_architecture_strip(model)
add_note(model, [45 155 410 183], 'Device stack used by the simulation', 13, 'bold', 'black', 'white');
add_note(model, [720 155 1405 183], 'Core physics represented in the MATLAB numerical model', 13, 'bold', 'black', 'white');

x0 = 55;
y0 = 205;
w = [78 78 86 235 86 155 72];
names = {'Glass','FTO','TiO2','3D Perovskite Absorber','2D Layer','Spiro-OMeTAD','Au'};
colors = {'white','cyan','lightBlue','yellow','orange','green','gray'};
for i = 1:numel(names)
    add_note(model, [x0 y0 x0+w(i) y0+70], names{i}, 10, 'bold', 'black', colors{i});
    x0 = x0 + w(i);
end

physics = { ...
    'Optical generation', 'spectral AM1.5G approximation'; ...
    'Transport losses', '2D tunneling, mobility, CBO/VBO'; ...
    'Recombination', 'SRH, radiative, Auger, interfaces'; ...
    'Contacts', 'series, shunt, selectivity losses'};
x = 735;
for i = 1:size(physics,1)
    add_note(model, [x 205 x+155 275], sprintf('%s\n%s', physics{i,1}, physics{i,2}), 9, 'bold', 'black', stage_color(i));
    x = x + 168;
end
end

function add_flow_map(model)
add_note(model, [45 320 1410 352], 'Simulation flow block diagram', 15, 'bold', 'black', 'white');
add_note(model, [50 360 275 390], 'Input and design selection', 10, 'bold', 'black', 'lightBlue');
add_note(model, [345 360 1080 390], 'Physical model construction', 10, 'bold', 'black', 'lightBlue');
add_note(model, [1145 360 1405 390], 'Solver and artifacts', 10, 'bold', 'black', 'lightBlue');

trigger = add_block('simulink/Sources/Constant', [model '/Run_Trigger'], ...
    'Position', [55 455 100 485], 'Value', '1');
set_param(trigger, 'BackgroundColor', 'white');
add_note(model, [35 420 135 445], 'Run event', 9, 'bold', 'black', 'white');

stages = { ...
    'S01_RF_Candidate', [150 430 305 515], 'cyan', ...
        'RF optimized candidate', 'best_single_junction_candidates_v2.csv'; ...
    'S02_Design_Params', [350 430 505 515], 'lightBlue', ...
        'Design parameters', 'thickness, defects, mobility, bandgap'; ...
    'S03_Material_DB', [550 405 705 490], 'yellow', ...
        'Material database', 'Eg, chi, eps, mobility, traps'; ...
    'S04_Layer_Mesh', [550 535 705 620], 'yellow', ...
        '1D layer mesh', 'FTO/TiO2/3D/2D/Spiro/Au'; ...
    'S05_Optics', [760 405 915 490], 'lightBlue', ...
        'Optical generation', 'spectral approximation + parasitic loss'; ...
    'S06_Interfaces', [760 535 915 620], 'orange', ...
        '2D interfaces', 'coverage, defects, CBO/VBO'; ...
    'S07_Transport', [970 405 1125 490], 'orange', ...
        'Transport/contact losses', 'Rs, Rsh, extraction, selectivity'; ...
    'S08_Recombination', [970 535 1125 620], 'yellow', ...
        'Recombination', 'SRH + radiative + Auger + interfaces'; ...
    'S09_JV_Solver', [1180 430 1335 515], 'green', ...
        'J-V sweep solver', 'voltage grid and current closure'; ...
    'S10_Metrics_Save', [1180 560 1335 645], 'green', ...
        'Metrics and saving', 'PCE, Voc, Jsc, FF, CSV, MAT'};

for i = 1:size(stages,1)
    blockPath = [model '/' stages{i,1}];
    blk = add_block('built-in/Subsystem', blockPath, 'Position', stages{i,2});
    set_param(blk, 'BackgroundColor', stages{i,3}, 'ForegroundColor', 'black', 'FontWeight', 'bold');
    add_passthrough_ports(blockPath, stages{i,4}, stages{i,5});
    add_note(model, [stages{i,2}(1) stages{i,2}(2)-36 stages{i,2}(3) stages{i,2}(2)-7], ...
        sprintf('%s\n%s', stages{i,4}, stages{i,5}), 8, 'bold', 'black', 'white');
end

connect(model, 'Run_Trigger', 'S01_RF_Candidate');
connect(model, 'S01_RF_Candidate', 'S02_Design_Params');
connect(model, 'S02_Design_Params', 'S03_Material_DB');
connect(model, 'S03_Material_DB', 'S04_Layer_Mesh');
connect(model, 'S04_Layer_Mesh', 'S05_Optics');
connect(model, 'S05_Optics', 'S06_Interfaces');
connect(model, 'S06_Interfaces', 'S07_Transport');
connect(model, 'S07_Transport', 'S08_Recombination');
connect(model, 'S08_Recombination', 'S09_JV_Solver');
connect(model, 'S09_JV_Solver', 'S10_Metrics_Save');

add_note(model, [365 655 1075 705], ...
    'The visible blocks are a readable scientific workflow. The executable numerical model remains the MATLAB PSC solver called automatically before each Simulink run.', ...
    10, 'normal', 'black', 'white');
end

function add_metric_dashboard(model)
add_note(model, [45 745 920 778], 'Live outputs updated by the Run button', 15, 'bold', 'black', 'white');
metrics = { ...
    'PCE', 'sim_PCE_percent', '%', [70 835 155 865], [220 828 335 872]; ...
    'Voc', 'sim_Voc_V', 'V', [70 925 155 955], [220 918 335 962]; ...
    'Jsc', 'sim_Jsc_mA_cm2', 'mA/cm2', [70 1015 155 1045], [220 1008 335 1052]; ...
    'FF', 'sim_FF_percent', '%', [70 1105 155 1135], [220 1098 335 1142]; ...
    'Absorber', 'sim_absorber_thickness_nm', 'nm', [430 835 515 865], [585 828 700 872]; ...
    '2D layer', 'sim_passivation_thickness_nm', 'nm', [430 925 515 955], [585 918 700 962]; ...
    'CBO', 'sim_CBO_eV', 'eV', [430 1015 515 1045], [585 1008 700 1052]; ...
    'VBO', 'sim_VBO_eV', 'eV', [430 1105 515 1135], [585 1098 700 1142]; ...
    'Generated J', 'sim_generation_current_mA_cm2', 'mA/cm2', [790 835 875 865], [965 828 1080 872]; ...
    'Collection', 'sim_collection_efficiency', '', [790 925 875 955], [965 918 1080 962]; ...
    'Rs', 'sim_Rs_ohm_m2', 'ohm m2', [790 1015 875 1045], [965 1008 1080 1052]; ...
    'Recombination', 'sim_integrated_recombination_m2s', 'm^-2 s^-1', [790 1105 875 1135], [965 1098 1080 1142]};

for i = 1:size(metrics,1)
    labelPos = [metrics{i,4}(1)-10 metrics{i,4}(2)-43 metrics{i,4}(1)+180 metrics{i,4}(2)-12];
    add_note(model, labelPos, sprintf('%s  (%s)', metrics{i,1}, metrics{i,3}), 9, 'bold', 'black', 'white');
    c = add_block('simulink/Sources/Constant', [model '/' metrics{i,1} '_Value'], ...
        'Position', metrics{i,4}, 'Value', metrics{i,2});
    set_param(c, 'BackgroundColor', 'white');
    d = add_block('simulink/Sinks/Display', [model '/' metrics{i,1} '_Display'], ...
        'Position', metrics{i,5});
    set_param(d, 'BackgroundColor', 'lightBlue');
    add_line(model, [metrics{i,1} '_Value/1'], [metrics{i,1} '_Display/1'], 'autorouting', 'on');
end
end

function add_output_panel(model)
add_note(model, [1135 745 1410 778], 'Saved artifacts', 15, 'bold', 'black', 'white');
add_note(model, [1145 815 1400 910], ...
    ['MAT file:' newline 'results/simulink/perovskite_simulink_results.mat'], ...
    9, 'bold', 'black', 'green');
add_note(model, [1145 940 1400 1035], ...
    ['Summary table:' newline 'results/simulink/perovskite_simulink_summary.csv'], ...
    9, 'bold', 'black', 'green');
add_note(model, [1145 1065 1400 1160], ...
    ['J-V data:' newline 'results/simulink/perovskite_simulink_jv_curve.csv'], ...
    9, 'bold', 'black', 'green');
end

function add_result_signals(model)
add_block('simulink/Signal Routing/Mux', [model '/Metric_Vector_PCE_Voc_Jsc_FF'], ...
    'Position', [1170 1215 1200 1355], 'Inputs', '4');
add_block('simulink/Sinks/To Workspace', [model '/To_Workspace_Metric_Vector'], ...
    'Position', [1260 1235 1410 1285], 'VariableName', 'simulink_metric_vector', 'SaveFormat', 'Array');
add_block('simulink/Sinks/Scope', [model '/Metric_Vector_Scope'], ...
    'Position', [1260 1315 1410 1380]);

sources = {'PCE_Value','Voc_Value','Jsc_Value','FF_Value'};
for i = 1:numel(sources)
    add_line(model, [sources{i} '/1'], ['Metric_Vector_PCE_Voc_Jsc_FF/' num2str(i)], 'autorouting', 'on');
end
add_line(model, 'Metric_Vector_PCE_Voc_Jsc_FF/1', 'To_Workspace_Metric_Vector/1', 'autorouting', 'on');
add_line(model, 'Metric_Vector_PCE_Voc_Jsc_FF/1', 'Metric_Vector_Scope/1', 'autorouting', 'on');
add_note(model, [805 1245 1145 1335], ...
    'Compact output vector order: PCE, Voc, Jsc, FF. The separate displays above are easier for thesis demonstrations.', ...
    10, 'normal', 'black', 'white');
end

function add_passthrough_ports(subsystem, titleText, detailText)
add_block('simulink/Sources/In1', [subsystem '/In1'], 'Position', [25 40 55 54]);
add_block('simulink/Sinks/Out1', [subsystem '/Out1'], 'Position', [150 40 180 54]);
add_line(subsystem, 'In1/1', 'Out1/1', 'autorouting', 'on');
add_note(subsystem, [18 80 190 130], sprintf('%s\n%s', titleText, detailText), 9, 'bold', 'black', 'white');
end

function connect(model, src, dst)
add_line(model, [src '/1'], [dst '/1'], 'autorouting', 'on');
end

function add_note(model, pos, text, fontSize, fontWeight, foreground, background)
a = Simulink.Annotation(model, text);
a.Position = pos;
a.FontSize = fontSize;
a.FontWeight = fontWeight;
a.ForegroundColor = foreground;
a.BackgroundColor = background;
a.DropShadow = 'on';
end

function c = stage_color(i)
palette = {'lightBlue','orange','yellow','green'};
c = palette{mod(i-1, numel(palette)) + 1};
end
