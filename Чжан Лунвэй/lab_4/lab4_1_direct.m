%% =====================================================================
%  Лабораторная работа № 4.  Поиск объекта методами спектральной корреляции
%  Часть 1.  Прямой расчет корреляционной функции
% =====================================================================
clear; close all; clc;

A = imread('ConcordOrthoPhoto.png');
if ndims(A) == 3, A = rgb2gray(A); end
B = imread('WestConcordOrthoPhoto.png');
B = imresize(B, 0.4);          % приведение кадра к масштабу карты
A = double(A);
B = double(B);

figure, imshow(A, []), title('Карта', 'FontSize', 16);
figure, imshow(B, []), title('Кадр', 'FontSize', 16);

[h, w] = size(A);
[h1, w1] = size(B);

R = zeros(h, w);
tic
for x = 1:w - w1 + 1
    fprintf('%d\n', x);                     % диагностический вывод номера столбца
    for y = 1:h - h1 + 1
        s = 0;
        for dx = 1:w1
            for dy = 1:h1
                s = s + A(y + dy - 1, x + dx - 1) * B(dy, dx);
            end
        end
        R(y, x) = s;
    end
end
toc

Rmax = max(R(:));
[y, x] = find(R == Rmax);
fprintf('Максимум R = %g в точке (%d, %d)\n', Rmax, x(1), y(1));
