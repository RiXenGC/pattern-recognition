function lab5
cd(fileparts(mfilename('fullpath')));
out='lab5_results';
if ~isfolder(out), mkdir(out); end
A=im2double(im2gray(imread('concordorthophoto.png')));
B=im2double(im2gray(imread('westconcordorthophoto.png')));
[h,w]=size(A); [bh,bw]=size(B);
% Independent reference: peak of zero-mean normalized intensity correlation.
C=normxcorr2(B,A);
truth=peak(C(bh:h,bw:w));
% Positive translations of zero-padded FFT edge correlation equal raw votes.
tic; [H1,n1]=FindGHT(A,B); t1=toc;
tic; [H2,n2]=FindGHT2(A,B); t2=toc;
tic;
sz=size(A)+size(B)-1;
F=real(ifft2(fft2(edge(A,'Sobel'),sz(1),sz(2)).* ...
    conj(fft2(edge(B,'Sobel'),sz(1),sz(2)))));
F=round(F(1:h,1:w)); tF=toc;
assert(isequal(H1,F),'FFT and pair votes differ');
[p1,m1]=peak(H1); [p2,m2]=peak(H2);
assert(all(p1==truth) && all(p2==truth),'Baseline location mismatch');
patch=A(truth(2)+(1:bh),truth(1)+(1:bw));
s=struct('map',[w,h],'frame',[bw,bh],'truth',truth,'p1',p1,'p2',p2, ...
    'm1',m1,'m2',m2,'t1',t1,'t2',t2,'tF',tF,'n1',n1,'n2',n2, ...
    'corr',C(truth(2)+bh,truth(1)+bw),'patchRMSE',sqrt(mean((patch-B).^2,'all')));
save(fullfile(out,'baseline.mat'),'A','B','H1','H2','truth','-v7');
fid=fopen(fullfile(out,'baseline.json'),'w'); fprintf(fid,'%s',jsonencode(s)); fclose(fid);
disp(s);
% Distort about the frame center, keeping its canvas and true shift fixed.
[X,Y]=meshgrid(1:bw,1:bh);
cx=(bw+1)/2; cy=(bh+1)/2; X=X-cx; Y=Y-cy;
angles=[0 1 2 3 4 5 6 8 10 12 15 20 25 30];
scales=[1 .995 .99 .98 .97 .96 .95 .93 .90 .85 .80 1.005 1.01 1.02 1.03 1.04 1.05 1.07 1.10 1.15 1.20];
noise=[0 .01 .02 .03 .05 .07 .10 .15 .20 .30 .40 .50];
rows=[]; rng(5,'twister');
for kind=1:3
    settings={angles,scales,noise};
    for value=settings{kind}
        if kind==1
            c=cosd(value); d=sind(value);
            D=interp2(B,c*X-d*Y+cx,d*X+c*Y+cy,'linear',median(B(:)));
        elseif kind==2
            D=interp2(B,X/value+cx,Y/value+cy,'linear',median(B(:)));
        end
        for rep=1:(1+4*(kind==3 && value>0))
            if kind==3, D=min(1,max(0,B+value*randn(size(B)))); end
            if isequal(B,D), R=H2; else, R=FindGHT2(A,D); end
            [p,a]=peak(R);
            [q,b]=peak(imfilter(R,ones(7)));
            K=normxcorr2(D,A);
            f=peak(K(bh:h,bw:w));
            rows(end+1,:)=[kind,value,rep,p,q,f,norm(p-truth),norm(q-truth),norm(f-truth),a,b]; %#ok<AGROW>
        end
        fprintf('Factor %d: %g complete\n',kind,value);
    end
end
T=array2table(rows,'VariableNames',{'factor','value','trial','x','y','x7','y7','xncc','yncc','error','error7','errorNCC','peak','peak7'});
writetable(T,fullfile(out,'sweep.csv'));
end

function [p,m]=peak(R)
[m,i]=max(R(:)); [y,x]=ind2sub(size(R),i); p=[x-1,y-1];
end
