%% =====================================================================
%  Лабораторная работа № 5.  Поиск объекта методами обобщенного
%  преобразования Хафа
%  Часть 2.  Преобразование Хафа с использованием направления градиента
% =====================================================================
clear; close all; clc;

A = imread('ConcordOrthoPhoto.png');
if ndims(A) == 3, A = rgb2gray(A); end
B = imread('WestConcordOrthoPhoto.png');
B = imresize(B, 0.4);              % приведение кадра к масштабу карты

% GHT с использованием направления градиента
tic
H = FindGHT2(A, B);
searchTime = toc;
fprintf('Время поиска: %.4f с\n\n', searchTime);

% максимальный отклик
[maxResponse, index] = max(H(:));
[yMax, xMax] = ind2sub(size(H), index);

fprintf('Максимальный отклик Хафа = %d\n', maxResponse);
fprintf('Найденное смещение:\n');
fprintf('dx = %d\n', xMax);
fprintf('dy = %d\n', yMax);

% пространство поиска
f1 = figure('Color', 'w', 'Position', [100 100 800 620]);
imshow(H, []), hold on
plot(xMax, yMax, 'ro', 'MarkerSize', 12, 'LineWidth', 1.5);
title('Пространство поиска GHT', 'FontSize', 16);
hold off
savefig_png(f1, 'fig5_ght2_space');

% найденное положение кадра
[hFrame, wFrame] = size(B);

f2 = figure('Color', 'w', 'Position', [100 100 800 620]);
imshow(A, []), hold on
rectangle('Position', [xMax yMax wFrame hFrame], 'EdgeColor', 'r', 'LineWidth', 2);
plot(xMax, yMax, 'r+', 'MarkerSize', 12, 'LineWidth', 2);
title(sprintf('Найденное положение: x = %d, y = %d', xMax, yMax), 'FontSize', 16);
hold off
savefig_png(f2, 'fig5_ght2_pos');
