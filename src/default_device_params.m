function params = default_device_params()
%DEFAULT_DEVICE_PARAMS Editable defaults for the 2D/3D perovskite thesis model.
% All internal calculations use SI units. Values labelled cm are converted
% at the function boundary where they enter the simulator.

params.projectName = 'MATLAB_2D3D_Perovskite_Thesis';
params.randomSeed = 42;
params.model.mode = "single_junction";
params.model.highTargetMode = "single_junction";
params.model.useAdvancedPhysicalModel = false;

params.constants.q = 1.602176634e-19;
params.constants.kB = 1.380649e-23;
params.constants.eps0 = 8.8541878128e-12;
params.constants.T = 300;
params.constants.Vt = params.constants.kB * params.constants.T / params.constants.q;
params.constants.pin_mW_cm2 = 100;
params.constants.photonFlux_m2s = 1.75e21; % AM1.5G equivalent above-bandgap photon flux for Eg ~1.55-1.60 eV.

params.mesh.defaultDx_nm = 5;
params.mesh.maxNodes = 500;

params.contacts.frontWorkFunction_eV = 4.4;
params.contacts.backWorkFunction_eV = 5.1;
params.contacts.seriesResistance_ohm_m2 = 4.5e-5;
params.contacts.shuntResistance_ohm_m2 = 1.8;

params.layerOrder = {'FTO','TiO2','Perovskite3D','Passivation2D','Spiro','Au'};
params.usePassivation = true;

params.geometry.FTO_nm = 80;
params.geometry.TiO2_nm = 40;
params.geometry.absorber_nm = 600;
params.geometry.passivation_nm = 5;
params.geometry.Spiro_nm = 180;
params.geometry.Au_nm = 80;

params.absorber.defectDensity_cm3 = 2e14;
params.absorber.mobility_cm2_Vs = 20;
params.absorber.tauBase_s = 1.2e-6;
params.absorber.bandGap_eV = 1.58;
params.absorber.electronAffinity_eV = 3.90;

params.passivation.thickness_nm = params.geometry.passivation_nm;
params.passivation.bandGap_eV = 2.25;
params.passivation.electronAffinity_eV = 3.65;
params.passivation.epsRel = 10;
params.passivation.muN_cm2_Vs = 0.5;
params.passivation.muP_cm2_Vs = 1.0;
params.passivation.defectDensity_cm3 = 3e11;
params.passivation.CBO_eV = 0.03;
params.passivation.VBO_eV = 0.02;
params.passivation.interfaceDefectDensity_cm2 = 1e10;

params.optics.alphaAbsorber_m1 = 1.2e7;
params.optics.alpha2D_m1 = 2.0e6;
params.optics.parasiticFrontLoss = 0.10;
params.optics.backReflectionGain = 0.02;
params.optics.frontReflection = 0.04;
params.optics.FTOParasiticLoss = 0.025;
params.optics.ETLParasiticLoss = 0.015;
params.optics.HTLParasiticLoss = 0.025;
params.optics.useSpectralApproximation = false;

params.recombination.Brad_m3s = 1.0e-16;
params.recombination.Cn_m6s = 1.0e-42;
params.recombination.Cp_m6s = 1.0e-42;
params.recombination.ni3D_m3 = 1.0e12;
params.recombination.ni2D_m3 = 2.0e8;
params.recombination.Sref_m_s = 60;
params.recombination.S_ETL_m_s = 35;
params.recombination.S_3D2D_m_s = 20;
params.recombination.S_2DHTL_m_s = 25;
params.recombination.ETLInterfaceDefect_cm2 = 5e10;
params.recombination.HTLInterfaceDefect_cm2 = 5e10;

params.contacts.frontSelectivity = 0.96;
params.contacts.backSelectivity = 0.96;
params.contacts.contactRecombination_m_s = 8;
params.contacts.extractionBarrier_eV = 0.03;

params.solver.voltageStart_V = 0;
params.solver.voltageStop_V = 1.30;
params.solver.voltageStep_V = 0.025;
params.solver.maxIterations = 80;
params.solver.tolerance = 1e-6;
params.solver.damping = 0.45;
params.solver.carrierFloor_m3 = 1e4;

params.sweep.debugCount = 350;
params.sweep.finalCount = 2000;
params.sweep.saveEvery = 50;
params.sweep.runFinalByDefault = false;
params.sweep.ranges.absorber_thickness_nm = [200 1000];
params.sweep.ranges.passivation_thickness_nm = [1 50];
params.sweep.ranges.absorber_defect_density_cm3 = [1e13 1e17];
params.sweep.ranges.passivation_defect_density_cm3 = [1e10 1e16];
params.sweep.ranges.interface_defect_density_cm2 = [1e9 1e14];
params.sweep.ranges.conduction_band_offset_eV = [-0.3 0.5];
params.sweep.ranges.valence_band_offset_eV = [-0.3 0.5];
params.sweep.ranges.absorber_mobility_cm2_Vs = [1 60];
params.sweep.ranges.passivation_mobility_cm2_Vs = [1e-3 2];
params.sweep.ranges.absorber_bandgap_eV = [1.50 1.62];

params.ml.testFraction = 0.15;
params.ml.validationFraction = 0.15;
params.ml.numTrees = 45;
params.ml.maxDepth = 6;
params.ml.minLeaf = 8;
params.ml.numBoostRounds = 80;
params.ml.learningRate = 0.06;
params.ml.optimizationCandidates = 4000;
params.ml.confirmTopN = 10;

params = validate_physical_params(params);
end
