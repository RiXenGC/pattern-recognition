%% =====================================================================
%  Лабораторная работа № 4.  Поиск объекта методами спектральной корреляции
%  Часть 4.  Градиентная корреляция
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

%% ---------- корреляция по модулю градиента ----------
t = zeros(1, 10);                  % время расчета — среднее по 10 запускам
for k = 1:10
    tt = tic; R = GradCorr(A, B); t(k) = toc(tt);
end
fprintf('Время расчета GradCorr: %.3f с\n', mean(t));

Rmax = max(real(R(:)));
[y, x] = find(real(R) == Rmax);
x = x(1); y = y(1);
fprintf('Модуль градиента: максимум %.4g в точке (%d, %d)\n', Rmax, x, y);

f = figure('Color', 'w', 'Position', [100 100 800 620]);
imshow(R, []), title('Корреляционная функция по модулю градиента', 'FontSize', 16);
savefig_png(f, 'fig_part4_grad');

f = figure('Color', 'w', 'Position', [100 100 800 620]);
imshow(A, []), hold on
rectangle('Position', [x y w1-1 h1-1], 'EdgeColor', 'r', 'LineWidth', 3);
title('Найденное положение - градиентная корреляция', 'FontSize', 16);
savefig_png(f, 'fig_part4_pos');

%% ---------- корреляция по компонентам градиента ----------
t = zeros(1, 10);
for k = 1:10
    tt = tic; Rxy = GradCorrXY(A, B); t(k) = toc(tt);
end
fprintf('Время расчета GradCorrXY: %.3f с\n', mean(t));

Rmax2 = max(real(Rxy(:)));
[y2, x2] = find(real(Rxy) == Rmax2);
x2 = x2(1); y2 = y2(1);
fprintf('Компоненты градиента: максимум %.4g в точке (%d, %d)\n', Rmax2, x2, y2);

f = figure('Color', 'w', 'Position', [100 100 800 620]);
imshow(Rxy, []), hold on
plot(x2, y2, 'ro', 'MarkerSize', 12, 'LineWidth', 2);
title('Покомпонентная градиентная корреляция', 'FontSize', 16);
savefig_png(f, 'fig_part4_xy');

f = figure('Color', 'w', 'Position', [100 100 800 620]);
imshow(A, []), hold on
rectangle('Position', [x2 y2 w1-1 h1-1], 'EdgeColor', 'r', 'LineWidth', 3);
title('Найденное положение - покомпонентная градиентная корреляция', 'FontSize', 16);
savefig_png(f, 'fig_part4_xy_pos');

%% ---------- устойчивость к искажениям кадра ----------
% 1. Изменение яркости
for d = [-100 -20 20 100]
    [x1, y1] = peak(GradCorr(A, B + d));
    fprintf('Grad: яркость %+4d: (%d, %d)\n', d, x1, y1);
end
% 2. Шум
[x1, y1] = peak(GradCorr(A, imnoise(B/255, 'salt & pepper', 0.10) * 255));
fprintf('Grad: шум 10 %%: (%d, %d)\n', x1, y1);
% 3. Поворот
for a = [2 5 10]
    [x1, y1] = peak(GradCorr(A, imrotate(B, a)));
    fprintf('Grad: поворот %d°: (%d, %d)\n', a, x1, y1);
end
% 4. Масштаб
for s = [0.95 0.90]
    [x1, y1] = peak(GradCorr(A, imresize(B, s)));
    fprintf('Grad: масштаб %.2f: (%d, %d)\n', s, x1, y1);
end

% то же для покомпонентной корреляции
for a = [2 5 10]
    [x1, y1] = peak(GradCorrXY(A, imrotate(B, a)));
    fprintf('XY:   поворот %d°: (%d, %d)\n', a, x1, y1);
end
for s = [0.95 0.90]
    [x1, y1] = peak(GradCorrXY(A, imresize(B, s)));
    fprintf('XY:   масштаб %.2f: (%d, %d)\n', s, x1, y1);
end

% ---------------------------------------------------------------------
function R = GradCorr(A, B)
%GRADCORR  Корреляция по модулю градиента яркости
[h, w] = size(A);
Ga = imgradient(A, 'Sobel');
Gb = imgradient(B, 'Sobel');
Sa = fft2(Ga);
Sb = fft2(Gb, h, w);
R = ifft2(Sa .* conj(Sb));
end

function R = GradCorrXY(A, B)
%GRADCORRXY  Корреляция по компонентам вектора градиента
[h, w] = size(A);
[Gya, Gxa] = imgradientxy(A, 'Sobel');
[Gyb, Gxb] = imgradientxy(B, 'Sobel');
Sr = fft2(Gxa) .* conj(fft2(Gxb, h, w)) ...
   + fft2(Gya) .* conj(fft2(Gyb, h, w));
R = ifft2(Sr);
end

function [x, y] = peak(R)
%PEAK  Положение максимума корреляционной функции
Rmax = max(real(R(:)));
[y, x] = find(real(R) == Rmax);
x = x(1); y = y(1);
end
