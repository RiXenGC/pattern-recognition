% Lab 3 / Part 4 -- Hough line segments (PDF Appendix 4).
% Retains H/Xmin/Ymin/Xmax/Ymax and the red bitwise-overlay drawing.
% Self-study: accelerated voting with gradient direction +/-10 degrees.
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

% As in Part 3, use image-centered coordinates and rho >= 0.
x0 = (w+1)/2;
y0 = (h+1)/2;
RMAX = ceil(sqrt((w-1)^2+(h-1)^2)/2)+2;
FMAX = 360;
Cos = cosd(1:FMAX);
Sin = sind(1:FMAX);

% Extended accumulator from the Appendix: votes plus endpoint extents.
H = zeros(RMAX,FMAX);
Xmin = inf(RMAX,FMAX);
Ymin = inf(RMAX,FMAX);
Xmax = zeros(RMAX,FMAX);
Ymax = zeros(RMAX,FMAX);

% Sobel supplies the gradient direction (normal to the edge).
Sx = [-1 0 1; -2 0 2; -1 0 1];
S = im2double(A);
Dx = imfilter(S,Sx,'replicate','corr');
Dy = imfilter(S,Sx','replicate','corr');
gamma = atan2d(Dy,Dx);
[yy,xx] = find(E);
edgeDir = gamma(sub2ind([h,w],yy,xx));

% Baseline: the original Appendix votes for ALL 360 angles per edge pixel.
Hbase = zeros(RMAX,FMAX);
XminBase = inf(RMAX,FMAX); YminBase = inf(RMAX,FMAX);
XmaxBase = zeros(RMAX,FMAX); YmaxBase = zeros(RMAX,FMAX);
tic;
countBase = 0;
for point = 1:numel(xx)
    x = xx(point); y = yy(point);
    for f = 1:FMAX
        ro = (x-x0)*Cos(f)+(y-y0)*Sin(f);
        R = round(ro)+1;
        if R>=1 && R<=RMAX
            Hbase(R,f) = Hbase(R,f)+1;
            XminBase(R,f) = min(x,XminBase(R,f));
            YminBase(R,f) = min(y,YminBase(R,f));
            XmaxBase(R,f) = max(x,XmaxBase(R,f));
            YmaxBase(R,f) = max(y,YmaxBase(R,f));
            countBase = countBase+1;
        end
    end
end
timeBase = toc;

% Optimized: the edge normal must lie within +/-10 degrees of the gradient.
% Since a dark-to-light gradient has a sign, also test phi+180 degrees.
tic;
countFast = 0;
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
            countFast = countFast+1;
        end
    end
end
timeFast = toc;
fprintf('All-angle transform: %.4f s (%d votes).\n',timeBase,countBase);
fprintf('Gradient +/-10 deg: %.4f s (%d votes).\n',timeFast,countFast);
if timeFast>0, fprintf('Speedup = %.2fx\n',timeBase/timeFast); end

figure; imshow(-H,[]); title('Extended Hough accumulator');

% Draw FIVE finite segments onto a separate white image B.
B = uint8(255*ones(h,w));
for pass = 1:5
    Hmax = max(H(:));
    if Hmax<=0, break; end
    [Rbest,Fbest] = find(H==Hmax,1);
    ro = Rbest-1;

    if abs(Sin(Fbest)) > 1/sqrt(2)
        x = Xmin(Rbest,Fbest):Xmax(Rbest,Fbest);
        y = round(y0+(ro-(x-x0)*Cos(Fbest))/Sin(Fbest));
    else
        y = Ymin(Rbest,Fbest):Ymax(Rbest,Fbest);
        x = round(x0+(ro-(y-y0)*Sin(Fbest))/Cos(Fbest));
    end
    ok = x>=1 & x<=w & y>=1 & y<=h;
    idx = sub2ind([h,w],y(ok),x(ok));
    B(idx) = 0;
    fprintf('Segment %d: rho=%d, phi=%d, votes=%d\n', ...
            pass,ro,Fbest,Hmax);

    dr = 6; df = 8;
    rBins = max(1,Rbest-dr):min(RMAX,Rbest+dr);
    fBins = mod((Fbest-1)+(-df:df),FMAX)+1;
    H(rBins,fBins) = 0;
end
figure; imshow(B); title('Five extracted segments');

% Keep the Appendix method for painting red lines over the pentagon.
R = bitor(A,imcomplement(B));
G = bitand(A,B);
Blue = bitand(A,B);
C = cat(3,R,G,Blue);
figure; imshow(C); title('Segments in red on the original image');
