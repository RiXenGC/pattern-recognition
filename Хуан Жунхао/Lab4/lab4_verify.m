function lab4_verify()
% Дополнительная проверка положения и формы корреляционных пиков.
root=fileparts(mfilename('fullpath'));
out=fullfile(root,'results');
A=im2double(imread(fullfile(root,'concordorthophoto.png')));
B=im2double(imread(fullfile(root,'westconcordorthophoto.png')));
if ndims(A)==3, A=rgb2gray(A); end
if ndims(B)==3, B=rgb2gray(B); end
[H,W]=size(A); [h,w]=size(B);
f=figure('Visible','off','Color','w','Position',[100 100 1200 480]);
subplot(1,2,1); imshow(A,[]); title(sprintf('Map: %d x %d pixels',W,H));
subplot(1,2,2); imshow(B,[]); title(sprintf('Frame: %d x %d pixels',w,h));
exportgraphics(f,fullfile(out,'Inputs.png'),'Resolution',180); close(f);

% Независимое определение положения нормированной корреляцией.
C=normxcorr2(B,A);
Cv=C(h:H,w:W); [peak,idx]=max(Cv(:));
[ny,nx]=ind2sub(size(Cv),idx);
fprintf('Independent NCC: x=%d y=%d coefficient=%.10f\n',nx,ny,peak);
assert(nx==222 && ny==914,'NCC reference differs from phase correlation.');
clear C Cv;

% Сравнение исходного кадра с локальным участком карты.
patch=A(ny:ny+h-1,nx:nx+w-1);
delta=(B-patch)*255;
fprintf('Frame minus map, levels: mean=%.6f min=%.6f max=%.6f\n', ...
    mean(delta(:)),min(delta(:)),max(delta(:)));

% Наглядное наложение, предусмотренное методическими указаниями.
methods={'FindCorr','PhaseCorr','GradCorr','GradCorrXY','ContCorr'};
S=readtable(fullfile(out,'Summary.csv'));
f=figure('Visible','off','Color','w','Position',[100 100 1200 520]);
for j=1:2
    BB=B; if j==2, BB=max(0,B-20/255); end
    R=calc(A,BB,'FindCorr'); [x,y]=peakXY(R,size(BB));
    ov=A; ov(y:y+h-1,x:x+w-1)=min(1,BB+50/255);
    subplot(1,2,j); imshow(ov,[]); hold on;
    rectangle('Position',[x y w h],'EdgeColor','r','LineWidth',1.2);
    title(sprintf('Brightness offset %d: x=%d, y=%d',-20*(j-1),x,y));
end
exportgraphics(f,fullfile(out,'BrightnessOverlay.png'),'Resolution',180); close(f);

% Одинаковые возмущённые кадры для всех методов.
rng(2026,'twister');
frames={B,imnoise(B,'salt & pepper',0.50), ...
    imrotate(B,5,'bilinear','loose'),imresize(B,0.90,'bilinear')};
labels={'Original','Salt and pepper: 50%','Rotation: 5 deg','Scale: 90%'};
reference=[nx+(w-1)/2 ny+(h-1)/2];
f=figure('Visible','off','Color','w','Position',[100 100 1400 440]);
for j=1:4, subplot(1,4,j); imshow(frames{j},[]); title(labels{j}); end
exportgraphics(f,fullfile(out,'DisturbanceExamples.png'),'Resolution',180); close(f);

for m=1:numel(methods)
    f=figure('Visible','off','Color','w','Position',[100 100 1400 650]);
    for j=1:4
        BB=frames{j}; R=calc(A,BB,methods{m}); [x,y]=peakXY(R,size(BB));
        [hh,ww]=size(BB); valid=R(1:H-hh+1,1:W-ww+1);
        e=hypot(x+(ww-1)/2-reference(1),y+(hh-1)/2-reference(2));
        subplot(2,4,j); imagesc(valid); axis image; colorbar;
        title(sprintf('%s; e=%.1f px',labels{j},e),'FontSize',9);
        xlabel('x'); ylabel('y');
        cx=round(reference(1)-(ww-1)/2); cy=round(reference(2)-(hh-1)/2);
        xx=max(1,cx-35):min(size(valid,2),cx+35);
        yy=max(1,cy-35):min(size(valid,1),cy+35);
        subplot(2,4,j+4); surf(xx,yy,valid(yy,xx),'EdgeColor','none');
        view(35,40); xlabel('x'); ylabel('y'); title('Near reference position','FontSize',9);
    end
    sgtitle(methods{m});
    exportgraphics(f,fullfile(out,[methods{m} '_DisturbanceSurfaces.png']),'Resolution',150);
    close(f);
end

% При 100% импульсном шуме кадр не несёт исходных яркостей.
% Проверка пяти реализаций не позволяет принять близкий случайный пик
% за доказательство распознавания полностью разрушенного изображения.
pureErrors=zeros(5,numel(methods));
for k=1:5
    rng(3000+k,'twister'); BB=imnoise(B,'salt & pepper',1);
    for m=1:numel(methods)
        R=calc(A,BB,methods{m}); [px,py]=peakXY(R,size(B));
        pureErrors(k,m)=hypot(px-nx,py-ny);
    end
end
writetable(array2table([(3001:3005)',pureErrors], ...
    'VariableNames',[{'Seed'},methods]),fullfile(out,'PureNoiseSanity.csv'));

% Независимые измерения времени: прогрев и пять полных запусков.
timings=zeros(numel(methods),5);
for m=1:numel(methods)
    calc(A,B,methods{m});
    for k=1:5
        tic; RR=calc(A,B,methods{m}); timings(m,k)=toc;
        [px,py]=peakXY(RR,size(B));
        assert(px==S.X(m) && py==S.Y(m),'Repeat position differs.');
    end
end
Timing=table(methods(:),median(timings,2),min(timings,[],2),max(timings,[],2), ...
    'VariableNames',{'Method','Median_s','Min_s','Max_s'});
writetable(Timing,fullfile(out,'TimingVerified.csv'));
save(fullfile(out,'TimingVerified.mat'),'timings','Timing');
disp(Timing);

fid=fopen(fullfile(out,'IndependentVerification.txt'),'w');
fprintf(fid,'MATLAB: %s\nNCC x=%d y=%d coefficient=%.10f\n',version,nx,ny,peak);
fprintf(fid,'Frame-minus-map brightness levels: mean=%.6f min=%.6f max=%.6f\n', ...
    mean(delta(:)),min(delta(:)),max(delta(:)));
fprintf(fid,'Main summary methods: %d\n',height(S));
fclose(fid);
end

function R=calc(A,B,method)
[H,W]=size(A);
switch method
    case {'FindCorr','PhaseCorr'}
        Q=fft2(A).*conj(fft2(B,H,W));
        if strcmp(method,'PhaseCorr'), Q=Q./max(abs(Q),eps); end
    case 'GradCorr'
        Q=fft2(imgradient(A,'Sobel')).*conj(fft2(imgradient(B,'Sobel'),H,W));
    case 'GradCorrXY'
        [ax,ay]=imgradientxy(A,'Sobel'); [bx,by]=imgradientxy(B,'Sobel');
        Q=fft2(ax).*conj(fft2(bx,H,W))+fft2(ay).*conj(fft2(by,H,W));
    case 'ContCorr'
        Q=fft2(double(edge(A,'Sobel'))).*conj(fft2(double(edge(B,'Sobel')),H,W));
end
R=real(ifft2(Q));
end

function [x,y]=peakXY(R,sz)
V=R(1:size(R,1)-sz(1)+1,1:size(R,2)-sz(2)+1);
[~,i]=max(V(:)); [y,x]=ind2sub(size(V),i);
end
