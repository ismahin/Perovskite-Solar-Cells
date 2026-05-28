function tandem = tandem_current_matching_model(topSim, params)
%TANDEM_CURRENT_MATCHING_MODEL Two-terminal perovskite/silicon estimate.

Jtop = topSim.metrics.Jsc_mA_cm2 * (1 - params.tandem.opticalCouplingLoss);
EgTop = params.absorber.bandGap_eV;
transmittedFraction = min(max((EgTop - 1.55) / 0.25, 0.25), 0.95);
Jbottom = params.tandem.siliconMaxJsc_mA_cm2 * transmittedFraction * params.tandem.bottomCellQuality;
Jt = min(Jtop, Jbottom);
Voc = topSim.metrics.Voc_V + params.tandem.siliconVoc_V - params.tandem.recombinationLayerLoss_V;
FF = min(84, 0.5 * (topSim.metrics.FF_percent + params.tandem.siliconFF_percent) - 1.5 * abs(Jtop - Jbottom) / max(Jtop, Jbottom));
PCE = Jt * Voc * FF / 100;

tandem.Jtop_mA_cm2 = Jtop;
tandem.Jbottom_mA_cm2 = Jbottom;
tandem.Jtandem_mA_cm2 = Jt;
tandem.Voc_tandem_V = Voc;
tandem.FF_tandem_percent = FF;
tandem.PCE_tandem_percent = PCE;
tandem.currentMismatch_mA_cm2 = abs(Jtop - Jbottom);
end
