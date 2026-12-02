function render_lr4
% Generates only the requested figures for Parts 1-6; no written report.
% Interference panels: local correlation maximum + overlaid localization.
root=fileparts(mfilename('fullpath'));out=fullfile(root,'results','figures');
if ~exist(out,'dir'),mkdir(out);end
s=load(fullfile(root,'results','results.mat'));r=s.results;
A=double(imread(fullfile(root,'data','concordorthophoto.png')));
B=double(imread(fullfile(root,'data','westconcordorthophoto.png')));
truth=r.truth;manifest=struct('file',{},'method',{},'values',{},'xy',{});

f=newfig(1200,420);tl=makeLayout(f,1,2);
panel(tl);imagesc(A,[0 255]);axis image off;colormap(gca,gray);title(sprintf('Map: %d x %d',size(A,2),size(A,1)));
panel(tl);imagesc(B,[0 255]);axis image off;colormap(gca,gray);title(sprintf('Frame: %d x %d',size(B,2),size(B,1)));
sgtitle(tl,'Part 1 - Input images');writefig(f,'part1_inputs.png');

% Part 2 is one spectral method, with before/after brightness correction.
R=FindCorr(A,B);xy=locate(R,size(B));
Rc=FindCorr(A,B-20);xyc=locate(Rc,size(B));
assert(isequal(xy,r.baselineXY(1,:))&&isequal(xyc,r.correctedRawXY));
f=newfig(1650,450);tl=makeLayout(f,1,3);
panel(tl);surface(R,xy,false);title('Original spectral correlation');
panel(tl);overlay(A,B,xy,truth);title(sprintf('Original frame: error %.2f px',norm(xy-truth)));
panel(tl);overlay(A,B-20,xyc,truth);title(sprintf('Brightness -20: error %.2f px',norm(xyc-truth)));
sgtitle(tl,'Part 2 - Spectral correlation and brightness correction');
writefig(f,'part2_spectral.png');clear R Rc;

% Reproduce exactly the first noise realization from the saved sweeps.
rng(r.seed,'twister');noiseValues=[0 25 50 75];noiseFrames=cell(1,4);
for j=1:numel(r.noisePercent)
    for rep=1:r.noiseRepeats
        T=255*imnoise(B/255,'salt & pepper',r.noisePercent(j)/100);
        k=find(noiseValues==r.noisePercent(j),1);
        if rep==1&&~isempty(k),noiseFrames{k}=T;end
    end
end
brightness=[-100 -50 -20 20 50 100];angles=1:5;scales=95:-1:90;
brightFrames=arrayfun(@(v)B+v,brightness,'UniformOutput',false);
rotationFrames=arrayfun(@(v)imrotate(B,v,'nearest','loose'),angles,'UniformOutput',false);
scaleFrames=arrayfun(@(v)imresize(B,v/100,'bicubic'),scales,'UniformOutput',false);

baseline({'phase'},'Part 3 - Phase correlation','part3_baseline.png');
baseline({'phase','gradient','gradient_xy'}, ...
    'Part 4 - Phase / gradient magnitude / gradient components','part4_baseline_comparison.png');
baseline({'contour'},'Part 5 - Contour correlation','part5_baseline.png');
methods={'phase','gradient','gradient_xy','contour'};parts=[3 4 4 5];
for m=1:4
    method=methods{m};[~,cache]=SpectralCorr(A,B,method);
    prefix=sprintf('part%d_%s',parts(m),method);
    experiment(brightFrames,brightness,'brightness offset',method,cache,[prefix '_brightness.png']);
    experiment(noiseFrames,noiseValues,'noise (%)',method,cache,[prefix '_noise.png']);
    experiment(rotationFrames,angles,'rotation (deg)',method,cache,[prefix '_rotation.png']);
    experiment(scaleFrames,scales,'scale (%)',method,cache,[prefix '_scale.png']);
    clear cache;
end

% Exactly three comparison curves: no optional edge maps or timing charts.
comparison(r.noisePercent,r.noiseMedian,'Salt & pepper noise (%)', ...
    'Part 6 - Noise: median error over 3 trials','part6_noise.png');
comparison(r.angleDegrees,r.rotationError,'Rotation (degrees)', ...
    'Part 6 - Rotation: top-left coordinate error','part6_rotation.png');
comparison(r.scalePercent,r.scaleError,'Scale (%)', ...
    'Part 6 - Scale: top-left coordinate error','part6_scale.png');
assert(numel(manifest)==24,'Unexpected number of figures');
save(fullfile(root,'results','figure_manifest.mat'),'manifest');
fprintf('PASS: 24 figures generated; illustrated coordinates agree with saved experiments.\n');

    function writefig(fig,name,method,values,xy)
        if nargin<3,method='';values=[];xy=[];end
        drawnow;
        exportgraphics(fig,fullfile(out,name),'Resolution',140);close(fig);
        manifest(end+1)=struct('file',name,'method',method,'values',values,'xy',xy);
        fprintf('Figure: %s\n',name);
    end
    function baseline(names,heading,filename)
        f=newfig(1250,420*numel(names));tl=makeLayout(f,numel(names),2);
        for a=1:numel(names)
            R=SpectralCorr(A,B,names{a});xy=locate(R,size(B));
            assert(isequal(xy,truth));
            panel(tl);surface(R,xy,false);title([names{a} ': correlation'],'Interpreter','none');
            panel(tl);overlay(A,B,xy,truth);title([names{a} ': position'],'Interpreter','none');
        end
        sgtitle(tl,heading);writefig(f,filename);
    end
    function experiment(frames,values,kind,method,cache,filename)
        n=numel(values);f=newfig(380*n,480);tl=makeLayout(f,2,n);
        found=zeros(n,2);mi=find(strcmp(r.methods,method));
        for a=1:n
            T=frames{a};R=SpectralCorr(A,T,method,cache);xy=locate(R,size(T));found(a,:)=xy;
            switch kind
                case 'brightness offset'
                    j=find(r.brightness==values(a));expectedError=r.brightnessError(mi,j);
                case 'noise (%)'
                    j=find(r.noisePercent==values(a));expectedError=r.noiseError(mi,j,1);
                    assert(isequal(xy,reshape(r.noiseXY(mi,j,1,:),1,2)));
                case 'rotation (deg)'
                    j=find(r.angleDegrees==values(a));expectedError=r.rotationError(mi,j);
                    assert(isequal(xy,reshape(r.rotationXY(mi,j,:),1,2)));
                case 'scale (%)'
                    j=find(r.scalePercent==values(a));expectedError=r.scaleError(mi,j);
                    assert(isequal(xy,reshape(r.scaleXY(mi,j,:),1,2)));
            end
            assert(abs(norm(xy-truth)-expectedError)<1e-8);
            panel(tl,a);surface(R,xy,true);
            title(sprintf('%g | peak (%d,%d)',values(a),xy),'FontSize',11);
            panel(tl,n+a);overlay(A,T,xy,truth);
            title(sprintf('Error %.2f px',norm(xy-truth)),'FontSize',11);
        end
        sgtitle(tl,sprintf('%s - %s | top: correlation peak detail; bottom: localization',method,kind),'Interpreter','none');
        writefig(f,filename,method,values,found);
    end
    function comparison(x,Y,xtext,heading,filename)
        f=newfig(1200,700);ax=axes(f);
        % Log1p spacing preserves zero and exposes both small/large errors.
        plot(ax,x,log10(1+Y'),'LineWidth',1.5);hold(ax,'on');
        yline(ax,log10(21),'k--','20 px','HandleVisibility','off');
        ticks=[0 1 5 10 20 50 100 200 500 1000 3000];
        yticks(ax,log10(1+ticks));yticklabels(ax,string(ticks));
        ylim(ax,[0 log10(1+max(50,1.1*max(Y(:))))]);
        xlabel(ax,xtext);ylabel(ax,'Position error (px; log(1 + error) spacing)');
        title(ax,heading);grid(ax,'on');legend(ax,r.methods,'Interpreter','none','Location','best');
        if strcmp(filename,'part6_scale.png'),set(ax,'XDir','reverse');end
        writefig(f,filename);
    end
end

function f=newfig(w,h)
f=figure('Visible','off','Color','w','Renderer','painters','Position',[20 20 w h]);
end
function xy=locate(R,sz)
V=R(1:size(R,1)-sz(1)+1,1:size(R,2)-sz(2)+1);
[~,i]=max(V(:));[y,x]=ind2sub(size(V),i);xy=[x y];
end
function surface(R,xy,detail)
if detail
    xx=max(1,xy(1)-30):min(size(R,2),xy(1)+30);
    yy=max(1,xy(2)-30):min(size(R,1),xy(2)+30);
    imagesc(xx-xy(1),yy-xy(2),R(yy,xx));xlabel('dx (px)');ylabel('dy (px)');
else
    imagesc(R);hold on;plot(xy(1),xy(2),'r+','MarkerSize',12,'LineWidth',1.5);
    xlabel('x');ylabel('y');
end
axis image;colormap(gca,parula);colorbar;
end
function overlay(A,T,xy,truth)
% Clipping only affects visualization; computation remains floating point.
V=A;y=xy(2);x=xy(1);h=size(T,1);w=size(T,2);
V(y:y+h-1,x:x+w-1)=min(255,max(0,T+50));
stride=max(1,ceil(max(size(V))/1000)); imagesc(1:stride:size(V,2),1:stride:size(V,1),V(1:stride:end,1:stride:end),[0 255]);axis image;set(gca,'XTick',[],'YTick',[]);colormap(gca,gray);hold on;
rectangle('Position',[x y w h],'EdgeColor','r','LineWidth',1.8);
plot(truth(1),truth(2),'g+','MarkerSize',10,'LineWidth',1.5);
xlabel({sprintf('Detected: (%d,%d)',xy),'red: found | green +: reference'},'FontSize',9);
end


function fig=makeLayout(fig,nrow,ncol)
setappdata(fig,'grid',[nrow ncol]);setappdata(fig,'nextPanel',1);
end
function ax=panel(fig,index)
gridSize=getappdata(fig,'grid');
if nargin<2,index=getappdata(fig,'nextPanel');end
setappdata(fig,'nextPanel',index+1);
ax=subplot(gridSize(1),gridSize(2),index,'Parent',fig);
end


