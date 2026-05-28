function metrics = extract_metrics(V, J_A_m2, params)
%EXTRACT_METRICS Extract Jsc, Voc, FF and PCE from power-producing J-V data.

J_mA_cm2 = safe_numeric_utils('a_m2_to_ma_cm2', J_A_m2);
Jsc = interp1(V, J_mA_cm2, 0, 'linear', 'extrap');

if any(J_mA_cm2 <= 0) && any(J_mA_cm2 >= 0)
    Voc = interp1(flip(J_mA_cm2), flip(V), 0, 'linear', 'extrap');
else
    Voc = NaN;
end

P_mW_cm2 = V .* J_mA_cm2;
[Pmax, idx] = max(P_mW_cm2);
Vmp = V(idx);
Jmp = J_mA_cm2(idx);
if isfinite(Voc) && Voc > 0 && Jsc > 0
    FF = 100 * Pmax / (Voc * Jsc);
else
    FF = NaN;
end
PCE = 100 * Pmax / params.constants.pin_mW_cm2;

warnings = {};
if Jsc < 0 || Jsc > 32
    warnings{end+1} = sprintf('Jsc %.2f mA/cm2 outside broad physical sanity range.', Jsc);
end
if ~isfinite(Voc) || Voc < 0.4 || Voc > 1.45
    warnings{end+1} = sprintf('Voc %.3f V outside broad physical sanity range.', Voc);
end
if ~isfinite(FF) || FF < 25 || FF > 90
    warnings{end+1} = sprintf('FF %.2f percent outside broad physical sanity range.', FF);
end
if ~isfinite(PCE) || PCE < 1 || PCE > 35
    warnings{end+1} = sprintf('PCE %.2f percent outside broad physical sanity range.', PCE);
end

metrics.Jsc_mA_cm2 = Jsc;
metrics.Voc_V = Voc;
metrics.FF_percent = FF;
metrics.PCE_percent = PCE;
metrics.Vmp_V = Vmp;
metrics.Jmp_mA_cm2 = Jmp;
metrics.Pmax_mW_cm2 = Pmax;
metrics.physical_warning_flag = ~isempty(warnings);
metrics.warnings = warnings;
end
