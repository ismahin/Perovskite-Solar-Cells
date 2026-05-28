function params = high_performance_single_junction_config()
%HIGH_PERFORMANCE_SINGLE_JUNCTION_CONFIG Physically constrained v2 PSC setup.

params = default_device_params();
params.model.mode = "single_junction";
params.model.highTargetMode = "single_junction";
params.model.useAdvancedPhysicalModel = true;
params.randomSeed = 142;

params.geometry.absorber_nm = 650;
params.geometry.passivation_nm = 5;

params.absorber.bandGap_eV = 1.56;
params.absorber.defectDensity_cm3 = 8e13;
params.absorber.mobility_cm2_Vs = 35;
params.absorber.tauBase_s = 2.0e-6;

params.passivation.defectDensity_cm3 = 8e10;
params.passivation.interfaceDefectDensity_cm2 = 5e9;
params.passivation.muN_cm2_Vs = 0.8;
params.passivation.muP_cm2_Vs = 1.2;
params.passivation.CBO_eV = 0.02;
params.passivation.VBO_eV = 0.01;

params.optics.useSpectralApproximation = true;
params.optics.parasiticFrontLoss = 0.055;
params.optics.frontReflection = 0.035;
params.optics.FTOParasiticLoss = 0.018;
params.optics.ETLParasiticLoss = 0.010;
params.optics.HTLParasiticLoss = 0.018;
params.optics.backReflectionGain = 0.035;
params.optics.alphaAbsorber_m1 = 1.35e7;

params.recombination.Brad_m3s = 8.0e-17;
params.recombination.Cn_m6s = 8.0e-43;
params.recombination.Cp_m6s = 8.0e-43;
params.recombination.S_ETL_m_s = 18;
params.recombination.S_3D2D_m_s = 12;
params.recombination.S_2DHTL_m_s = 14;
params.recombination.ETLInterfaceDefect_cm2 = 2e10;
params.recombination.HTLInterfaceDefect_cm2 = 2e10;

params.contacts.seriesResistance_ohm_m2 = 2.8e-5;
params.contacts.shuntResistance_ohm_m2 = 4.0;
params.contacts.frontSelectivity = 0.985;
params.contacts.backSelectivity = 0.985;
params.contacts.contactRecombination_m_s = 3.5;
params.contacts.extractionBarrier_eV = 0.015;
params.solver.voltageStop_V = 1.45;
params.solver.voltageStep_V = 0.025;

params.sweep.debugCount = 500;
params.sweep.finalCount = 8000;
params.sweep.saveEvery = 100;
params.sweep.ranges.absorber_thickness_nm = [300 900];
params.sweep.ranges.passivation_thickness_nm = [0.5 20];
params.sweep.ranges.absorber_defect_density_cm3 = [1e12 1e16];
params.sweep.ranges.passivation_defect_density_cm3 = [1e9 1e14];
params.sweep.ranges.interface_defect_density_cm2 = [1e8 1e13];
params.sweep.ranges.conduction_band_offset_eV = [-0.2 0.3];
params.sweep.ranges.valence_band_offset_eV = [-0.2 0.3];
params.sweep.ranges.absorber_mobility_cm2_Vs = [1 100];
params.sweep.ranges.passivation_mobility_cm2_Vs = [1e-5 10];
params.sweep.ranges.absorber_bandgap_eV = [1.45 1.65];

params.ml.testFraction = 0.10;
params.ml.validationFraction = 0.10;
params.ml.numTrees = 90;
params.ml.maxDepth = 8;
params.ml.minLeaf = 6;
params.ml.numBoostRounds = 140;
params.ml.learningRate = 0.045;
params.ml.optimizationCandidates = 12000;
params.ml.confirmTopN = 50;

params = validate_physical_params(params);
end
