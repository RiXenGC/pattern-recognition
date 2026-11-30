%% =====================================================================
%  Лабораторная работа № 5.  Поиск объекта методами обобщенного
%  преобразования Хафа
%  Часть 1.  Понятие о GHT
% =====================================================================
clear; close all; clc;

A = imread('ConcordOrthoPhoto.png');
if ndims(A) == 3, A = rgb2gray(A); end
B = imread('WestConcordOrthoPhoto.png');
B = imresize(B, 0.4);              % приведение кадра к масштабу карты


% преобразование Хафа
tic
H = FindGHT(A, B);
searchTime = toc;
fprintf('Время поиска: %.4f с\n', searchTime);

f1 = figure('Color', 'w', 'Position', [100 100 800 620]);
imshow(H, []), hold on
[maxResponse, linearIndex] = max(H(:));
[yMax, xMax] = ind2sub(size(H), linearIndex);
plot(xMax, yMax, 'ro', 'MarkerSize', 12, 'LineWidth', 1.5);
title('Пространство поиска GHT', 'FontSize', 16);
hold off
savefig_png(f1, 'fig5_ght_space');

% максимальный отклик
[hFrame, wFrame] = size(B);
fprintf('Максимальный отклик: %d в точке (%d, %d)\n', maxResponse, xMax, yMax);

% найденное положение кадра
f2 = figure('Color', 'w', 'Position', [100 100 800 620]);
imshow(A, []), hold on
rectangle('Position', [xMax, yMax, wFrame, hFrame], 'EdgeColor', 'r', 'LineWidth', 2);
plot(xMax, yMax, 'r+', 'MarkerSize', 12, 'LineWidth', 2);
title(sprintf('Найденное положение: x = %d, y = %d', xMax, yMax), 'FontSize', 16);
hold off
savefig_png(f2, 'fig5_ght_pos');
