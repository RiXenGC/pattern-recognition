clear; close all; clc;

A = imread('ConcordOrthoPhoto.png');  
B = imread('WestConcordOrthoPhoto.png');

if size(A,3) == 3, A = rgb2gray(A); end
if size(B,3) == 3, B = rgb2gray(B); end

A = im2double(A);
B = im2double(B);

[h, w]   = size(A);
[h1, w1] = size(B);


tic
Sa = fft2(A);
Sb = fft2(B, h, w);        
Sr = Sa .* conj(Sb);
R  = real(ifft2(Sr));        
toc
fprintf('光谱相关计算完成\n');

R_disp = R - mean(R(:));
figure, imshow(R_disp, []), title('光谱相关（减去均值）');
colorbar;

[Rmax, idx] = max(R(:));
[y, x] = ind2sub(size(R), idx);
fprintf('最大值位置: y=%d, x=%d\n', y, x);


A_show = A;
A_show(y:y+h1-1, x:x+w1-1) = B * 0.7 + 0.3;  
figure('Name','找到的位置');
imshow(A_show), title(sprintf('找到位置 (y=%d, x=%d)', y, x));
