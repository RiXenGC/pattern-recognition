clear; close all; clc;


imgPath = fullfile(getenv('USERPROFILE'), 'Desktop', '5_angle.png');
A = imread(imgPath);

[h, w, p] = size(A);
if p == 3
    A = rgb2gray(A);
end

figure, imshow(A), title('原始图像');


Sx = [-1  0  1;
      -2  0  2;
      -1  0  1];
Sy = Sx';

A = im2double(A);
Dx = imfilter(A, Sx, 'replicate');   
Dy = imfilter(A, Sy, 'replicate');   

figure, imshow(Dx, []), title('垂直边界 (Dx)');
figure, imshow(Dy, []), title('水平边界 (Dy)');


G     = sqrt(Dx.^2 + Dy.^2);
gamma = atan2d(Dy, Dx);             

figure, imshow(imcomplement(G), []), title('梯度模 |G|');
figure, imshow(gamma, []), title('梯度相位');

E = edge(A, 'Sobel');               
figure, imshow(imcomplement(E)), title('单位厚度边界 (edge)');