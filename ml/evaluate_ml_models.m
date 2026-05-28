function perf = evaluate_ml_models(models)
%EVALUATE_ML_MODELS Compute R2, RMSE, MAE and MAPE on validation/test splits.

T = models.validDataset;
methods = {'linear','forest','boosted'};
rows = {};
for t = 1:numel(models.targets)
    target = models.targets{t};
    y = T.(target);
    for s = ["validation", "test"]
        idx = models.split.(s + "Idx");
        for m = 1:numel(methods)
            yh = predict_regression_models(models, T(idx,:), target, methods{m});
            r = metric_row(target, methods{m}, char(s), y(idx), yh);
            rows(end+1,:) = r; %#ok<AGROW>
        end
    end
end
perf = cell2table(rows, 'VariableNames', {'target','model','split','R2','RMSE','MAE','MAPE_percent'});
end

function row = metric_row(target, method, split, y, yh)
err = yh - y;
ssRes = sum(err.^2);
ssTot = sum((y - mean(y)).^2);
R2 = 1 - ssRes / max(ssTot, eps);
RMSE = sqrt(mean(err.^2));
MAE = mean(abs(err));
MAPE = mean(abs(err) ./ max(abs(y), 1e-9)) * 100;
row = {target, method, split, R2, RMSE, MAE, MAPE};
end
