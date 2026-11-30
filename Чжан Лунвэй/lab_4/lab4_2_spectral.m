%% =====================================================================
%  Лабораторная работа № 4.  Поиск объекта методами спектральной корреляции
%  Часть 2.  Спектральный расчет корреляции
% =====================================================================
clear; close all; clc;

A = imread('ConcordOrthoPhoto.png');
if ndims(A) == 3, A = rgb2gray(A); end
B = imread('WestConcordOrthoPhoto.png');
B = imresize(B, 0.4);          % приведение кадра к масштабу карты
A = double(A);
B = double(B);
[h, w] = size(A);
[h1, w1] = size(B);

t = zeros(1, 10);                  % время расчета — среднее по 10 запускам
for k = 1:10
    tt = tic; R = FindCorr(A, B); t(k) = toc(tt);
end
fprintf('Время расчета: %.3f с\n', mean(t));

f = figure('Color', 'w', 'Position', [100 100 800 620]);
imshow(R, []), title('Корреляционная функция', 'FontSize', 16);
savefig_png(f, 'fig_part2_corr');

Rmax = max(real(R(:)));
[y, x] = find(real(R) == Rmax);
x = x(1); y = y(1);
fprintf('Максимум R = %g в точке (%d, %d)\n', Rmax, x, y);

f = figure('Color', 'w', 'Position', [100 100 800 620]);
imshow(A, []), hold on
rectangle('Position', [x y w1-1 h1-1], 'EdgeColor', 'r', 'LineWidth', 3);
title('Найденное положение', 'FontSize', 16);
savefig_png(f, 'fig_part2_pos');

% ---------------------------------------------------------------------
function R = FindCorr(A, B)
%FINDCORR  Корреляционная функция двух изображений спектральным методом
[h, w] = size(A);
Sa = fft2(A);
Sb = fft2(B, h, w);
Sr = Sa .* conj(Sb);
R = ifft2(Sr);
end
