function verify_results
% Validate saved experiment coverage and print comparisons without a report.
root=fileparts(mfilename('fullpath'));
s=load(fullfile(root,'results','results.mat')); r=s.results;
assert(isfield(r,'summary'),'Experiment run is incomplete');
assert(isequal(size(r.noiseError),[5 21 3]));
assert(isequal(r.noisePercent,0:5:100));
assert(isequal(r.angleDegrees,0:20));
assert(isequal(r.scalePercent,100:-1:80));
assert(all(isfinite([r.noiseError(:);r.rotationError(:);r.scaleError(:);r.brightnessError(:)])));
assert(all(r.seconds>0));
assert(isequal(r.truth,[222 914])&&r.ncc>0.999999);
assert(all(r.baselineError(2:5)==0));
assert(all(r.noiseError(2:5,1,:)==0,'all'));
assert(all(r.rotationError(2:5,1)==0)&&all(r.scaleError(2:5,1)==0));
assert(all(r.brightnessError(2:5,:)==0,'all'));
assert(isequal(r.correctedRawXY,r.truth));
fprintf('\nPASS: full-grid coverage, finite results, positive timings, reference location, baseline, brightness, and B-20 correction.\n');
disp(r.summary);
fprintf('Noise critical thresholds for each of 3 seeds/replicates (NaN=no failure):\n');
for m=1:5
    c=nan(1,3);
    for j=1:3
        i=find(r.noiseError(m,:,j)>20,1); if ~isempty(i),c(j)=r.noisePercent(i);end
    end
    fprintf('%12s: %s\n',r.methods{m},mat2str(c));
end
% Rank the four robust methods by contiguous successful samples from zero
% distortion, rather than assuming every curve fails monotonically.
names={'Noise','Rotation','Scale'};
errors={r.noiseMedian,r.rotationError,r.scaleError};
for j=1:3
    counts=zeros(1,4);
    for m=2:5
        i=find(errors{j}(m,:)>20,1); if isempty(i),i=22;end
        counts(m-1)=i-1;
    end
    fprintf('%s: most robust = %s; least robust = %s (tested grid, ties preserved).\n', ...
        names{j},strjoin(r.methods(find(counts==max(counts))+1),', '), ...
        strjoin(r.methods(find(counts==min(counts))+1),', '));
end
% Derivatives emphasize high-frequency noise. Rotation/scale destroy the
% pure-translation model; expanded/changed frame dimensions shift top-left
% coordinates even when centers agree. The raw method is brightness-biased.
fprintf('Baseline precision: all four robust methods tie at 0 px; raw error %.3f px.\n',r.baselineError(1));
fprintf('At 100%% salt-and-pepper noise the frame contains no original signal. A small error there is a dataset/location bias, not evidence of genuine localization robustness.\n');
fprintf('These rankings describe this single image pair and the specified 20-pixel threshold only.\n');
fprintf('Component/magnitude gradient runtime ratio: %.3f\n',r.seconds(4)/r.seconds(3));
fprintf('Direct full-run time is EXTRAPOLATED from one measured column, not a completed full run.\n');
end
