function G = optical_generation(mesh, params)
%OPTICAL_GENERATION Beer-Lambert generation profile in active layers.

G = zeros(mesh.N, 1);
frontLoss = params.optics.parasiticFrontLoss;
flux = params.constants.photonFlux_m2s * (1 - frontLoss);

activeSeen_m = 0;
for i = 1:mesh.N
    if mesh.isActive(i)
        alpha = mesh.alpha(i);
        G(i) = flux * alpha * exp(-alpha * activeSeen_m);
        activeSeen_m = activeSeen_m + mesh.dx(i);
    end
end

if params.optics.backReflectionGain > 0
    G = G .* (1 + params.optics.backReflectionGain * (mesh.x / max(mesh.x)));
end
end
