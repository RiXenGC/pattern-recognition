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

% 如果位置不对，可尝试取消下面注释进行亮度微调
% B = B - 0.08;
% B = B - 0.12;

%% ==================== 轮廓相关计算 ====================
tic
Ea = edge(A, 'Sobel');        % 也可以换成 'Canny'
Eb = edge(B, 'Sobel');

Sa = fft2(double(Ea));
Sb = fft2(double(Eb), h, w);
Sr = Sa .* conj(Sb);
R  = real(ifft2(Sr));
toc
fprintf('轮廓相关计算完成\n\n');

%% ==================== 诊断信息 ====================
fprintf('R 最小值: %.4e\n', min(R(:)));
fprintf('R 最大值: %.4e\n', max(R(:)));
fprintf('R 均值  : %.4e\n', mean(R(:)));

%% ==================== 找峰值 ====================
[Rmax, idx] = max(R(:));
[y, x] = ind2sub(size(R), idx);

fprintf('\n===== 轮廓相关峰值 =====\n');
fprintf('位置: y = %d , x = %d\n', y, x);
fprintf('峰值大小: %.4e\n\n', Rmax);

%% ==================== 显示相关函数（改进）====================
% 方法1：减均值后显示（推荐）
R_disp = R - mean(R(:));
figure('Name','轮廓相关函数');
imshow(R_disp, []), title(sprintf('轮廓相关函数 (y=%d, x=%d)', y, x));
colorbar;
hold on;
plot(x, y, 'r+', 'MarkerSize', 22, 'LineWidth', 2);

% 方法2：imagesc + jet
figure('Name','轮廓相关 imagesc');
imagesc(R);
axis image;
colormap jet;
colorbar;
title('轮廓相关 (imagesc)');
hold on;
plot(x, y, 'w+', 'MarkerSize', 22, 'LineWidth', 2);

%% ==================== 叠加显示匹配结果 ====================
A_show = A;
A_show(y:y+h1-1, x:x+w1-1) = A_show(y:y+h1-1, x:x+w1-1)*0.4 + B*0.6;

figure('Name','轮廓相关匹配结果', 'NumberTitle','off');
imshow(A_show);
title(sprintf('轮廓相关匹配结果  y=%d, x=%d', y, x));
hold on;
rectangle('Position', [x, y, w1, h1], 'EdgeColor', 'r', 'LineWidth', 2.5);

%% ==================== 额外：显示边缘图方便检查 ====================
figure('Name','边缘检测结果');
subplot(1,2,1); imshow(Ea); title('地图边缘');
subplot(1,2,2); imshow(Eb); title('帧边缘');