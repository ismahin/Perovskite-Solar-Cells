# Current Result Diagnosis

Dataset analyzed: `D:\Projects\Udoy\MATLAB_2D3D_Perovskite_Thesis\full_outputs\final_dataset.csv`

Rows: 2025. Failed or suspicious rows: 0.00%.

Best sampled PCE: 23.82% at 356.1 nm absorber and 10.9 nm 2D layer.

Metric distributions: PCE 9.37-23.82%, Voc 0.771-1.259 V, Jsc 10.32-24.45 mA/cm2, FF 82.15-86.99%.

Absorber mobility correlation with PCE: 0.477. This is strong enough to indicate that the old mobility range and loss model allowed mobility to dominate the surrogate.

Top-50 designs with passivation thicker than 20 nm: 46.0%. Top-50 designs with absorber defect density above 1e16 cm^-3: 50.0%.

## Physical Diagnosis

- The old Beer-Lambert model capped useful generation near the low-to-mid 20 mA/cm2 range, so Jsc was partly optical-generation limited.
- The old J0/interface model did not penalize high absorber defect density strongly enough, allowing some high-defect candidates to retain high Voc.
- The old 2D transport penalty was not strict enough for thick passivation, so thick 2D layers could appear competitive despite expected FF loss.
- Convergence failures did not bias the final dataset because the final run had 0.00% failed/suspicious rows.
- ML R2 was limited by sparse coverage of the high-PCE region, missing interaction features, and the simulator response changing sharply near mobility/barrier thresholds.

## Recommended v2 Changes

- Use wavelength-integrated optical approximation with explicit parasitic losses.
- Separate ETL/perovskite, 3D/2D, and 2D/HTL interface recombination.
- Restrict high-performance single-junction sweep ranges to physically plausible values.
- Add interaction features and active learning around high-PCE and high-uncertainty regions.
- Apply single-junction sanity limits: PCE <= 31%, Jsc <= 28.5 mA/cm2, FF <= 90%, and Voc <= Eg/q - 0.1 V.
