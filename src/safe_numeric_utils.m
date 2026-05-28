function out = safe_numeric_utils(action, varargin)
%SAFE_NUMERIC_UTILS Small unit conversions and numerical guards.

switch lower(action)
    case 'nm_to_m'
        out = varargin{1} * 1e-9;
    case 'cm3_to_m3'
        out = varargin{1} * 1e6;
    case 'cm2_to_m2'
        out = varargin{1} * 1e4;
    case 'cm2vs_to_m2vs'
        out = varargin{1} * 1e-4;
    case 'a_m2_to_ma_cm2'
        out = varargin{1} * 0.1;
    case 'ma_cm2_to_a_m2'
        out = varargin{1} * 10;
    case 'floor_positive'
        out = max(varargin{1}, varargin{2});
    case 'finite_or'
        x = varargin{1};
        fallback = varargin{2};
        x(~isfinite(x)) = fallback;
        out = x;
    case 'log_sample'
        lo = varargin{1}; hi = varargin{2}; u = varargin{3};
        out = 10.^(log10(lo) + u .* (log10(hi) - log10(lo)));
    otherwise
        error('Unknown safe_numeric_utils action: %s', action);
end
end
