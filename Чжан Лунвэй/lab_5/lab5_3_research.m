%% =====================================================================
%  Лабораторная работа № 5.  Поиск объекта методами обобщенного
%  преобразования Хафа
%  Часть 3.  Исследование обобщенного преобразования Хафа
% =====================================================================
clear; close all; clc;

A = imread('ConcordOrthoPhoto.png');
if ndims(A) == 3, A = rgb2gray(A); end
B = imread('WestConcordOrthoPhoto.png');
B = imresize(B, 0.4);              % приведение кадра к масштабу карты

% правильное положение
R = FindGHT2(A, B);
[~, index] = max(R(:));
[yTrue, xTrue] = ind2sub(size(R), index);
fprintf('Правильное положение: x = %d, y = %d\n\n', xTrue, yTrue);

%% ---------- 1. Исследование влияния поворота ----------
angles = -20:1:20;
errorRotation = zeros(size(angles));
errorRotationFiltered = zeros(size(angles));

for k = 1:length(angles)
    Brot = imrotate(B, angles(k), 'bilinear', 'crop');

    R = FindGHT2(A, Brot);
    errorRotation(k) = errorOf(R, xTrue, yTrue);

    R1 = imfilter(R, ones(7));
    errorRotationFiltered(k) = errorOf(R1, xTrue, yTrue);
end

f1 = figure('Color', 'w', 'Position', [100 100 700 525]);
plot(angles, errorRotation, 'o-', 'LineWidth', 1.5);
hold on, grid on
plot(angles, errorRotationFiltered, 's-', 'LineWidth', 1.5);
xlabel('Угол поворота, градусы');
ylabel('Ошибка положения, пиксели');
title('Зависимость ошибки положения от угла поворота');
legend('ОПХ', 'ОПХ после усреднения R1 = imfilter(R, ones(7))', 'Location', 'best');
savefig_png(f1, 'fig5_rot');

%% ---------- 2. Исследование влияния масштаба ----------
scales = 0.80:0.02:1.20;
errorScale = zeros(size(scales));
errorScaleFiltered = zeros(size(scales));

for k = 1:length(scales)
    Bscaled = imresize(B, scales(k));

    R = FindGHT2(A, Bscaled);
    errorScale(k) = errorOf(R, xTrue, yTrue);

    R1 = imfilter(R, ones(7));
    errorScaleFiltered(k) = errorOf(R1, xTrue, yTrue);
end

f2 = figure('Color', 'w', 'Position', [100 100 700 525]);
plot(scales, errorScale, 'o-', 'LineWidth', 1.5);
hold on, grid on
plot(scales, errorScaleFiltered, 's-', 'LineWidth', 1.5);
xlabel('Коэффициент масштаба');
ylabel('Ошибка положения, пиксели');
title('Зависимость ошибки положения от масштаба');
legend('ОПХ', 'ОПХ после усреднения R1 = imfilter(R, ones(7))', 'Location', 'best');
savefig_png(f2, 'fig5_scale');

%% ---------- 3. Исследование влияния шума ----------
noiseLevels = 0:0.05:1.0;
rng(1);                       % воспроизводимость эксперимента с шумом
errorNoise = zeros(size(noiseLevels));

Bd = im2double(B);
for k = 1:length(noiseLevels)
    sigma = noiseLevels(k);
    if sigma == 0
        Bnoise = Bd;
    else
        Bnoise = imnoise(Bd, 'gaussian', 0, sigma^2);
    end
    R = FindGHT2(A, Bnoise);
    errorNoise(k) = errorOf(R, xTrue, yTrue);
end

f3 = figure('Color', 'w', 'Position', [100 100 700 525]);
plot(noiseLevels, errorNoise, 'o-', 'LineWidth', 1.5);
grid on
xlabel('Уровень шума');
ylabel('Ошибка положения, пиксели');
title('Зависимость ошибки положения от уровня шума');
savefig_png(f3, 'fig5_noise');

%% ---------- критические значения ----------
Ecrit = 20;
iPos = find(angles >= 0 & errorRotation > Ecrit, 1);
iNeg = find(angles <= 0 & errorRotation > Ecrit, 1, 'last');
iUp  = find(scales >= 1 & errorScale > Ecrit, 1);
iDown = find(scales <= 1 & errorScale > Ecrit, 1, 'last');
iNoise = find(noiseLevels >= 0 & errorNoise > Ecrit, 1);

fprintf('Критический положительный угол: %.1f\n', angles(iPos));
fprintf('Критический отрицательный угол: %.1f\n', angles(iNeg));
fprintf('Критический масштаб (увеличение): %.2f\n', scales(iUp));
fprintf('Критический масштаб (уменьшение): %.2f\n', scales(iDown));
fprintf('Критический уровень шума: %.2f\n', noiseLevels(iNoise));

% ---------------------------------------------------------------------
function e = errorOf(R, xTrue, yTrue)
%ERROROF  Ошибка положения максимума отклика
[~, index] = max(R(:));
[y, x] = ind2sub(size(R), index);
e = sqrt((x - xTrue)^2 + (y - yTrue)^2);
end
