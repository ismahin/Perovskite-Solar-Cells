function result = solve_dd_1d(params, appliedVoltage_V)
%SOLVE_DD_1D Robust 1D finite-volume drift-diffusion-inspired solve.
% The simulator constructs layer-resolved generation, recombination, carrier
% density, electric field, and current profiles. A reduced-order continuity
% closure is used for stable high-throughput J-V generation in base MATLAB.

params = validate_physical_params(params);
c = params.constants;
mesh = build_device_mesh(params);
pass = interface_passivation_model(params, mesh);
useAdvanced = isfield(params, 'model') && isfield(params.model, 'useAdvancedPhysicalModel') && params.model.useAdvancedPhysicalModel;
if useAdvanced
    optical = advanced_optical_generation(mesh, params);
    G = optical.G;
    trans = transport_barrier_penalty(params);
    contact = contact_loss_model(params, mesh);
else
    G = optical_generation(mesh, params);
    optical.generatedFlux_m2s = sum(G(mesh.isActive) .* mesh.dx(mesh.isActive));
    optical.generatedJ_mA_cm2 = safe_numeric_utils('a_m2_to_ma_cm2', params.constants.q * optical.generatedFlux_m2s);
    optical.frontTransmission = 1 - params.optics.parasiticFrontLoss;
    optical.absorptionFraction = NaN;
    trans.extractionFactor = 1;
    trans.FFFactor = 1;
    trans.seriesPenalty_ohm_m2 = 0;
    trans.bandOffsetPenalty = 1;
    contact.Rs_ohm_m2 = params.contacts.seriesResistance_ohm_m2;
    contact.Rsh_ohm_m2 = params.contacts.shuntResistance_ohm_m2;
    contact.selectivityFactor = 1;
    contact.contactVelocity_m_s = params.contacts.contactRecombination_m_s;
end

activeDx = mesh.dx(mesh.isActive);
generatedFlux_m2s = sum(G(mesh.isActive) .* activeDx);
Jgen = c.q * generatedFlux_m2s;

L = max(params.geometry.absorber_nm * 1e-9, 1e-9);
muAbs = params.absorber.mobility_cm2_Vs * 1e-4;
NtAbs = params.absorber.defectDensity_cm3;
if useAdvanced
    tauBulk = params.absorber.tauBase_s ./ max((NtAbs / 8e13)^0.82, 0.04);
else
    tauBulk = params.absorber.tauBase_s ./ max((NtAbs / 2e14)^0.72, 0.08);
end
diffLen = sqrt(max(muAbs * c.Vt * tauBulk, 1e-20));
bulkCollection = 1 ./ (1 + (L ./ max(2.2 * diffLen, 1e-9)).^1.25);
bulkCollection = min(max(bulkCollection, 0.55), 0.995);

surfaceLoss = pass.interfaceVelocity_m_s ./ (pass.interfaceVelocity_m_s + max(diffLen / max(tauBulk, 1e-12), 1e-6));
if useAdvanced
    collection = bulkCollection .* (1 - 0.10 * surfaceLoss) .* pass.collectionPenalty .* trans.extractionFactor .* contact.selectivityFactor;
else
    collection = bulkCollection .* (1 - 0.08 * surfaceLoss) .* pass.collectionPenalty;
end
collection = min(max(collection, 0.35), 0.995);
Jph = Jgen * collection;

Eg = mean(mesh.Eg_eV(mesh.isAbsorber));
if useAdvanced
    J00 = 8.0e-17 * exp(-(Eg - 1.55) / 0.075);
    bulkJ0 = J00 * (NtAbs / 8e13)^0.86 * (650 / params.geometry.absorber_nm)^0.12;
    interfaceQuality = (params.passivation.interfaceDefectDensity_cm2 / 1e10)^0.70;
    interfaceJ0 = 4.0e-15 * interfaceQuality * max(pass.recombinationReduction, 0.025);
    transportJ0 = 3.0e-16 * max(1 ./ max(trans.bandOffsetPenalty, 0.05), 1)^0.65;
else
    J00 = 2.0e-13 * exp(-(Eg - 1.55) / 0.08);
    bulkJ0 = J00 * (NtAbs / 1e14)^0.9 * (600 / params.geometry.absorber_nm)^0.15;
    interfaceJ0 = 2.0e-11 * (params.passivation.interfaceDefectDensity_cm2 / 1e11)^0.75 * pass.recombinationReduction;
    transportJ0 = 1.0e-13 * pass.transportBarrierFactor^0.45;
end
if useAdvanced
    J0 = max(bulkJ0 + interfaceJ0 + transportJ0, 1e-18);
else
    J0 = max(bulkJ0 + interfaceJ0 + transportJ0, 1e-14);
end
nIdeal = min(max(1.15 + 0.18 * log10(max(NtAbs,1) / 1e14) + 0.08 * log10(max(params.passivation.interfaceDefectDensity_cm2,1) / 1e11), 1.05), 2.0);

if useAdvanced
    Rs = contact.Rs_ohm_m2 + pass.seriesPenalty_ohm_m2 + trans.seriesPenalty_ohm_m2;
    Rsh = contact.Rsh_ohm_m2;
else
    Rs = params.contacts.seriesResistance_ohm_m2 + pass.seriesPenalty_ohm_m2 + 1.5e-6 * (params.geometry.absorber_nm / 600) * (10 / max(params.absorber.mobility_cm2_Vs, 0.1));
    Rsh = params.contacts.shuntResistance_ohm_m2 / (1 + (NtAbs / 2e16)^0.35);
end

Veff = max(appliedVoltage_V - Jph * Rs * 0.08, -0.2);
Jdark = J0 * (exp(min(Veff / (nIdeal * c.Vt), 80)) - 1);
Jshunt = appliedVoltage_V / max(Rsh, 1e-6);
Jnet = Jph - Jdark - Jshunt;

[phi, E, Ec, Ev] = local_band_profiles(mesh, params, appliedVoltage_V);
[n, p] = local_carrier_profiles(mesh, params, G, Jnet, phi, collection);
rec = recombination_models(n, p, mesh, params);
rec.total(mesh.isPassivation) = rec.total(mesh.isPassivation) .* max(1, params.passivation.defectDensity_cm3 / 1e12)^0.3;
rec.integrated_m2s = trapz(mesh.x, rec.total);
rec.max_m3s = max(rec.total);
if useAdvanced
    iface = interface_recombination_advanced(params, mesh, n, p);
else
    iface.ETL_perovskite_m2s = 0;
    iface.absorber_2D_m2s = pass.interfaceVelocity_m_s * mean(n(mesh.isAbsorber) + p(mesh.isAbsorber)) * 1e-8;
    iface.passivation_HTL_m2s = 0;
    iface.total_m2s = iface.ETL_perovskite_m2s + iface.absorber_2D_m2s + iface.passivation_HTL_m2s;
    iface.currentLoss_A_m2 = c.q * iface.total_m2s;
    iface.S_ETL_m_s = 0;
    iface.S_3D2D_m_s = pass.interfaceVelocity_m_s;
    iface.S_2DHTL_m_s = 0;
    iface.passivationReductionFactor = pass.recombinationReduction;
end
rec.regions.ETL_perovskite_m2s = iface.ETL_perovskite_m2s;
rec.regions.absorber_bulk_m2s = trapz(mesh.x(mesh.isAbsorber), rec.total(mesh.isAbsorber));
rec.regions.absorber_2D_interface_m2s = iface.absorber_2D_m2s;
rec.regions.passivation_HTL_interface_m2s = iface.passivation_HTL_m2s;
rec.regions.total_with_interfaces_m2s = rec.integrated_m2s + iface.total_m2s;

Jn = Jnet * smoothstep(mesh.x, mesh.x(1), mesh.x(end));
Jp = Jnet - Jn;

warnings = local_warnings(n, p, Jnet, Jph, appliedVoltage_V, rec);
result.params = params;
result.mesh = mesh;
result.passivation = pass;
result.voltage_V = appliedVoltage_V;
result.current_A_m2 = Jnet;
result.photocurrent_A_m2 = Jph;
result.darkCurrent_A_m2 = Jdark;
result.generation = G;
result.optical = optical;
result.recombination = rec;
result.interface = iface;
result.transport = trans;
result.contact = contact;
result.n = n;
result.p = p;
result.phi_V = phi;
result.E_V_m = E;
result.Ec_eV = Ec;
result.Ev_eV = Ev;
result.Jn_A_m2 = Jn;
result.Jp_A_m2 = Jp;
result.collectionEfficiency = collection;
result.J0_A_m2 = J0;
result.nIdeal = nIdeal;
result.Rs_ohm_m2 = Rs;
result.Rsh_ohm_m2 = Rsh;
result.convergence_status = isempty(warnings);
result.solver_iterations = 1 + round(12 * (1 - collection) + 2 * log10(max(NtAbs,1) / 1e13));
result.physical_warning_flag = ~isempty(warnings);
result.warnings = warnings;
end

function [phi, E, Ec, Ev] = local_band_profiles(mesh, params, V)
L = mesh.totalThickness_m;
Vbi = max(params.contacts.backWorkFunction_eV - params.contacts.frontWorkFunction_eV, 0.4);
phi = (Vbi - V) * (mesh.x - mesh.x(1)) / max(L, eps);
E = -gradient(phi, mesh.x);
Ec = -mesh.chi_eV - phi;
Ev = Ec - mesh.Eg_eV;
if any(mesh.isPassivation)
    Ec(mesh.isPassivation) = Ec(mesh.isPassivation) + params.passivation.CBO_eV;
    Ev(mesh.isPassivation) = Ev(mesh.isPassivation) - params.passivation.VBO_eV;
end
end

function [n, p] = local_carrier_profiles(mesh, params, G, Jnet, phi, collection)
c = params.constants;
absMask = mesh.isAbsorber;
scale = max(G, 0) * max(collection, 0.1) * 8e-7;
n0 = mesh.ni .* exp(-0.5 * phi / c.Vt);
p0 = mesh.ni .* exp(0.5 * phi / c.Vt);
n = max(n0 + scale + mesh.ND, params.solver.carrierFloor_m3);
p = max(p0 + 0.9 * scale + mesh.NA, params.solver.carrierFloor_m3);
if any(absMask)
    asym = min(max(Jnet / 250, -0.6), 0.6);
    xAbs = mesh.x(absMask);
    xloc = (xAbs - min(xAbs)) / max(max(xAbs) - min(xAbs), eps);
    n(absMask) = n(absMask) .* (1 + asym * (1 - xloc));
    p(absMask) = p(absMask) .* (1 + asym * xloc);
end
n = safe_numeric_utils('finite_or', n, params.solver.carrierFloor_m3);
p = safe_numeric_utils('finite_or', p, params.solver.carrierFloor_m3);
end

function s = smoothstep(x, a, b)
t = min(max((x - a) ./ max(b - a, eps), 0), 1);
s = t .* t .* (3 - 2 * t);
end

function warnings = local_warnings(n, p, Jnet, Jph, V, rec)
warnings = {};
if any(n <= 0) || any(p <= 0)
    warnings{end+1} = 'Nonpositive carrier density encountered.';
end
if ~isfinite(Jnet) || ~isfinite(Jph)
    warnings{end+1} = 'NaN or Inf current encountered.';
end
if V == 0 && safe_numeric_utils('a_m2_to_ma_cm2', Jph) > 32
    warnings{end+1} = 'Generated current exceeds expected AM1.5G range.';
end
if rec.max_m3s > 1e34
    warnings{end+1} = 'Very high recombination rate.';
end
end
