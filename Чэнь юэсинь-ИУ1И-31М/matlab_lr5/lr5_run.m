function results=lr5_run(doExperiments)
%LR5_RUN 默认执行全部实验；lr5_run(false)只运行两个基本GHT算法。
if nargin<1, doExperiments=true; end
root=fileparts(mfilename('fullpath')); out=fullfile(root,'results');
if ~exist(out,'dir'), mkdir(out); end
results.checks=verify_lr5();
A=imread(fullfile(root,'data','concordorthophoto.png'));
B=imread(fullfile(root,'data','westconcordorthophoto.png'));
tic; P=ght_features(A); Q=ght_features(B); prep=toc;
fprintf('Original resolution: %dx%d; map edges %d, template edges %d.\n', ...
    size(A,2),size(A,1),numel(P.x),numel(Q.x));
% 真实完整点对遍历，不用抽样耗时替代完整运行。
fprintf('Part 1: voting over %.0f pairs...\n',double(numel(P.x))*numel(Q.x));
tic; [H,info]=FindGHT(P,Q); t1=toc;
fprintf('Part 1 completed in %.3f s.\n',t1);
tic; [G,info2]=FindGHT2(P,Q); t2=toc;
fprintf('Part 2 completed in %.3f s.\n',t2);
tic; F=spectral_corr(A,B,'contour'); tf=toc;
results.fftEquivalenceError=max(abs(H(:)-F(:)));
assert(results.fftEquivalenceError<1e-7,'完整GHT与轮廓相关不一致。');
ref=peak(spectral_corr(A,B,'phase'),size(B));
% 独立利用原始像素检查参考位置，排除只因算法彼此同意而误判。
patch=double(A(ref.y:ref.y+size(B,1)-1,ref.x:ref.x+size(B,2)-1));
ref.pixelCorrelation=corr2(patch,double(B));
assert(ref.pixelCorrelation>0.99,'参考位置需人工复核。');
results.reference=ref;
hits={peak(H,size(B)),peak(G,size(B)),peak(imfilter(G,ones(7)),size(B))};
names={'GHT_all_pairs','GHT_direction_5deg','GHT_direction_window7'};
baseline=cell(3,6);
for k=1:3
    z=hits{k}; baseline(k,:)={names{k},z.x,z.y,z.value, ...
        hypot(z.x-ref.x,z.y-ref.y),hypot(z.cx-ref.cx,z.cy-ref.cy)};
end
results.baseline=cell2table(baseline,'VariableNames',{'Method','X','Y','Peak','TopLeftError','CenterError'});
results.timings=table(t1,t2,prep,t1+prep,t2+prep,tf,t1/t2, ...
    info.allPairs,info2.candidatePairs,info2.angleMatchedPairs,'VariableNames', ...
    {'AllPairsVoteSeconds','GroupedVoteSeconds','FeatureSeconds','AllPairsTotalSeconds', ...
    'GroupedTotalSeconds','ContourFFTTotalSeconds','VotingSpeedup','AllPairs','CandidatePairs','AngleMatchedPairs'});
results.grouping=info2;
writetable(results.baseline,fullfile(out,'baseline.csv'));
writetable(results.timings,fullfile(out,'timings.csv'));
writetable(table((1:361)',info2.bookmarks,'VariableNames',{'BookmarkIndex','StartIndex'}),fullfile(out,'bookmarks.csv'));
save(fullfile(out,'accumulators.mat'),'H','G','-v7.3');
f=figure('Name','Parts 1-2: GHT','Position',[40 40 1250 780]);
spaces={H,G,imfilter(G,ones(7))};
for k=1:3
    subplot(2,3,k); show_space(spaces{k},hits{k}); title(names{k},'Interpreter','none');
    subplot(2,3,k+3); imshow(A); hold on;
    rectangle('Position',[ref.x ref.y size(B,2)-1 size(B,1)-1],'EdgeColor','g','LineWidth',2);
    z=hits{k}; rectangle('Position',[z.x z.y size(B,2)-1 size(B,1)-1],'EdgeColor','r','LineStyle','--');
    title(sprintf('Found (%d,%d), error %.2f px',z.x,z.y,hypot(z.x-ref.x,z.y-ref.y)));
end
exportgraphics(f,fullfile(out,'parts1_2_ght.png'),'Resolution',150);
clear H G F spaces;
save(fullfile(out,'results.mat'),'results'); disp(results.baseline); disp(results.timings);
if doExperiments
    results=lr5_experiments(results,A,B,P,out);
    save(fullfile(out,'results.mat'),'results'); lr5_plot_results();
end
fprintf('Completed. Results: %s\n',out);
end

function results=lr5_experiments(results,A,B,P,out)
% 噪声0:10:100%，每级3次；旋转0:20度；尺度100:-1:80%。
% 统一随机图供所有方法使用；不缩减地图或模板分辨率。
rng(2026,'twister'); cases=struct('factor',{},'value',{},'repeat',{},'image',{});
for d=0:10:100
    for r=1:3
        C=double(B); if d>0, C=255*imnoise(C/255,'salt & pepper',d/100); end
        cases(end+1)=struct('factor','noise','value',d,'repeat',r,'image',C); %#ok<AGROW>
    end
end
for d=0:20
    cases(end+1)=struct('factor','rotation','value',d,'repeat',1,'image',imrotate(double(B),d)); %#ok<AGROW>
end
for d=100:-1:80
    cases(end+1)=struct('factor','scale','value',d,'repeat',1,'image',imresize(double(B),d/100)); %#ok<AGROW>
end
rows=cell(0,11); ref=results.reference;
% 方向GHT真正逐点投票；窗口结果由同一累计器计算，避免重复投票。
for k=1:numel(cases)
    c=cases(k); tic; G=FindGHT2(P,c.image); dt=toc;
    z=peak(G,size(c.image)); rows(end+1,:)=record('GHT_direction',c,z,ref,dt); %#ok<AGROW>
    tic; S=imfilter(G,ones(7)); extra=toc;
    z=peak(S,size(c.image)); rows(end+1,:)=record('GHT_direction_window7',c,z,ref,dt+extra); %#ok<AGROW>
    if any(k==[34 37 60])
        f=figure('Name','Effect of 7x7 window','Position',[50 50 1000 450]);
        subplot(1,2,1); show_space(G,peak(G,size(c.image))); title(sprintf('%s=%g: original',c.factor,c.value));
        subplot(1,2,2); show_space(S,z); title('7x7 sum (not divided by 49)');
        exportgraphics(f,fullfile(out,sprintf('window_%s_%g.png',c.factor,c.value)),'Resolution',150);
    end
    if mod(k,5)==0, fprintf('GHT experiments: %d/%d\n',k,numel(cases)); end
end
T=cell2table(rows,'VariableNames',columns()); writetable(T,fullfile(out,'experiments_ght.csv'));
clear G S;
methods={'spectral','phase','gradient','gradientxy','contour'};
for m=1:numel(methods)
    method=methods{m}; cache=spectral_corr(A,method); rows=cell(0,11);
    for k=1:numel(cases)
        c=cases(k); tic; R=spectral_corr(cache,c.image,method); dt=toc;
        z=peak(R,size(c.image)); rows(end+1,:)=record(method,c,z,ref,dt); %#ok<AGROW>
        if strcmp(method,'contour')
            % 第一部分已在原始全图验证逐点GHT==轮廓相关。
            % 扫描中用等价FFT评价未分组GHT的精度，但不冒充其运行时间。
            tic; S=imfilter(R,ones(7)); extra=toc;
            z=peak(S,size(c.image)); rows(end+1,:)=record('contour_window7',c,z,ref,dt+extra); %#ok<AGROW>
        end
    end
    U=cell2table(rows,'VariableNames',columns());
    writetable(U,fullfile(out,['experiments_' method '.csv'])); T=[T;U]; %#ok<AGROW>
    clear cache; fprintf('Spectral comparison finished: %s\n',method);
end
results.experiments=T; results.errorThreshold=20; results.seed=2026;
[results.summary,results.critical]=summarize(T,20);
writetable(T,fullfile(out,'experiments_all.csv'));
writetable(results.summary,fullfile(out,'experiment_summary.csv'));
writetable(results.critical,fullfile(out,'critical_values.csv'));
end
function names=columns()
names={'Method','Factor','Value','Repeat','X','Y','TopLeftError','CenterError','Peak','Seconds','Success'};
end
function row=record(method,c,z,ref,dt)
e=hypot(z.x-ref.x,z.y-ref.y); ec=hypot(z.cx-ref.cx,z.cy-ref.cy);
row={method,c.factor,c.value,c.repeat,z.x,z.y,e,ec,z.value,dt,e<=20};
end
function z=peak(H,sz)
[v,i]=max(H(:)); [y,x]=ind2sub(size(H),i);
z=struct('x',x,'y',y,'value',v,'cx',x+(sz(2)-1)/2,'cy',y+(sz(1)-1)/2);
end
function show_space(H,z)
% 分块最大值显示，保留单像素尖峰；定位本身使用完整累计器。
step=max(1,ceil(max(size(H))/600)); C=-inf(ceil(size(H)/step),'single');
for dy=1:step
    for dx=1:step
        Q=single(H(dy:step:end,dx:step:end));
        C(1:size(Q,1),1:size(Q,2))=max(C(1:size(Q,1),1:size(Q,2)),Q);
    end
end
imagesc(1:step:size(H,2),1:step:size(H,1),C); axis image; colorbar;
hold on; plot(z.x,z.y,'r+'); xlabel('Top-left x'); ylabel('Top-left y');
end
function [S,K]=summarize(T,threshold)
methods=unique(T.Method,'stable'); factors={'noise','rotation','scale'};
rows=cell(0,8); critical=cell(0,7);
for m=1:numel(methods)
    for j=1:3
        Q=T(strcmp(T.Method,methods{m}) & strcmp(T.Factor,factors{j}),:);
        values=unique(Q.Value,'stable'); err=zeros(size(values)); ec=err;
        for k=1:numel(values)
            U=Q(Q.Value==values(k),:); err(k)=median(U.TopLeftError); ec(k)=median(U.CenterError);
            rows(end+1,:)={methods{m},factors{j},values(k),err(k),ec(k),mean(U.Success),median(U.Peak),median(U.Seconds)}; %#ok<AGROW>
        end
        a=find(err>threshold,1); b=find(ec>threshold,1); av=NaN; bv=NaN; state='not_reached';
        if ~isempty(a), av=values(a); state='first_exceedance'; if a==1, state='baseline_failed'; end; end
        if ~isempty(b), bv=values(b); end
        critical(end+1,:)={methods{m},factors{j},av,bv,threshold,state,numel(values)}; %#ok<AGROW>
    end
end
S=cell2table(rows,'VariableNames',{'Method','Factor','Value','MedianTopLeftError','MedianCenterError','SuccessRate','MedianPeak','MedianSeconds'});
% 临界值是扫描中首次超过20像素的采样值，非连续或普遍保证。
% NaN=扫描内未达到；100%纯噪声偶然落入容差不等于可靠识别。
K=cell2table(critical,'VariableNames',{'Method','Factor','CriticalValue','CenterCriticalValue','ThresholdPixels','Status','Levels'});
end
