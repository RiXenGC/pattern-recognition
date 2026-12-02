function results=compute_lr4
% Run in MATLAB R2021a+ with Image Processing Toolbox: results=run_lr4;
% Produces numerical MAT data and PNG plots only; no written report.
% Coordinates are MATLAB 1-based [x,y]. All experiments use original sizes.
root=fileparts(mfilename('fullpath')); addpath(root);
out=fullfile(root,'results'); if ~exist(out,'dir'),mkdir(out);end
diary(fullfile(out,'console.log')); finish=onCleanup(@()diary('off'));
test_lr4;
A=double(imread(fullfile(root,'data','concordorthophoto.png')));
B=double(imread(fullfile(root,'data','westconcordorthophoto.png')));
methods={'raw','phase','gradient','gradient_xy','contour'};
fprintf('Map: %dx%d; frame: %dx%d\n',size(A),size(B));
% Independent normalized spatial matching establishes the common reference.
N=normxcorr2(B,A); h=size(B,1); w=size(B,2);
V=N(h:size(A,1),w:size(A,2)); [ncc,i]=max(V(:));
[y,x]=ind2sub(size(V),i); truth=[x y]; clear N V;
fprintf('NCC reference [x y]=[%d %d], NCC=%.8f\n',truth,ncc);
results.truth=truth; results.ncc=ncc; results.methods=methods;
results.mapSize=size(A); results.frameSize=size(B); results.threshold=20;
results.coordinateConvention='1-based top-left; geometric center errors also saved';
results.noisePercent=0:5:100; results.angleDegrees=0:20;
results.scalePercent=100:-1:80; results.brightness=[-100 -50 -20 0 20 50 100];
results.noiseRepeats=3; results.seed=20261123;
results.noiseError=zeros(5,21,3); results.rotationError=zeros(5,21);
results.scaleError=zeros(5,21); results.brightnessError=zeros(5,7);
results.rotationCenterError=zeros(5,21); results.scaleCenterError=zeros(5,21);
% Baseline warm-up, then three timings INCLUDING map features and FFT.
for m=1:5
    [R,cache]=SpectralCorr(A,B,methods{m});
    [xy,pk]=locate(R,size(B)); results.baselineXY(m,:)=xy;
    results.baselineError(m)=norm(xy-truth); results.baselinePeak(m)=pk;
    if m==2, assert(isequal(xy,truth),'Phase and independent NCC disagree'); end
    clear cache;
    times=zeros(1,3);
    for rep=1:3
        t=tic; R=SpectralCorr(A,B,methods{m}); times(rep)=toc(t);
    end
    results.seconds(m)=median(times); results.timingSamples(m,:)=times;
    fprintf('%s: xy=[%d %d], error=%.3f px, %.4f seconds\n',methods{m},xy,results.baselineError(m),results.seconds(m));
end
R=FindCorr(A,B-20); results.correctedRawXY=locate(R,size(B)); clear R;
% Literal direct formula: one complete column, extrapolate remaining columns.
DirectCorr(A(1:10,1:10),B(1:3,1:3),1,false); % JIT warm-up
t=tic; D=DirectCorr(A,B,1,true); results.directSampleSeconds=toc(t);
results.directEstimatedSeconds=results.directSampleSeconds*(size(A,2)-w+1);
R=FindCorr(A,B); assert(max(abs(D-R(1:size(D,1),1)))<1e-3); clear D R;
results.estimatedSpeedup=results.directEstimatedSeconds/results.seconds(1);
fprintf('Direct: measured one column %.3fs; extrapolated full %.1fs; estimated speedup %.1fx\n',results.directSampleSeconds,results.directEstimatedSeconds,results.estimatedSpeedup);
% Every method receives identical noise samples. Frame FFT is recalculated;
% map features/FFT are cached for these sweeps, not for baseline timings.
for m=1:5
    fprintf('Experiments: %s\n',methods{m});
    [~,cache]=SpectralCorr(A,B,methods{m});
    for j=1:7
        R=SpectralCorr(A,B+results.brightness(j),methods{m},cache);
        results.brightnessError(m,j)=norm(locate(R,size(B))-truth);
    end
    rng(results.seed,'twister');
    for j=1:21
        for rep=1:3
            T=255*imnoise(B/255,'salt & pepper',results.noisePercent(j)/100);
            R=SpectralCorr(A,T,methods{m},cache); xy=locate(R,size(T));
            results.noiseError(m,j,rep)=norm(xy-truth);
            results.noiseXY(m,j,rep,:)=xy;
        end
        % Default imrotate uses nearest interpolation and expanded canvas.
        T=imrotate(B,results.angleDegrees(j),'nearest','loose');
        R=SpectralCorr(A,T,methods{m},cache); xy=locate(R,size(T));
        results.rotationError(m,j)=norm(xy-truth); results.rotationXY(m,j,:)=xy;
        results.rotationCenterError(m,j)=centerError(xy,size(T),truth,size(B));
        T=imresize(B,results.scalePercent(j)/100,'bicubic');
        R=SpectralCorr(A,T,methods{m},cache); xy=locate(R,size(T));
        results.scaleError(m,j)=norm(xy-truth); results.scaleXY(m,j,:)=xy;
        results.scaleCenterError(m,j)=centerError(xy,size(T),truth,size(B));
        fprintf('  %2d/21: noise %.0f%%, angle %.0f, scale %.0f%%\n',j,results.noisePercent(j),results.angleDegrees(j),results.scalePercent(j));
    end
    clear cache R;
    save(fullfile(out,'results.mat'),'results');
end
results.noiseMedian=median(results.noiseError,3);
results.noiseSuccessRate=mean(results.noiseError<=results.threshold,3);
critical=zeros(5,3);
for m=1:5
    critical(m,:)=[firstFail(results.noiseMedian(m,:),results.noisePercent,20), ...
        firstFail(results.rotationError(m,:),results.angleDegrees,20), ...
        firstFail(results.scaleError(m,:),results.scalePercent,20)];
end
results.summary=table(methods',results.baselineXY(:,1),results.baselineXY(:,2), ...
    results.baselineError',results.seconds',critical(:,1),critical(:,2),critical(:,3), ...
    'VariableNames',{'Method','X','Y','ErrorPixels','Seconds','NoiseCriticalPercent','RotationCriticalDegrees','ScaleCriticalPercent'});
disp(results.summary);
fprintf('Critical = first sampled error >20 px; noise uses median of 3 trials; NaN = no failure within tested range.\n');
fprintf('Rotation/scale primary errors follow PDF top-left convention. Center-adjusted errors are also saved in MAT data.\n');
save(fullfile(out,'results.mat'),'results');
fprintf('COMPLETE: all numerical checks and full-resolution experiments finished.\n');
end

function [xy,pk]=locate(R,sz)
V=R(1:size(R,1)-sz(1)+1,1:size(R,2)-sz(2)+1);
[pk,i]=max(V(:)); [y,x]=ind2sub(size(V),i); xy=[x y];
end
function e=centerError(xy,sz,truth,original)
e=norm(xy+([sz(2) sz(1)]-1)/2-truth-([original(2) original(1)]-1)/2);
end
function c=firstFail(e,values,threshold)
i=find(e>threshold,1); if isempty(i),c=NaN;else,c=values(i);end
end

