function [X, featureNames, transform] = build_surrogate_features(T, transform)
%BUILD_SURROGATE_FEATURES Feature matrix with log and interaction terms.

baseNames = {'absorber_thickness_nm','passivation_thickness_nm','absorber_defect_density_cm3', ...
    'passivation_defect_density_cm3','interface_defect_density_cm2','conduction_band_offset_eV', ...
    'valence_band_offset_eV','absorber_mobility','passivation_mobility','absorber_bandgap_eV'};

if ~any(strcmp(T.Properties.VariableNames, 'absorber_bandgap_eV'))
    T.absorber_bandgap_eV = 1.56 * ones(height(T),1);
end
if ~any(strcmp(T.Properties.VariableNames, 'recombination_loss_score'))
    if any(strcmp(T.Properties.VariableNames, 'integrated_recombination')) && any(strcmp(T.Properties.VariableNames, 'Jsc_mA_cm2'))
        T.recombination_loss_score = T.integrated_recombination ./ max(T.Jsc_mA_cm2, eps);
    else
        T.recombination_loss_score = 1e-3 * ones(height(T),1);
    end
end

A = T.absorber_thickness_nm;
P = T.passivation_thickness_nm;
Id = T.interface_defect_density_cm2;
CBO = T.conduction_band_offset_eV;
VBO = T.valence_band_offset_eV;
muA = T.absorber_mobility;
muP = T.passivation_mobility;

Xraw = [A, P, log10(max(T.absorber_defect_density_cm3,realmin)), ...
    log10(max(T.passivation_defect_density_cm3,realmin)), log10(max(Id,realmin)), ...
    CBO, VBO, log10(max(muA,realmin)), log10(max(muP,realmin)), T.absorber_bandgap_eV, ...
    A.*P/1e4, A.*log10(max(Id,realmin))/1e3, P.*CBO, P.*VBO, ...
    log10(max(muA,realmin)./max(muP,realmin)), max(CBO,0), max(VBO,0), ...
    max(-CBO,0), max(-VBO,0), log10(max(T.recombination_loss_score,realmin))];

featureNames = [baseNames, {'absorber_x_passivation','absorber_x_interface_log', ...
    'passivation_x_CBO','passivation_x_VBO','mobility_ratio_log','positive_CBO','positive_VBO', ...
    'negative_CBO','negative_VBO','recombination_to_generation_log'}];

if nargin < 2 || isempty(transform)
    transform.mu = mean(Xraw,1,'omitnan');
    transform.sig = std(Xraw,0,1,'omitnan');
    transform.sig(transform.sig == 0 | ~isfinite(transform.sig)) = 1;
end
X = (Xraw - transform.mu) ./ transform.sig;
X(~isfinite(X)) = 0;
end
