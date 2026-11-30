clear; close all; clc;

A = imread('ConcordOrthoPhoto.png');         
B = imread('WestConcordOrthoPhoto.png');      


if size(A,3) == 3, A = rgb2gray(A); end
if size(B,3) == 3, B = rgb2gray(B); end


A = im2double(A);
B = im2double(B);

[h, w]   = size(A);
[h1, w1] = size(B);

fprintf('地图尺寸: %d x %d\n', h, w);
fprintf('帧尺寸  : %d x %d\n', h1, w1);


tic
Sa = fft2(A);
Sb = fft2(B, h, w);              

Sr = Sa .* conj(Sb);

Sr = Sr ./ (abs(Sr) + eps);

R = real(ifft2(Sr));
toc
fprintf('相位相关计算完成\n');

[Rmax, idx] = max(R(:));
[y, x] = ind2sub(size(R), idx);

fprintf('\n===== 找到的峰值位置 =====\n');
fprintf('y = %d , x = %d\n', y, x);
fprintf('峰值大小 = %.6f\n', Rmax);


figure('Name','相位相关函数','NumberTitle','off');
imshow(R, [0 max(R(:))]);
title(sprintf('相位相关函数（峰值 y=%d, x=%d）', y, x));
colorbar;
hold on;
plot(x, y, 'r+', 'MarkerSize', 25, 'LineWidth', 2);  % 标出峰值


figure('Name','相位相关 imagesc','NumberTitle','off');
imagesc(R);
axis image;
colormap jet;
colorbar;
title('相位相关 (imagesc)');
hold on;
plot(x, y, 'w+', 'MarkerSize', 25, 'LineWidth', 2);

A_show = A;

A_show(y:y+h1-1, x:x+w1-1) = A_show(y:y+h1-1, x:x+w1-1)*0.4 + B*0.6;

figure('Name','匹配结果','NumberTitle','off');
imshow(A_show);
title(sprintf('相位相关匹配结果  y=%d, x=%d', y, x));
hold on;

rectangle('Position', [x, y, w1, h1], 'EdgeColor', 'r', 'LineWidth', 2);