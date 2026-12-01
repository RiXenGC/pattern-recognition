% Repeated timing of the three self-study optimizations (median of 20 runs).
% Same algorithms as lab3_part2/3/4; only the measurement loop is added.
clear; close all; clc;
A = imread('pentagon.bmp');
[h,w,p] = size(A);
if p == 3, A = rgb2gray(A); end
E = edge(A,'Canny');
[yy,xx] = find(E);

fprintf('edge pixels: %d\n', numel(xx));

% ---------- Part 2: constants hoisted out of the inner loop ----------
KMAX = 1000; BMAX = 1000; kmax = 5; bmax = 1000;
kTable = (0:KMAX-1)*(2*kmax)/(KMAX-1)-kmax;
bScale = (BMAX-1)/(2*bmax);
nTest = min(200,numel(xx));
NR = 20;

H = zeros(KMAX,BMAX);                       % warm-up
for point = 1:nTest
    x = xx(point); y = yy(point);
    for KI = 1:KMAX
        k = (KI-1)*(2*kmax)/(KMAX-1)-kmax;
        b = -x*k+y;
        BI = round((b+bmax)*(BMAX-1)/(2*bmax)+1);
        if BI >= 1 && BI <= BMAX, H(KI,BI) = H(KI,BI)+1; end
    end
end
tSlow = zeros(NR,1);
for r = 1:NR
    H = zeros(KMAX,BMAX); tic;
    for point = 1:nTest
        x = xx(point); y = yy(point);
        for KI = 1:KMAX
            k = (KI-1)*(2*kmax)/(KMAX-1)-kmax;
            b = -x*k+y;
            BI = round((b+bmax)*(BMAX-1)/(2*bmax)+1);
            if BI >= 1 && BI <= BMAX, H(KI,BI) = H(KI,BI)+1; end
        end
    end
    tSlow(r) = toc;
end
tFast = zeros(NR,1);
for r = 1:NR
    H = zeros(KMAX,BMAX); tic;
    for point = 1:nTest
        x = xx(point); y = yy(point);
        for KI = 1:KMAX
            b = -x*kTable(KI)+y;
            BI = round((b+bmax)*bScale+1);
            if BI >= 1 && BI <= BMAX, H(KI,BI) = H(KI,BI)+1; end
        end
    end
    tFast(r) = toc;
end
fprintf('PART2 baseline median %.4f s, hoisted median %.4f s, speedup %.2fx\n', ...
        median(tSlow), median(tFast), median(tSlow)/median(tFast));

% ---------- Part 3: trigonometry in the loop vs sine/cosine table ----------
x0 = (w+1)/2; y0 = (h+1)/2;
RMAX = ceil(sqrt((w-1)^2+(h-1)^2)/2)+2;
FMAX = 360;
Cos = cosd(1:FMAX); Sin = sind(1:FMAX);

H = zeros(RMAX,FMAX);                       % warm-up
for point = 1:nTest
    x = xx(point)-x0; y = yy(point)-y0;
    for f = 1:FMAX
        R = round(x*cosd(f)+y*sind(f))+1;
        if R>=1 && R<=RMAX, H(R,f) = H(R,f)+1; end
    end
end
tTrig = zeros(NR,1);
for r = 1:NR
    H = zeros(RMAX,FMAX); tic;
    for point = 1:nTest
        x = xx(point)-x0; y = yy(point)-y0;
        for f = 1:FMAX
            R = round(x*cosd(f)+y*sind(f))+1;
            if R>=1 && R<=RMAX, H(R,f) = H(R,f)+1; end
        end
    end
    tTrig(r) = toc;
end
tLut = zeros(NR,1);
for r = 1:NR
    H = zeros(RMAX,FMAX); tic;
    for point = 1:nTest
        x = xx(point)-x0; y = yy(point)-y0;
        for f = 1:FMAX
            R = round(x*Cos(f)+y*Sin(f))+1;
            if R>=1 && R<=RMAX, H(R,f) = H(R,f)+1; end
        end
    end
    tLut(r) = toc;
end
fprintf('PART3 trig median %.4f s, LUT median %.4f s, speedup %.2fx\n', ...
        median(tTrig), median(tLut), median(tTrig)/median(tLut));

% ---------- Part 4: all 360 angles vs gradient sector +/-10 deg ----------
Sx = [-1 0 1; -2 0 2; -1 0 1];
S = im2double(A);
Dx = imfilter(S,Sx,'replicate','corr');
Dy = imfilter(S,Sx','replicate','corr');
gamma = atan2d(Dy,Dx);
edgeDir = gamma(sub2ind([h,w],yy,xx));
angleError = 10;

% warm-up
H = zeros(RMAX,FMAX);
for point = 1:numel(xx)
    x = xx(point); y = yy(point);
    for f = 1:FMAX
        R = round((x-x0)*Cos(f)+(y-y0)*Sin(f))+1;
        if R>=1 && R<=RMAX, H(R,f) = H(R,f)+1; end
    end
end
tAll = zeros(NR,1); votesAll = 0;
for r = 1:NR
    H = zeros(RMAX,FMAX); votesAll = 0; tic;
    for point = 1:numel(xx)
        x = xx(point); y = yy(point);
        for f = 1:FMAX
            R = round((x-x0)*Cos(f)+(y-y0)*Sin(f))+1;
            if R>=1 && R<=RMAX, H(R,f) = H(R,f)+1; votesAll = votesAll+1; end
        end
    end
    tAll(r) = toc;
end
tSec = zeros(NR,1); votesSec = 0;
for r = 1:NR
    H = zeros(RMAX,FMAX); votesSec = 0; tic;
    for point = 1:numel(xx)
        x = xx(point); y = yy(point);
        g = round(edgeDir(point));
        fList = unique([mod(g+(-angleError:angleError)-1,FMAX)+1 ...
                        mod(g+180+(-angleError:angleError)-1,FMAX)+1]);
        for f = fList
            R = round((x-x0)*Cos(f)+(y-y0)*Sin(f))+1;
            if R>=1 && R<=RMAX, H(R,f) = H(R,f)+1; votesSec = votesSec+1; end
        end
    end
    tSec(r) = toc;
end
fprintf(['PART4 all angles median %.4f s (%d votes), sector median %.4f s ' ...
         '(%d votes), speedup %.2fx\n'], median(tAll), votesAll, median(tSec), ...
         votesSec, median(tAll)/median(tSec));

% Additional variant: the same +/-10 deg sector, but without the per-point
% unique() call (two fixed offset sweeps instead).
tSec2 = zeros(NR,1); votesSec2 = 0;
for r = 1:NR
    H = zeros(RMAX,FMAX); votesSec2 = 0; tic;
    for point = 1:numel(xx)
        x = xx(point); y = yy(point);
        g = round(edgeDir(point));
        for d = -angleError:angleError
            f = mod(g+d-1,FMAX)+1;
            R = round((x-x0)*Cos(f)+(y-y0)*Sin(f))+1;
            if R>=1 && R<=RMAX, H(R,f) = H(R,f)+1; votesSec2 = votesSec2+1; end
            f = mod(g+180+d-1,FMAX)+1;
            R = round((x-x0)*Cos(f)+(y-y0)*Sin(f))+1;
            if R>=1 && R<=RMAX, H(R,f) = H(R,f)+1; votesSec2 = votesSec2+1; end
        end
    end
    tSec2(r) = toc;
end
fprintf(['PART4 sector without unique median %.4f s (%d votes), ' ...
         'speedup vs all angles %.2fx\n'], median(tSec2), votesSec2, ...
         median(tAll)/median(tSec2));
