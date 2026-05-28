function db = material_database(params)
%MATERIAL_DATABASE Literature-plausible material parameters.

c = params.constants;
cm2_to_m2 = 1e-4;
cm3_to_m3 = 1e6;

db.FTO = layer('FTO', 3.50, 4.00, 9.0, 20*cm2_to_m2, 1e-4*cm2_to_m2, 1e24, 0, 1e25, 1e12, 1e-12, 1e-12, 2.0e6);
db.TiO2 = layer('TiO2', 3.20, 4.00, 31.0, 0.5*cm2_to_m2, 1e-8*cm2_to_m2, 2e23, 0, 1e20, 1e8, 1e-8, 1e-8, 1.0e5);
db.Perovskite3D = layer('Perovskite3D', params.absorber.bandGap_eV, params.absorber.electronAffinity_eV, 25.0, params.absorber.mobility_cm2_Vs*cm2_to_m2, params.absorber.mobility_cm2_Vs*cm2_to_m2, 0, 0, params.absorber.defectDensity_cm3*cm3_to_m3, params.recombination.ni3D_m3, params.absorber.tauBase_s, params.absorber.tauBase_s, params.optics.alphaAbsorber_m1);
db.Passivation2D = layer('Passivation2D', params.passivation.bandGap_eV, params.passivation.electronAffinity_eV, params.passivation.epsRel, params.passivation.muN_cm2_Vs*cm2_to_m2, params.passivation.muP_cm2_Vs*cm2_to_m2, 0, 0, params.passivation.defectDensity_cm3*cm3_to_m3, params.recombination.ni2D_m3, 8e-7, 8e-7, params.optics.alpha2D_m1);
db.Spiro = layer('Spiro', 3.00, 2.20, 3.0, 1e-7*cm2_to_m2, 2e-4*cm2_to_m2, 0, 2e23, 1e21, 1e6, 1e-8, 1e-8, 1e4);
db.Au = layer('Au', 0.0, 5.10, 1.0, 1e-2, 1e-2, 0, 0, 0, 1e5, 1e-12, 1e-12, 0);

names = fieldnames(db);
for i = 1:numel(names)
    db.(names{i}).Dn = db.(names{i}).muN * c.Vt;
    db.(names{i}).Dp = db.(names{i}).muP * c.Vt;
    db.(names{i}).eps = db.(names{i}).epsRel * c.eps0;
end
end

function s = layer(name, Eg, chi, epsRel, muN, muP, ND, NA, Nt, ni, tauN, tauP, alpha)
s.name = name;
s.Eg_eV = Eg;
s.chi_eV = chi;
s.epsRel = epsRel;
s.muN = muN;
s.muP = muP;
s.ND = ND;
s.NA = NA;
s.Nt = Nt;
s.ni = ni;
s.tauN = tauN;
s.tauP = tauP;
s.alpha = alpha;
end
