function contact = contact_loss_model(params, mesh)
%CONTACT_LOSS_MODEL Contact selectivity, recombination and resistance losses.

muAbs = max(params.absorber.mobility_cm2_Vs, 1e-6);
tAbs = params.geometry.absorber_nm / 600;
selectivityLoss = (1 - params.contacts.frontSelectivity) + (1 - params.contacts.backSelectivity);
barrierLoss = exp(max(params.contacts.extractionBarrier_eV, 0) / max(4 * params.constants.Vt, 1e-6)) - 1;

contact.Rs_ohm_m2 = params.contacts.seriesResistance_ohm_m2 ...
    + 8e-7 * tAbs * (20 / muAbs)^0.65 ...
    + 2e-6 * barrierLoss ...
    + 3e-7 * selectivityLoss * 100;
contact.Rsh_ohm_m2 = params.contacts.shuntResistance_ohm_m2 / ...
    (1 + (params.absorber.defectDensity_cm3 / 2e16)^0.4);
contact.contactVelocity_m_s = params.contacts.contactRecombination_m_s * (1 + 8 * selectivityLoss);
contact.selectivityFactor = min(max(1 - 0.08 * selectivityLoss - 0.012 * barrierLoss, 0.86), 1.0);
contact.notes = "Contact loss includes Rs, Rsh, selectivity, and extraction barrier.";
end
