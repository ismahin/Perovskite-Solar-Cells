function sanity = physical_sanity_filter(simOrMetrics, params)
%PHYSICAL_SANITY_FILTER Flag nonphysical or publication-risk results.

if isfield(simOrMetrics, 'metrics')
    m = simOrMetrics.metrics;
else
    m = simOrMetrics;
end
sanity.flag = false;
sanity.reasons = {};
Eg = params.absorber.bandGap_eV;

if ~isfinite(m.PCE_percent) || ~isfinite(m.Jsc_mA_cm2) || ~isfinite(m.Voc_V) || ~isfinite(m.FF_percent)
    sanity.flag = true; sanity.reasons{end+1} = 'NaN or Inf metric.';
end
if string(params.model.mode) == "single_junction" && m.PCE_percent > 31
    sanity.flag = true; sanity.reasons{end+1} = 'Single-junction PCE exceeds 31% sanity ceiling.';
end
if string(params.model.mode) == "single_junction" && m.Jsc_mA_cm2 > 28.5
    sanity.flag = true; sanity.reasons{end+1} = 'Single-junction Jsc exceeds optical sanity ceiling.';
end
if m.Voc_V > Eg - 0.10
    sanity.flag = true; sanity.reasons{end+1} = 'Voc exceeds Eg/q minus 0.1 V sanity bound.';
end
if m.FF_percent > 90
    sanity.flag = true; sanity.reasons{end+1} = 'FF exceeds 90%.';
end
if isfield(simOrMetrics, 'convergence_status') && ~simOrMetrics.convergence_status && m.PCE_percent > 20
    sanity.flag = true; sanity.reasons{end+1} = 'High-PCE result from non-converged simulation.';
end
end
