function params = tandem_35_percent_config()
%TANDEM_35_PERCENT_CONFIG Optional perovskite/silicon tandem setup.

params = high_performance_single_junction_config();
params.model.mode = "tandem";
params.model.highTargetMode = "tandem";
params.absorber.bandGap_eV = 1.73;
params.sweep.ranges.absorber_bandgap_eV = [1.68 1.80];

params.tandem.siliconBandGap_eV = 1.12;
params.tandem.siliconVoc_V = 0.72;
params.tandem.siliconFF_percent = 82;
params.tandem.siliconMaxJsc_mA_cm2 = 42;
params.tandem.recombinationLayerLoss_V = 0.025;
params.tandem.opticalCouplingLoss = 0.06;
params.tandem.bottomCellQuality = 0.94;
end
