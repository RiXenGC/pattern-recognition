function results=run_lr4(recompute)
% run_lr4: reuse verified data and render required figures.
% run_lr4(true): repeat all numerical experiments, then render.
if nargin<1,recompute=false;end
root=fileparts(mfilename('fullpath'));addpath(root);
if recompute || ~isfile(fullfile(root,'results','results.mat'))
    results=compute_lr4;
else
    s=load(fullfile(root,'results','results.mat'));results=s.results;
end
test_lr4;verify_results;render_lr4;
end
