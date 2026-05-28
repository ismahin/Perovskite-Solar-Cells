function rec = recombination_models(n, p, mesh, params)
%RECOMBINATION_MODELS SRH, radiative and Auger recombination.

ni = mesh.ni;
n1 = ni;
p1 = ni;
NtRef = 1e20;
tauN = mesh.tauN ./ max((mesh.Nt ./ NtRef).^0.7, 1e-3);
tauP = mesh.tauP ./ max((mesh.Nt ./ NtRef).^0.7, 1e-3);
tauN = min(max(tauN, 1e-10), 5e-5);
tauP = min(max(tauP, 1e-10), 5e-5);

npMinus = n .* p - ni.^2;
den = tauP .* (n + n1) + tauN .* (p + p1);
Rsrh = npMinus ./ max(den, 1);
Rrad = params.recombination.Brad_m3s .* npMinus;
Raug = params.recombination.Cn_m6s .* n .* npMinus + params.recombination.Cp_m6s .* p .* npMinus;

Rsrh = max(Rsrh, 0);
Rrad = max(Rrad, 0);
Raug = max(Raug, 0);

rec.SRH = Rsrh;
rec.radiative = Rrad;
rec.Auger = Raug;
rec.total = Rsrh + Rrad + Raug;
rec.integrated_m2s = trapz(mesh.x, rec.total);
rec.max_m3s = max(rec.total);
end
