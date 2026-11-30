% Lab 3 / Part 3 -- Normal-form Hough transform (PDF Appendix 3).
% Includes both self-study changes: image-centered origin and trig lookup.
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

% The reference uses x,y measured from the top left; for the self-study
% exercise, shift the origin to the IMAGE CENTER before voting/drawing.
x0 = (w+1)/2;
y0 = (h+1)/2;
RMAX = ceil(sqrt((w-1)^2+(h-1)^2)/2)+2;
FMAX = 360;
H = zeros(RMAX,FMAX);

% A one-degree table of sines and cosines, computed once outside loops.
Cos = cosd(1:FMAX);
Sin = sind(1:FMAX);
[yy,xx] = find(E);
nTest = min(200,numel(xx));

% Benchmark: PDF original computes the trig functions in its inner loop.
tic;
Hslow = zeros(RMAX,FMAX);
for point = 1:nTest
    x = xx(point)-x0;
    y = yy(point)-y0;
    for f = 1:FMAX
        ro = x*cosd(f)+y*sind(f);
        R = round(ro)+1;
        if R>=1 && R<=RMAX
            Hslow(R,f) = Hslow(R,f)+1;
        end
    end
end
slowTime = toc;

tic;
Hfast = zeros(RMAX,FMAX);
for point = 1:nTest
    x = xx(point)-x0;
    y = yy(point)-y0;
    for f = 1:FMAX
        ro = x*Cos(f)+y*Sin(f);
        R = round(ro)+1;
        if R>=1 && R<=RMAX
            Hfast(R,f) = Hfast(R,f)+1;
        end
    end
end
fastTime = toc;
fprintf('Original trigonometry: %.4f s; lookup table: %.4f s.\n', ...
        slowTime,fastTime);
if fastTime>0, fprintf('Speedup = %.2fx\n',slowTime/fastTime); end

% Normal-form Hough voting, rho = x*cos(phi) + y*sin(phi).
for point = 1:numel(xx)
    x = xx(point)-x0;
    y = yy(point)-y0;
    for f = 1:FMAX
        ro = x*Cos(f)+y*Sin(f);
        R = round(ro)+1;
        if R>=1 && R<=RMAX
            H(R,f) = H(R,f)+1;
        end
    end
end

figure;
subplot(1,2,1); imshow(-H,[]);
title('image coordinates'); xlabel('phi index'); ylabel('rho index');
subplot(1,2,2); imagesc(1:FMAX,0:RMAX-1,H); axis xy;
xlabel('phi (degrees)'); ylabel('rho'); colorbar;
title('Rho axis upward');

% Find five distinct peaks, draw full lines over the original pentagon.
figure; imshow(A); hold on;
for pass = 1:5
    Hmax = max(H(:));
    if Hmax<=0, break; end
    [Rbest,Fbest] = find(H==Hmax,1);
    ro = Rbest-1;
    fprintf('Line %d: rho=%d, phi=%d, votes=%d\n', ...
            pass,ro,Fbest,Hmax);

    % Both x- and y-directed rendering, as requested by the PDF.
    if abs(Sin(Fbest)) > 1/sqrt(2)
        x = 1:w;
        y = y0+(ro-(x-x0)*Cos(Fbest))/Sin(Fbest);
    else
        y = 1:h;
        x = x0+(ro-(y-y0)*Sin(Fbest))/Cos(Fbest);
    end
    ok = x>=1 & x<=w & y>=1 & y<=h;
    plot(x(ok),y(ok),'r-','LineWidth',1.6);

    % Suppress a local neighborhood, wrapping around the 360-degree seam.
    dr = 6; df = 8;
    rBins = max(1,Rbest-dr):min(RMAX,Rbest+dr);
    fBins = mod((Fbest-1)+(-df:df),FMAX)+1;
    H(rBins,fBins) = 0;
end
title('Five straight lines in normal form'); hold off;

disp(['Image display coordinates increase downward, so sinusoids appear ', ...
      'inverted compared with a mathematical graph. Centering the origin ', ...
      'changes their phases and reduces rho range to half the diagonal.']);
