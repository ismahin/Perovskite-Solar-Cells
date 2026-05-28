function pass = interface_passivation_model(params, mesh)
%INTERFACE_PASSIVATION_MODEL Coupled passivation/recombination/transport factors.

NtInt = params.passivation.interfaceDefectDensity_cm2;
Nt2D = params.passivation.defectDensity_cm3;
t2D = max(params.geometry.passivation_nm, 0);
muEff = sqrt(params.passivation.muN_cm2_Vs * params.passivation.muP_cm2_Vs);
CBO = params.passivation.CBO_eV;
VBO = params.passivation.VBO_eV;
Vt_eV = params.constants.Vt;

if ~params.usePassivation || t2D <= 0
    pass.recombinationReduction = 1.0;
    pass.interfaceVelocity_m_s = 140;
    pass.transportBarrierFactor = 1.0;
    pass.collectionPenalty = 1.0;
    pass.seriesPenalty_ohm_m2 = 0;
    pass.notes = "No 2D passivation layer.";
    return;
end

coverage = 1 - exp(-t2D / 3.5);
quality = 1 ./ (1 + (Nt2D / 2e14)^0.35);
interfaceQuality = 1 ./ (1 + (NtInt / 5e11)^0.55);
pass.recombinationReduction = max(0.02, 1 - 0.93 * coverage * quality * interfaceQuality);
pass.interfaceVelocity_m_s = params.recombination.Sref_m_s * (NtInt / 1e11)^0.55 * pass.recombinationReduction;

electronBarrier = max(CBO, 0);
holeBarrier = max(VBO, 0);
alignmentPenalty = exp((electronBarrier + holeBarrier) / max(3 * Vt_eV, 1e-6));
mobilityPenalty = 1 + (0.05 / max(muEff, 1e-6))^0.55;
thicknessPenalty = 1 + (t2D / 18)^2;
pass.transportBarrierFactor = alignmentPenalty * mobilityPenalty * thicknessPenalty;
pass.collectionPenalty = 1 ./ pass.transportBarrierFactor.^0.05;
pass.collectionPenalty = min(max(pass.collectionPenalty, 0.78), 1.02);

eps2D = mean(mesh.epsRel(mesh.isPassivation));
if isempty(eps2D) || ~isfinite(eps2D)
    eps2D = params.passivation.epsRel;
end
pass.seriesPenalty_ohm_m2 = 1.5e-6 * (t2D / 10) * (0.1 / max(muEff, 1e-5)) * (10 / max(eps2D, 1));
pass.notes = "2D layer reduces interface recombination but can add extraction resistance.";
end
