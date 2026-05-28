function iface = interface_recombination_advanced(params, mesh, n, p)
%INTERFACE_RECOMBINATION_ADVANCED Region-separated interface losses.

q = params.constants.q;
NtETL = params.recombination.ETLInterfaceDefect_cm2;
Nt3D2D = params.passivation.interfaceDefectDensity_cm2;
NtHTL = params.recombination.HTLInterfaceDefect_cm2;
t2D = max(params.geometry.passivation_nm, 0);
Nt2D = params.passivation.defectDensity_cm3;

coverage = 1 - exp(-t2D / 2.8);
passivationQuality = 1 ./ (1 + (Nt2D / 5e13)^0.45);
S_ETL = params.recombination.S_ETL_m_s * (NtETL / 1e10)^0.45;
S_3D2D_unpass = params.recombination.S_3D2D_m_s * (Nt3D2D / 1e10)^0.50;
S_3D2D = S_3D2D_unpass .* max(0.03, 1 - 0.94 * coverage * passivationQuality);
S_2DHTL = params.recombination.S_2DHTL_m_s * (NtHTL / 1e10)^0.40 * (1 + (Nt2D / 1e13)^0.25);

[~, iAbsFirst] = max(mesh.isAbsorber);
iAbs = find(mesh.isAbsorber);
iPass = find(mesh.isPassivation);
if isempty(iAbs), iAbs = 1; end
iAbsLast = iAbs(end);
if isempty(iPass)
    i2DHTL = iAbsLast;
else
    i2DHTL = iPass(end);
end

niAbs = mean(mesh.ni(mesh.isAbsorber));
excessETL = max(n(iAbsFirst) * p(iAbsFirst) - niAbs^2, 0) / max(n(iAbsFirst) + p(iAbsFirst), 1);
excess3D2D = max(n(iAbsLast) * p(iAbsLast) - niAbs^2, 0) / max(n(iAbsLast) + p(iAbsLast), 1);
excess2DHTL = max(n(i2DHTL) * p(i2DHTL) - niAbs^2, 0) / max(n(i2DHTL) + p(i2DHTL), 1);

iface.ETL_perovskite_m2s = S_ETL * excessETL;
iface.absorber_2D_m2s = S_3D2D * excess3D2D;
iface.passivation_HTL_m2s = S_2DHTL * excess2DHTL;
iface.total_m2s = iface.ETL_perovskite_m2s + iface.absorber_2D_m2s + iface.passivation_HTL_m2s;
iface.currentLoss_A_m2 = q * iface.total_m2s;
iface.S_ETL_m_s = S_ETL;
iface.S_3D2D_m_s = S_3D2D;
iface.S_2DHTL_m_s = S_2DHTL;
iface.passivationReductionFactor = S_3D2D / max(S_3D2D_unpass, eps);
end
