% Lab 3 / Part 1 -- Sobel edge detection (based on PDF Appendix 1).
% Run this .m script directly. Requires Image Processing Toolbox.
clear; close all; clc;

% Load the supplied pentagon; use a sample pentagon only if it is absent.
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
figure; imshow(A); title('Original pentagon');

% Sobel masks, derivatives, gradient magnitude and direction.
Sx = [-1 0 1; -2 0 2; -1 0 1];
Sy = Sx';
A = im2double(A);
Dx = imfilter(A,Sx,'replicate','corr');
Dy = imfilter(A,Sy,'replicate','corr');
G = sqrt(Dx.^2 + Dy.^2);
gamma = atan2d(Dy,Dx);

figure;
subplot(2,2,1); imshow(Dx,[]); title('Sobel Dx: vertical edges');
subplot(2,2,2); imshow(Dy,[]); title('Sobel Dy: horizontal edges');
subplot(2,2,3); imshow(G,[]); title('Gradient magnitude');
subplot(2,2,4); imagesc(gamma); axis image; colorbar;
title('Gradient direction (degrees)');

% PDF: edge(A) gives thin contours; self-study: compare Sobel and Canny.
E = edge(A);
E1 = edge(A,'Sobel');
E2 = edge(A,'Canny');
figure;
subplot(1,3,1); imshow(imcomplement(E)); title('edge(A)');
subplot(1,3,2); imshow(imcomplement(E1)); title('Sobel');
subplot(1,3,3); imshow(imcomplement(E2)); title('Canny');
fprintf('Sobel: %d pixels; Canny: %d pixels.\n',nnz(E1),nnz(E2));
disp(['Difference: Canny uses smoothing, nonmaximum suppression and ', ...
      'hysteresis thresholds, so its contours are often thinner and ', ...
      'more continuous than simple Sobel thresholding.']);
