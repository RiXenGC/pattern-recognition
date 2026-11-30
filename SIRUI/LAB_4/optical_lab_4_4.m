clear; close all; clc;

%% ==================== 读取图像 ====================
A = imread('ConcordOrthoPhoto.png');          % 地图
B = imread('WestConcordOrthoPhoto.png');      % 帧

if size(A,3) == 3, A = rgb2gray(A); end
if size(B,3) == 3, B = rgb2gray(B); end

A = im2double(A);
B = im2double(B);

[h, w]   = size(A);
[h1, w1] = size(B);

fprintf('地图尺寸: %d x %d\n', h, w);
fprintf('帧尺寸  : %d x %d\n\n', h1, w1);

% 如果位置总是不对，可以尝试取消下面某一行注释
% B = B - 0.08;
% B = B - 0.12;

%% ==================== 方法1：梯度模相关 ====================
tic
Ga = imgradient(A, 'Sobel');
Gb = imgradient(B, 'Sobel');

Sa = fft2(Ga);
Sb = fft2(Gb, h, w);
Sr = Sa .* conj(Sb);
R1 = real(ifft2(Sr));
t1 = toc;

fprintf('【梯度模相关】耗时: %.3f 秒\n', t1);

% 找峰值
[Rmax1, idx] = max(R1(:));
[y1, x1] = ind2sub(size(R1), idx);
fprintf('梯度模峰值位置: y=%d, x=%d  (峰值=%.4e)\n\n', y1, x1, Rmax1);

% 显示相关函数（改进版）
figure('Name','梯度模相关函数');
R1_disp = R1 - mean(R1(:));          % 减均值提高对比度
imshow(R1_disp, []), title(sprintf('梯度模相关 (y=%d, x=%d)', y1, x1));
colorbar;
hold on; plot(x1, y1, 'r+', 'MarkerSize', 20, 'LineWidth', 2);

%% ==================== 方法2：梯度分量相关 ====================
tic
[Gya, Gxa] = imgradientxy(A, 'Sobel');
[Gyb, Gxb] = imgradientxy(B, 'Sobel');

% Gx 分量
Sa = fft2(Gxa);
Sb = fft2(Gxb, h, w);
Sr = Sa .* conj(Sb);

% 加上 Gy 分量
Sa = fft2(Gya);
Sb = fft2(Gyb, h, w);
Sr = Sr + Sa .* conj(Sb);

R2 = real(ifft2(Sr));
t2 = toc;

fprintf('【梯度分量相关】耗时: %.3f 秒\n', t2);

% 找峰值
[Rmax2, idx] = max(R2(:));
[y2, x2] = ind2sub(size(R2), idx);
fprintf('梯度分量峰值位置: y=%d, x=%d  (峰值=%.4e)\n\n', y2, x2, Rmax2);

% 显示相关函数（改进版）
figure('Name','梯度分量相关函数');
R2_disp = R2 - mean(R2(:));
imshow(R2_disp, []), title(sprintf('梯度分量相关 (y=%d, x=%d)', y2, x2));
colorbar;
hold on; plot(x2, y2, 'r+', 'MarkerSize', 20, 'LineWidth', 2);

%% ==================== 叠加显示结果（推荐看这个）====================
% 使用梯度分量的结果进行叠加
A_show = A;
A_show(y2:y2+h1-1, x2:x2+w1-1) = A_show(y2:y2+h1-1, x2:x2+w1-1)*0.4 + B*0.6;

figure('Name','梯度相关匹配结果', 'NumberTitle','off');
imshow(A_show);
title(sprintf('梯度分量相关匹配结果  y=%d, x=%d', y2, x2));
hold on;
rectangle('Position', [x2, y2, w1, h1], 'EdgeColor', 'r', 'LineWidth', 2.5);

% 同时也把梯度模的结果画出来对比
A_show2 = A;
A_show2(y1:y1+h1-1, x1:x1+w1-1) = A_show2(y1:y1+h1-1, x1:x1+w1-1)*0.4 + B*0.6;

figure('Name','梯度模匹配结果', 'NumberTitle','off');
imshow(A_show2);
title(sprintf('梯度模相关匹配结果  y=%d, x=%d', y1, x1));
hold on;
rectangle('Position', [x1, y1, w1, h1], 'EdgeColor', 'g', 'LineWidth', 2.5);

%% ==================== 简单对比 ====================
fprintf('========== 对比 ==========\n');
fprintf('梯度模位置   : y=%d, x=%d\n', y1, x1);
fprintf('梯度分量位置 : y=%d, x=%d\n', y2, x2);
fprintf('两个方法位置是否接近: %s\n', ...
    string(abs(y1-y2)<10 && abs(x1-x2)<10));