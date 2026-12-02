
%% LR3 - Edge Detection, Hough Lines and Segments
% 实验三：边缘处理、直线检测与线段检测

clear; clc; close all;

%% 0. 创建五边形图像
W = 256;
H = 256;

% 五边形顶点：最后一条边为竖直线
px = [50 180 210 130 50];
py = [60 40 120 210 180];

mask = poly2mask(px, py, H, W);
A8 = uint8(255 * (~mask));
imwrite(A8, 'pentagon.bmp');

A = im2double(A8);
[h,w] = size(A);

figure('Name','原始图像');
imshow(A8);
title('Original Pentagon');

%% ======================================================
% 第一部分：Sobel边缘检测与Canny比较
%% ======================================================

Sx = [-1 0 1; -2 0 2; -1 0 1];
Sy = Sx';

Dx = imfilter(A, Sx, 'replicate');
Dy = imfilter(A, Sy, 'replicate');

G = hypot(Dx,Dy);
gamma = atan2d(Dy,Dx);

E_sobel = edge(A,'Sobel');
E_canny = edge(A,'Canny');

figure('Name','Part 1 - Edge Detection');

subplot(2,3,1);
imshow(A);
title('Original');

subplot(2,3,2);
imshow(Dx,[]);
title('Sobel Dx');

subplot(2,3,3);
imshow(Dy,[]);
title('Sobel Dy');

subplot(2,3,4);
imshow(G,[]);
title('Gradient Magnitude');

subplot(2,3,5);
imshow(E_sobel);
title('Sobel Edges');

subplot(2,3,6);
imshow(E_canny);
title('Canny Edges');

fprintf('\n========== Part 1 ==========\n');
fprintf('Sobel edge pixels: %d\n',nnz(E_sobel));
fprintf('Canny edge pixels: %d\n',nnz(E_canny));

% 后续统一使用Canny得到的边缘点
E = E_canny;
[yEdge,xEdge] = find(E);
P = [xEdge,yEdge];
N = size(P,1);

fprintf('Edge points used: %d\n',N);

%% ======================================================
% 第二部分：标准霍夫变换 y=k*x+b
%% ======================================================

KMAX = 1000;
BMAX = 1000;
kmax = 5;
bmax = 1000;

% 原始算法
tic;
Hkb_base = houghKB(P,KMAX,BMAX,kmax,bmax,false);
t2_base = toc;

% 优化算法：常数预计算，向量化投票
tic;
Hkb_fast = houghKB(P,KMAX,BMAX,kmax,bmax,true);
t2_fast = toc;

fprintf('\n========== Part 2 ==========\n');
fprintf('Original time: %.6f s\n',t2_base);
fprintf('Optimized time: %.6f s\n',t2_fast);
fprintf('Speedup: %.3f x\n',t2_base/max(t2_fast,eps));
fprintf('Accumulator identical: %d\n', ...
    isequal(Hkb_base,Hkb_fast));

figure('Name','Part 2 - Standard Hough');

subplot(1,2,1);
imagesc(Hkb_fast');
axis xy;
colorbar;
xlabel('k index');
ylabel('b index');
title('Hough k-b Space');

subplot(1,2,2);
imshow(A8); hold on;
title('Four Detected Lines');

% 在参数空间寻找4个局部峰值
peaksKB = getPeaks(Hkb_fast,4,12,12);

for i = 1:size(peaksKB,1)
    ki = peaksKB(i,1);
    bi = peaksKB(i,2);

    k = (ki-1)*2*kmax/(KMAX-1)-kmax;
    b = (bi-1)*2*bmax/(BMAX-1)-bmax;

    drawKB(k,b,w,h);
end
hold off;

% 说明：
% y=kx+b无法表示真正的竖直直线。
% 本实验中五边形有一条竖直边，通常只能正确找到4条。


