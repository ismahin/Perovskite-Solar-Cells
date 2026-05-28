function sim = solve_jv_curve(params)
%SOLVE_JV_CURVE Sweep voltage and return J-V curve plus profiles.

V = (params.solver.voltageStart_V:params.solver.voltageStep_V:params.solver.voltageStop_V).';
nV = numel(V);
J = zeros(nV,1);
profiles = cell(nV,1);
warningFlag = false(nV,1);
iters = zeros(nV,1);

for i = 1:nV
    profiles{i} = solve_dd_1d(params, V(i));
    J(i) = profiles{i}.current_A_m2;
    warningFlag(i) = profiles{i}.physical_warning_flag;
    iters(i) = profiles{i}.solver_iterations;
end

sim.params = params;
sim.voltage_V = V;
sim.current_A_m2 = J;
sim.current_mA_cm2 = safe_numeric_utils('a_m2_to_ma_cm2', J);
sim.profiles = profiles;
sim.metrics = extract_metrics(V, J, params);
sanity = physical_sanity_filter(sim, params);
sim.convergence_status = all(cellfun(@(s) s.convergence_status, profiles));
sim.solver_iterations = max(iters);
sim.physical_warning_flag = any(warningFlag) || sim.metrics.physical_warning_flag || sanity.flag;
allWarnings = {};
for i = 1:nV
    allWarnings = [allWarnings, profiles{i}.warnings]; %#ok<AGROW>
end
sim.warnings = unique(allWarnings);
sim.warnings = unique([sim.warnings, sanity.reasons]);
end
