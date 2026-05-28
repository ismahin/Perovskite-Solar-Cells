function trans = transport_barrier_penalty(params)
%TRANSPORT_BARRIER_PENALTY 2D-layer extraction, tunneling, and band offsets.

t = max(params.geometry.passivation_nm, 0);
mu = sqrt(max(params.passivation.muN_cm2_Vs * params.passivation.muP_cm2_Vs, 1e-20));
CBO = params.passivation.CBO_eV;
VBO = params.passivation.VBO_eV;
Vt = params.constants.Vt;

tunnel = exp(-max(t - 3.0, 0) / 9.0);
mobility = 1 ./ (1 + (3e-3 / mu)^0.55);
band = exp(-(max(CBO,0) + max(VBO,0)) / max(12 * Vt, 1e-6));
cliff = 1 ./ (1 + 0.45 * max(-CBO - 0.08, 0) / 0.12 + 0.35 * max(-VBO - 0.08, 0) / 0.12);

trans.extractionFactor = min(max(0.72 + 0.28 * tunnel * mobility * band * cliff, 0.58), 1.0);
trans.FFFactor = min(max(0.80 + 0.20 * tunnel * mobility * band * cliff, 0.74), 1.0);
trans.seriesPenalty_ohm_m2 = 7e-7 * (t / 5) * (0.1 / max(mu, 1e-6))^0.5 * exp((max(CBO,0)+max(VBO,0)) / 0.35);
trans.bandOffsetPenalty = band * cliff;
trans.tunnelingFactor = tunnel;
trans.mobilityFactor = mobility;
end
