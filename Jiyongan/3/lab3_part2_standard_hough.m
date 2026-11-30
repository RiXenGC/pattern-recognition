% Lab 3 / Part 2 -- Hough transform, y = k*x + b (PDF Appendix 2).
% Run directly. Appendix variable names and accumulator dimensions retained.
clear; close all; clc;

if exist('pentagon.bmp','file') == 2
    A = imread('pentagon.bmp');
elseif exist('pentagon.png','file') == 2
    A = imread('pentagon.png');
elseif exist(fullfile('upload','pentagon.bmp'),'file') == 2
    A = imread(fullfile('upload','pentagon.bmp'));
else
    [X,Y] = meshgrid(1:400,1:400);
    A = uint8(255 * ~inpolygon(X,Y, ...
            [95 285 350 285 95],[75 75 200 325 325]));
    disp('No pentagon.bmp found; a test pentagon was generated.');
end
[h,w,p] = size(A);
if p == 3, A = rgb2gray(A); end
E = edge(A,'Canny');

% Search space exactly as in the Appendix.
KMAX = 1000;
BMAX = 1000;
kmax = 5;
bmax = 1000;
H = zeros(KMAX,BMAX);

% Self-study: hoist unchanged scale factors and slopes out of inner loops.
kTable = (0:KMAX-1)*(2*kmax)/(KMAX-1)-kmax;
bScale = (BMAX-1)/(2*bmax);
[yy,xx] = find(E);          % E(y,x), not E(x,y)
nTest = min(200,numel(xx));

% Benchmark: original formula inside the loop, same first nTest edge pixels.
Hslow = zeros(KMAX,BMAX);
tic;
for point = 1:nTest
    x = xx(point); y = yy(point);
    for KI = 1:KMAX
        k = (KI-1)*(2*kmax)/(KMAX-1)-kmax;
        b = -x*k+y;
        BI = round((b+bmax)*(BMAX-1)/(2*bmax)+1);
        if BI >= 1 && BI <= BMAX
            Hslow(KI,BI) = Hslow(KI,BI)+1;
        end
    end
end
slowTime = toc;

% Optimized calculation on the very same nTest edge pixels.
Hfast = zeros(KMAX,BMAX);
tic;
for point = 1:nTest
    x = xx(point); y = yy(point);
    for KI = 1:KMAX
        b = -x*kTable(KI)+y;
        BI = round((b+bmax)*bScale+1);
        if BI >= 1 && BI <= BMAX
            Hfast(KI,BI) = Hfast(KI,BI)+1;
        end
    end
end
fastTime = toc;
fprintf('Baseline: %.4f s; optimized: %.4f s (same %d pixels).\n', ...
        slowTime,fastTime,nTest);
if fastTime>0, fprintf('Speedup = %.2fx\n',slowTime/fastTime); end

% Main Hough voting -- the original algorithm with cached constants.
for point = 1:numel(xx)
    x = xx(point); y = yy(point);
    for KI = 1:KMAX
        k = kTable(KI);
        b = -x*k+y;
        BI = round((b+bmax)*bScale+1);
        if BI >= 1 && BI <= BMAX
            H(KI,BI) = H(KI,BI)+1;
        end
    end
end

figure; imshow(-H,[]); title('Standard Hough accumulator H(k,b)');

% Appendix: take four best peaks, suppress a neighborhood after each peak.
figure; imshow(A); hold on;
for Pass = 1:4
    Hbest = max(H(:));
    if Hbest<=0, break; end
    [KIbest,BIbest] = find(H==Hbest,1);
    kbest = (KIbest-1)*(2*kmax)/(KMAX-1)-kmax;
    bbest = (BIbest-1)*(2*bmax)/(BMAX-1)-bmax;
    fprintf('Line %d: k=%.4f, b=%.4f, votes=%d\n', ...
            Pass,kbest,bbest,Hbest);

    x = 1:w;
    y = kbest*x+bbest;
    ok = y>=1 & y<=h;
    plot(x(ok),y(ok),'r-','LineWidth',1.6);

    % Unlike the reference code, clamp indices to avoid boundary errors.
    dK = 10; dB = 8;
    kr = max(1,KIbest-dK):min(KMAX,KIbest+dK);
    br = max(1,BIbest-dB):min(BMAX,BIbest+dB);
    H(kr,br) = 0;
end
title('Four lines found in standard form'); hold off;

% Explanation for the written question:
disp(['For a vertical edge, k approaches infinity, so y=k*x+b cannot ', ...
      'represent it within a finite k range. The uploaded pentagon ', ...
      'has slanted sides, so its geometry can differ from the example.']);
