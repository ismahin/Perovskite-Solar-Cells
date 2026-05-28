function optical = advanced_optical_generation(mesh, params)
%ADVANCED_OPTICAL_GENERATION Spectral-approximate generation and losses.
% The spectrum is represented by energy bins with an AM1.5G-like shape. This
% is not a transfer-matrix model; it is a transparent wavelength-integrated
% approximation suitable for high-throughput thesis sweeps.

q = params.constants.q;
Eg = mean(mesh.Eg_eV(mesh.isAbsorber));
E_eV = linspace(max(Eg, 1.05), 4.1, 180);
shape = (E_eV - 0.85).^1.25 .* exp(-E_eV / 0.72);
shape(E_eV < Eg) = 0;
shape = shape / trapz(E_eV, shape);

% Above-bandgap current limit for 1.45-1.65 eV perovskites, bounded to avoid
% unphysical single-junction photocurrent claims.
Jlim_mA_cm2 = min(28.0, max(19.5, 29.2 - 14.0 * max(Eg - 1.45, 0)));
photonFluxTotal = safe_numeric_utils('ma_cm2_to_a_m2', Jlim_mA_cm2) / q;
spectralFlux = photonFluxTotal * shape;

frontTransmission = 1 - params.optics.parasiticFrontLoss - params.optics.frontReflection ...
    - params.optics.FTOParasiticLoss - params.optics.ETLParasiticLoss;
frontTransmission = min(max(frontTransmission, 0.72), 0.96);

G = zeros(mesh.N, 1);
xActive = 0;
absorbedFlux = 0;
for i = 1:mesh.N
    if mesh.isAbsorber(i)
        alphaE = params.optics.alphaAbsorber_m1 .* (1 + 0.30 * max(E_eV - Eg, 0));
        local = trapz(E_eV, frontTransmission .* spectralFlux .* alphaE .* exp(-alphaE .* xActive));
        G(i) = local;
        absorbedFlux = absorbedFlux + local * mesh.dx(i);
        xActive = xActive + mesh.dx(i);
    elseif mesh.isPassivation(i)
        G(i) = params.optics.alpha2D_m1 * 0.04 * photonFluxTotal * exp(-params.optics.alpha2D_m1 * xActive);
        xActive = xActive + mesh.dx(i);
    end
end

G = G .* (1 + params.optics.backReflectionGain * mesh.x / max(mesh.x));
optical.G = G;
optical.generatedFlux_m2s = sum(G(mesh.isActive) .* mesh.dx(mesh.isActive));
optical.generatedJ_mA_cm2 = safe_numeric_utils('a_m2_to_ma_cm2', q * optical.generatedFlux_m2s);
optical.Jlim_mA_cm2 = Jlim_mA_cm2;
optical.frontTransmission = frontTransmission;
optical.absorptionFraction = min(optical.generatedFlux_m2s / max(photonFluxTotal, eps), 1);
optical.parasiticLossFraction = 1 - frontTransmission;
optical.absorbedFlux_m2s = absorbedFlux;
end
