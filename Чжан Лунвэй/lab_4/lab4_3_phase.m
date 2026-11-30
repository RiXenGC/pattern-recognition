%% =====================================================================
%  Лабораторная работа № 4.  Поиск объекта методами спектральной корреляции
%  Часть 3.  Фазовая корреляция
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
    tt = tic; R = PhaseCorr(A, B); t(k) = toc(tt);
end
fprintf('Время расчета: %.3f с\n', mean(t));

Rmax = max(real(R(:)));
[y, x] = find(real(R) == Rmax);
x = x(1); y = y(1);
fprintf('Максимум R = %.4f в точке (%d, %d)\n', Rmax, x, y);

f = figure('Color', 'w', 'Position', [100 100 800 620]);
imshow(R, []), hold on
plot(x, y, 'ro', 'MarkerSize', 12, 'LineWidth', 2);
title('Фазовая корреляционная функция', 'FontSize', 16);
savefig_png(f, 'fig_part3_corr');

f = figure('Color', 'w', 'Position', [100 100 800 620]);
imshow(A, []), hold on
rectangle('Position', [x y w1-1 h1-1], 'EdgeColor', 'r', 'LineWidth', 3);
title('Найденное положение', 'FontSize', 16);
savefig_png(f, 'fig_part3_pos');

%% ---------- устойчивость к искажениям кадра ----------
% 1. Изменение яркости
for d = [-100 -50 -20 20 50 100]
    [x1, y1] = peak(PhaseCorr(A, B + d));
    fprintf('Яркость %+4d: (%d, %d)\n', d, x1, y1);
end

% 2. Шум
R1 = PhaseCorr(A, imnoise(B/255, 'salt & pepper', 0.25) * 255);
[x1, y1] = peak(R1);
fprintf('Шум 25 %%:     (%d, %d), максимум %.4f\n', x1, y1, max(real(R1(:))));

% 3. Поворот
R1 = PhaseCorr(A, imrotate(B, 5));
[x1, y1] = peak(R1);
fprintf('Поворот 5°:   (%d, %d), максимум %.4f\n', x1, y1, max(real(R1(:))));

% 4. Масштабирование
R1 = PhaseCorr(A, imresize(B, 0.95));
[x1, y1] = peak(R1);
fprintf('Масштаб 0.95: (%d, %d), максимум %.4f\n', x1, y1, max(real(R1(:))));

% ---------------------------------------------------------------------
function R = PhaseCorr(A, B)
%PHASECORR  Фазовая корреляционная функция двух изображений
[h, w] = size(A);
Sa = fft2(A);
Sb = fft2(B, h, w);
Sr = Sa .* conj(Sb);
Sr = Sr ./ abs(Sr);            % оставляем только фазу спектра
R = ifft2(Sr);
end

function [x, y] = peak(R)
%PEAK  Положение максимума корреляционной функции
Rmax = max(real(R(:)));
[y, x] = find(real(R) == Rmax);
x = x(1); y = y(1);
end
