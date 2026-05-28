function rowOut = simulate_design_row(baseParams, sample)
%SIMULATE_DESIGN_ROW Run one design point and return a sweep table row.

try
    p = apply_design_params(baseParams, sample);
    sim = solve_jv_curve(p);
    prof0 = sim.profiles{1};
    rowOut = sample(:, :);
    rowOut.absorber_mobility = sample.absorber_mobility_cm2_Vs;
    rowOut.passivation_mobility = sample.passivation_mobility_cm2_Vs;
    if ~any(strcmp(rowOut.Properties.VariableNames, 'absorber_bandgap_eV'))
        rowOut.absorber_bandgap_eV = p.absorber.bandGap_eV;
    end
    rowOut.Voc_V = sim.metrics.Voc_V;
    rowOut.Jsc_mA_cm2 = sim.metrics.Jsc_mA_cm2;
    rowOut.FF_percent = sim.metrics.FF_percent;
    rowOut.PCE_percent = sim.metrics.PCE_percent;
    rowOut.max_recombination = prof0.recombination.max_m3s;
    rowOut.integrated_recombination = prof0.recombination.integrated_m2s;
    rowOut.recombination_loss_score = prof0.recombination.regions.total_with_interfaces_m2s ./ max(prof0.optical.generatedFlux_m2s, eps);
    rowOut.generation_current_mA_cm2 = prof0.optical.generatedJ_mA_cm2;
    rowOut.collection_efficiency = prof0.collectionEfficiency;
    rowOut.Rs_ohm_m2 = prof0.Rs_ohm_m2;
    rowOut.Rsh_ohm_m2 = prof0.Rsh_ohm_m2;
    rowOut.interface_ETL_perovskite = prof0.recombination.regions.ETL_perovskite_m2s;
    rowOut.interface_absorber_2D = prof0.recombination.regions.absorber_2D_interface_m2s;
    rowOut.interface_2D_HTL = prof0.recombination.regions.passivation_HTL_interface_m2s;
    rowOut.transport_extraction_factor = prof0.transport.extractionFactor;
    rowOut.transport_FF_factor = prof0.transport.FFFactor;
    rowOut.convergence_status = double(sim.convergence_status);
    rowOut.solver_iterations = sim.solver_iterations;
    rowOut.physical_warning_flag = double(sim.physical_warning_flag);
catch ME
    rowOut = sample(:, :);
    rowOut.absorber_mobility = sample.absorber_mobility_cm2_Vs;
    rowOut.passivation_mobility = sample.passivation_mobility_cm2_Vs;
    rowOut.Voc_V = NaN;
    rowOut.Jsc_mA_cm2 = NaN;
    rowOut.FF_percent = NaN;
    rowOut.PCE_percent = NaN;
    rowOut.max_recombination = NaN;
    rowOut.integrated_recombination = NaN;
    rowOut.recombination_loss_score = NaN;
    rowOut.generation_current_mA_cm2 = NaN;
    rowOut.collection_efficiency = NaN;
    rowOut.Rs_ohm_m2 = NaN;
    rowOut.Rsh_ohm_m2 = NaN;
    rowOut.interface_ETL_perovskite = NaN;
    rowOut.interface_absorber_2D = NaN;
    rowOut.interface_2D_HTL = NaN;
    rowOut.transport_extraction_factor = NaN;
    rowOut.transport_FF_factor = NaN;
    rowOut.convergence_status = 0;
    rowOut.solver_iterations = 0;
    rowOut.physical_warning_flag = 1;
    rowOut.error_message = string(ME.message);
end
end
