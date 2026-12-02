function Lab_4
% Reproduction of Ahmad Yara, RiXenGC/pattern-recognition, Ahmad/Lab4.
root=fileparts(mfilename('fullpath'));
out=fullfile(root,'figures');
if ~isfolder(out), mkdir(out); end
oldVisibility=get(groot,'DefaultFigureVisible');
set(groot,'DefaultFigureVisible','off');
visibility=onCleanup(@() set(groot,'DefaultFigureVisible',oldVisibility));
existing=findall(groot,'Type','figure');
before=[];
if ~isempty(existing), before=[existing.Number]; end
A=imread(fullfile(root,'concordorthophoto.png'));
B=imread(fullfile(root,'westconcordorthophoto.png'));
figure; imshow(A); title('Карта');
figure; imshow(B); title('Кадр');
map=A; frame=B;
A=double(A);
B=double(B);
[h,w]=size(A);
[h1,w1]=size(B);
R=zeros(h,w);
% Set lastX=w-w1+1 to run the full reference loop.
lastX=1;
tic;
for x=1:lastX
    fprintf('%d\n',x);
    for y=1:h-h1+1
        s=0;
        for dx=1:w1
            for dy=1:h1
                s=s+A(y+dy-1,x+dx-1)*B(dy,dx);
            end
        end
        R(y,x)=s;
    end
end
directTime=toc;

A=map;
B=frame;
inputs={B,B-20,B,B,B};
methods={@FindCorr,@FindCorr,@PhaseCorr,@GradCorr,@GradCorrXY};
labels={'Спектральная корреляция','Яркость −20','Фазовая корреляция', ...
    'Модуль градиента','Компоненты градиента'};
for j=1:5
    T=inputs{j};
    fun=methods{j};
    tic;
    R=fun(double(A),double(T));
    seconds(j)=toc;
    positions(j,:)=showMatch(A,T,R,labels{j},j==1);
end

rng(31,'twister');
tests={B-20,B-50,B-100,B+20,B+50,imnoise(B,'salt & pepper',0.25), ...
    imrotate(B,5),imresize(B,0.95),imresize(B,0.90)};
names={'Яркость −20','Яркость −50','Яркость −100','Яркость +20','Яркость +50', ...
    'Импульсный шум 25 %','Поворот 5°','Масштаб 0,95','Масштаб 0,90'};
illustrate=[1 6 7 8];
errs=zeros(numel(tests),3);
for n=1:numel(tests)
    T=tests{n};
    for k=1:3
        fun=methods{k+2};
        R=fun(double(A),double(T));
        if k==1 && ismember(n,illustrate)
            xy=showMatch(A,T,R,names{n},false);
        else
            [~,index]=max(R(:));
            [y,x]=ind2sub(size(R),index);
            xy=[x,y];
        end
        errs(n,k)=norm(xy-positions(k+2,:));
    end
end
info=struct('directTime',directTime,'estimatedTime',directTime*(w-w1+1), ...
    'positions',positions,'seconds',seconds,'errors',errs);
saveResults(info,before,root,out);
end

function xy=showMatch(A,B,R,label,overlay)
[~,index]=max(R(:));
[y,x]=ind2sub(size(R),index);
xy=[x,y];
[h1,w1]=size(B);
f=figure('Position',[100 100 1000 460]);
t=tiledlayout(f,1,2,'TileSpacing','compact');
ax=nexttile(t);
imshow(R,[],'Parent',ax); title(ax,label);
ax=nexttile(t);
if overlay && y+h1-1<=size(A,1) && x+w1-1<=size(A,2)
    A(y:y+h1-1,x:x+w1-1)=B*1.2+50;
end
imshow(A,'Parent',ax); hold(ax,'on');
rectangle(ax,'Position',[x y w1 h1],'EdgeColor','r','LineWidth',2);
title(ax,sprintf('x = %d, y = %d',x,y));
end

function R = GradCorr(A,B)

    [h,w] = size(A);
    Ga = imgradient(A,'Sobel');
    Gb = imgradient(B,'Sobel');

    Sa = fft2(Ga);
    Sb = fft2(Gb,h,w);

    Sr = Sa .* conj(Sb);

    R = ifft2(Sr,'symmetric');

end


%% Functions

function [ R ] = FindCorr( A,B )

[h,w]=size(A);
Sa=fft2(A);
Sb=fft2(B,h,w);
Sr=Sa.*conj(Sb);
R=ifft2(Sr,'symmetric');

end

% PHASE CORRELATION FUNCTION
function R = PhaseCorr(A,B)
    [h,w] = size(A);

    Sa = fft2(A);
    Sb = fft2(B,h,w);

    Sr = Sa .* conj(Sb);
    % Skip zero-magnitude bins.
    nz=abs(Sr)>0;
    Sr(nz)=Sr(nz)./abs(Sr(nz));
    R = ifft2(Sr,'symmetric');

end

% GRADIENT COMPONENT CORRELATION
function R = GradCorrXY(A,B)

    [h,w] = size(A);

    [Gya,Gxa] = imgradientxy(A,'Sobel');
    [Gyb,Gxb] = imgradientxy(B,'Sobel');

    % X component
    Sa = fft2(Gxa);
    Sb = fft2(Gxb,h,w);
    Sr = Sa .* conj(Sb);

    % Y component
    Sa = fft2(Gya);
    Sb = fft2(Gyb,h,w);
    Sr = Sr + Sa .* conj(Sb);

    R = ifft2(Sr,'symmetric');

end

function saveResults(info,before,root,out)
figures=findall(groot,'Type','figure');
figures=figures(~ismember([figures.Number],before));
[~,order]=sort([figures.Number]);
for j=1:numel(order)
    f=figures(order(j));
    exportgraphics(f,fullfile(out,sprintf('%02d.png',j)),'Resolution',130);
    close(f);
end
fid=fopen(fullfile(root,'measurements.json'),'w');
fprintf(fid,'%s\n',jsonencode(info)); fclose(fid);
end
