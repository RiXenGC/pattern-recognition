%% lab4_main.m
% 中文：实验室工作 №4 主脚本，完成相关搜索、计时和鲁棒性实验。
% Русский: Главный скрипт лабораторной №4: корреляционный поиск, тайминг и эксперименты.
clear; clc; close all;

%% 1. 加载图像 / Загрузка изображений
mapFile   = 'ConcordOrthoPhoto.png';
frameFile = 'WestConcordOrthoPhoto.png';

if ~isfile(mapFile) || ~isfile(frameFile)
    error('未找到图像文件 / Не найдены файлы изображений: %s, %s', mapFile, frameFile);
end

A = imread(mapFile);
B0 = imread(frameFile);

% 中文：转为灰度 double；俄语：В оттенки серого и double.
if size(A,3) == 3,  A  = rgb2gray(A);  end
if size(B0,3) == 3, B0 = rgb2gray(B0); end
A  = double(A);
B0 = double(B0);

[hA, wA] = size(A);
[hB, wB] = size(B0);

fprintf('地图尺寸 / Размер карты: %d x %d\n', hA, wA);
fprintf('帧尺寸   / Размер кадра: %d x %d\n', hB, wB);

figure('Name','地图 A / Карта A');
imshow(A, []); title('地图 A / Карта A');

figure('Name','帧 B / Кадр B');
imshow(B0, []); title('帧 B / Кадр B');

%% 2. 方法列表 / Список методов
methodNames = {'Spectral', 'Phase', 'Gradient magnitude', ...
               'Gradient components', 'Contour'};
methodFuns  = {@corr_spectral, @corr_phase, @corr_gradient_mag, ...
               @corr_gradient_components, @corr_contour};

nMethods = numel(methodFuns);
times    = zeros(nMethods,1);
positions = zeros(nMethods,2);
Rall      = cell(nMethods,1);

%% 3. 各方法计算、计时、显示 / Расчёт, тайминг и отображение
for k = 1:nMethods
    f = methodFuns{k};
    tic;
    R = f(A, B0);
    times(k) = toc;

    [y, x, Rmax] = find_peak_position(R);
    positions(k,:) = [y, x];
    Rall{k} = R;

    fprintf('\n方法 / Метод: %s\n', methodNames{k});
    fprintf('  时间 / Время: %.4f s\n', times(k));
    fprintf('  峰值 / Пик: y=%d, x=%d, Rmax=%.6g\n', y, x, Rmax);

    % 中文：显示相关函数；俄语：Показать корреляционную функцию.
    figure('Name', ['R: ' methodNames{k}]);
    imagesc(R); colormap gray; axis image; colorbar;
    title(['相关函数 / Корреляционная функция: ' methodNames{k}]);

    % 中文：将帧叠加到找到的位置；俄语：Наложить кадр в найденную позицию.
    Aov = overlay_frame(A, B0, y, x, 50);
    figure('Name', ['Position: ' methodNames{k}]);
    imshow(Aov, []);
    title(['找到的位置 / Найденное положение: ' methodNames{k}]);
end

%% 4. 频谱法：亮度修正 -20 / Спектральный метод: поправка яркости -20
% 中文：演示伪最大值及亮度修正；俄语：Демонстрация ложного максимума и поправки яркости.
Bcorr = min(max(B0 - 20, 0), 255);
RspecCorr = corr_spectral(A, Bcorr);
[y, x] = find_peak_position(RspecCorr);
figure('Name','Spectral B-20');
imshow(overlay_frame(A, Bcorr, y, x, 50), []);
title('频谱法，帧亮度 -20 / Спектральный метод, B-20');

%% 5. 直接法演示与小图耗时估算 / Демонстрация прямого метода
fprintf('\n直接法演示（缩小图像）/ Демонстрация прямого метода на уменьшенном изображении...\n');
scaleSmall = 0.10;
As = imresize(A, scaleSmall);
Bs = imresize(B0, scaleSmall);

tic;
Rs = corr_direct(As, Bs);
tSmall = toc;

Nfull  = (hA - hB + 1) * (wA - wB + 1);
Nsmall = (size(As,1) - size(Bs,1) + 1) * (size(As,2) - size(Bs,2) + 1);
tEst = tSmall * Nfull / max(Nsmall,1);

fprintf('小图直接法时间 / Время прямого метода на малом изображении: %.3f s\n', tSmall);
fprintf('全图直接法估算 / Оценка полного прямого метода: %.1f s (%.2f h)\n', tEst, tEst/3600);
fprintf('频谱法加速比估算 / Оценка ускорения: %.1f раз\n', tEst / max(times(1), eps));

%% 6. 鲁棒性实验 / Эксперименты по устойчивости
% 中文：基准位置由相位相关确定；俄语：Эталонная позиция по фазовой корреляции.
[y0, x0] = find_peak_position(corr_phase(A, B0));
fprintf('\n基准位置 / Эталонная позиция: y=%d, x=%d\n', y0, x0);

brightness_offsets = [-100, -50, -20, 0, 20, 50, 100];
noise_levels       = 0:10:100;       % 百分比 / проценты
angles             = 0:1:5;          % 度 / градусы
scales             = 0.90:0.01:1.00; % 缩放 / масштаб
threshold          = 25;             % 允许误差，像素 / порог ошибки, px

results = struct();

for k = 1:nMethods
    f = methodFuns{k};
    results(k).name = methodNames{k};

    errB = zeros(size(brightness_offsets));
    errN = zeros(size(noise_levels));
    errA = zeros(size(angles));
    errS = zeros(size(scales));

    % 亮度变化 / Изменение яркости
    for i = 1:numel(brightness_offsets)
        Bt = min(max(B0 + brightness_offsets(i), 0), 255);
        errB(i) = position_error(f, A, Bt, [y0, x0]);
    end

    % 噪声 / Шум
    for i = 1:numel(noise_levels)
        Bt = add_gaussian_noise(B0, noise_levels(i));
        errN(i) = position_error(f, A, Bt, [y0, x0]);
    end

    % 旋转 / Поворот
    for i = 1:numel(angles)
        Bt = imrotate(B0, angles(i), 'bilinear', 'crop');
        errA(i) = position_error(f, A, Bt, [y0, x0]);
    end

    % 缩放 / Масштабирование
    for i = 1:numel(scales)
        Bt = imresize(B0, scales(i));
        errS(i) = position_error(f, A, Bt, [y0, x0]);
    end

    results(k).errB = errB;
    results(k).errN = errN;
    results(k).errA = errA;
    results(k).errS = errS;
end

%% 7. 绘制误差曲线 / Построение графиков ошибок
plot_error_curve(brightness_offsets, results, 'errB', ...
    '亮度偏移 / Сдвиг яркости', '亮度影响 / Влияние яркости');
plot_error_curve(noise_levels, results, 'errN', ...
    '噪声水平, % / Уровень шума, %', '噪声影响 / Влияние шума');
plot_error_curve(angles, results, 'errA', ...
    '旋转角, ° / Угол поворота, °', '旋转影响 / Влияние поворота');
plot_error_curve(scales, results, 'errS', ...
    '缩放比例 / Масштаб', '缩放影响 / Влияние масштаба');

%% 8. 临界值表格 / Таблица критических значений
critBright = zeros(1,nMethods);
critNoise  = zeros(1,nMethods);
critAngle  = zeros(1,nMethods);
critScale  = zeros(1,nMethods);

for k = 1:nMethods
    critBright(k) = first_exceed_abs(brightness_offsets, results(k).errB, threshold);
    critNoise(k)  = first_exceed(noise_levels,       results(k).errN, threshold);
    critAngle(k)  = first_exceed(angles,             results(k).errA, threshold);
    critScale(k)  = first_exceed(scales,             results(k).errS, threshold);
end

T = table(methodNames', times, critBright', critNoise', critAngle', critScale', ...
    'VariableNames', {'Method','Time_s','CritBrightOffset','CritNoisePercent', ...
                      'CritAngleDeg','CritScale'});
disp('方法比较表 / Таблица сравнения методов:');
disp(T);

save('lab4_results.mat', 'results', 'times', 'methodNames', ...
     'brightness_offsets', 'noise_levels', 'angles', 'scales', ...
     'threshold', 'critBright', 'critNoise', 'critAngle', 'critScale');

fprintf('\n结果已保存到 lab4_results.mat / Результаты сохранены в lab4_results.mat\n');

%% ================= 局部函数 / Локальные функции =================
function plot_error_curve(params, results, field, xlab, ttl)
    % 中文：绘制各方法误差曲线；俄语：Графики ошибок методов.
    figure('Name', ttl);
    hold on; grid on;
    for k = 1:numel(results)
        plot(params, results(k).(field), '-o', 'LineWidth', 1.2, ...
             'DisplayName', results(k).name);
    end
    xlabel(xlab);
    ylabel('定位误差, px / Ошибка позиции, px');
    title(ttl);
    legend('Location','best');
end

function Bn = add_gaussian_noise(B, percent)
    % 中文：按百分比添加高斯噪声；俄语：Добавить гауссов шум в процентах.
    B01 = B / 255;
    sigma = max(0, percent / 100);
    Bn01 = imnoise(B01, 'gaussian', 0, sigma^2);
    Bn = Bn01 * 255;
end

function e = position_error(fun, A, B, ref)
    % 中文：调用方法并计算与基准位置的欧氏距离；俄语：Ошибка позиции.
    R = fun(A, B);
    [Rmax, idx] = max(R(:));
    if ~isfinite(Rmax) || Rmax <= 0
        e = inf;
        return;
    end
    [y, x] = ind2sub(size(R), idx);
    e = hypot(y - ref(1), x - ref(2));
end

function v = first_exceed(params, errs, thr)
    % 中文：首次超过阈值的参数；俄语：Первое превышение порога.
    idx = find(errs > thr, 1, 'first');
    if isempty(idx), v = NaN; else, v = params(idx); end
end

function v = first_exceed_abs(params, errs, thr)
    % 中文：按绝对值首次超过阈值；俄语：Первое превышение по модулю.
    idx = find(abs(errs) > thr, 1, 'first');
    if isempty(idx), v = NaN; else, v = params(idx); end
end