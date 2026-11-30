% Extra measurement for the report: extents of the five detected segments.
% Mirrors the voting stage of lab3_part4_segments.m (gradient sector +/-10 deg).
clear; close all; clc;
A = imread('pentagon.bmp');
[h,w,p] = size(A);
if p == 3, A = rgb2gray(A); end
E = edge(A,'Canny');

x0 = (w+1)/2; y0 = (h+1)/2;
RMAX = ceil(sqrt((w-1)^2+(h-1)^2)/2)+2;
FMAX = 360;
Cos = cosd(1:FMAX); Sin = sind(1:FMAX);

H = zeros(RMAX,FMAX);
Xmin = inf(RMAX,FMAX); Ymin = inf(RMAX,FMAX);
Xmax = zeros(RMAX,FMAX); Ymax = zeros(RMAX,FMAX);

Sx = [-1 0 1; -2 0 2; -1 0 1];
S = im2double(A);
Dx = imfilter(S,Sx,'replicate','corr');
Dy = imfilter(S,Sx','replicate','corr');
gamma = atan2d(Dy,Dx);
[yy,xx] = find(E);
edgeDir = gamma(sub2ind([h,w],yy,xx));

angleError = 10;
for point = 1:numel(xx)
    x = xx(point); y = yy(point);
    g = round(edgeDir(point));
    f1 = mod(g+(-angleError:angleError)-1,FMAX)+1;
    f2 = mod(g+180+(-angleError:angleError)-1,FMAX)+1;
    fList = unique([f1 f2]);
    for f = fList
        ro = (x-x0)*Cos(f)+(y-y0)*Sin(f);
        R = round(ro)+1;
        if R>=1 && R<=RMAX
            H(R,f) = H(R,f)+1;
            Xmin(R,f) = min(x,Xmin(R,f));
            Ymin(R,f) = min(y,Ymin(R,f));
            Xmax(R,f) = max(x,Xmax(R,f));
            Ymax(R,f) = max(y,Ymax(R,f));
        end
    end
end

fprintf('edge pixels: %d\n', numel(xx));
for pass = 1:5
    Hmax = max(H(:));
    if Hmax<=0, break; end
    [Rbest,Fbest] = find(H==Hmax,1);
    ro = Rbest-1;
    xa = Xmin(Rbest,Fbest); xb = Xmax(Rbest,Fbest);
    ya = Ymin(Rbest,Fbest); yb = Ymax(Rbest,Fbest);
    L = hypot(xb-xa, yb-ya);
    fprintf(['Segment %d: rho=%d phi=%d votes=%d  A=(%d,%d) B=(%d,%d) ' ...
             'length=%.1f px\n'], pass, ro, Fbest, Hmax, xa, ya, xb, yb, L);
    dr = 6; df = 8;
    rBins = max(1,Rbest-dr):min(RMAX,Rbest+dr);
    fBins = mod((Fbest-1)+(-df:df),FMAX)+1;
    H(rBins,fBins) = 0;
end
