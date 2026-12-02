%% Часть 2. Характеристики бинарных объектов (第2部分：二值对象特征识别与着色)
clear; clc; close all;

img_filename = 'my_details.bmp';

% =========================================================================
% Если файл не существует, автоматически создаем тестовое изображение
% (如果本地没有 mspaint 绘制的图像，自动生成一张包含正五边形、四孔零件和其他干扰零件的图像)
% =========================================================================
if ~exist(img_filename, 'file')
    fprintf('Файл "%s" не найден. Генерируется тестовое изображение...\n', img_filename);
    H = 500; W = 800;
    Canvas = ones(H, W); % Белый фон (1 - белый фон, 0 - черные детали, как в mspaint)
    [XX, YY] = meshgrid(1:W, 1:H);
    
    % 1) Правильный пятиугольник (正五边形 - 左上)
    cx1 = 180; cy1 = 150; r1 = 90;
    theta = (0:4) * 2 * pi / 5 - pi/2;
    vx = cx1 + r1 * cos(theta);
    vy = cy1 + r1 * sin(theta);
    mask_pent = poly2mask(vx, vy, H, W);
    Canvas(mask_pent) = 0;
    
    % 2) Деталь с 4 отверстиями (带4个孔洞的矩形零件 - 右侧)
    Canvas(80:420, 480:720) = 0; % Основной прямоугольник (矩形主体)
    holes_centers = [550, 160; 650, 160; 550, 340; 650, 340]; % Центры 4 отверстий (4个孔的圆心)
    for k = 1:4
        hole_mask = (XX - holes_centers(k,1)).^2 + (YY - holes_centers(k,2)).^2 <= 28^2;
        Canvas(hole_mask) = 1; % Белые отверстия внутри детали (将孔洞置为白色背景)
    end
    
    % 3) Дополнительная деталь с 1 отверстием (带1个孔的干扰矩形零件 - 左下)
    Canvas(300:450, 80:260) = 0;
    hole1_mask = (XX - 170).^2 + (YY - 375).^2 <= 30^2;
    Canvas(hole1_mask) = 1;
    
    % 4) Круглая деталь без отверстий (无孔圆形干扰零件 - 中下)
    circle_mask = (XX - 370).^2 + (YY - 360).^2 <= 65^2;
    Canvas(circle_mask) = 0;
    
    % Сохраняем как RGB BMP (как это делает mspaint) (保存为三通道BMP图像，模拟mspaint输出)
    Canvas_RGB = uint8(cat(3, Canvas, Canvas, Canvas) * 255);
    imwrite(Canvas_RGB, img_filename);
end

% =========================================================================
% Основной алгоритм обработки и распознавания (核心图像处理与识别算法)
% =========================================================================

% 1. Загрузка и предварительная обработка изображения (加载图像并预处理)
A_orig = imread(img_filename);
if size(A_orig, 3) == 3
    A = rgb2gray(A_orig);       % Переход к серому изображению (转为灰度图)
else
    A = A_orig;
end

A = medfilt2(A);                % Фильтрация шума (中值滤波)
B = im2bw(A, 0.5);              % Бинаризация (二值化)
B = imcomplement(B);            % Инверсия: объекты = 1, фон = 0 (反色：使零件为1，背景为0)

% Морфологическая очистка от мелких помех (形态学滤波清除微小噪点)
se = ones(3, 3);
B = imopen(B, se);
B = imclose(B, se);
B = bwareaopen(B, 200);

% 2. Разметка деталей (对所有零件进行连通域标记)
[D, num_parts] = bwlabel(B);
fprintf('Найдено деталей на изображении: %d\n', num_parts);

pentagon_id = 0;
four_holes_id = 0;

figure('Name', 'Центроидальные профили деталей', 'Position', [100, 100, 950, 400]);

for i = 1:num_parts
    % Выделяем текущую деталь в отдельную матрицу Di (将第 i 个零件单独提取到矩阵 Di 中)
    Di = zeros(size(D));
    Di(find(D == i)) = 1;
    Di = logical(Di);
    
    % ---------------------------------------------------------------------
    % А. Подсчет количества отверстий внутри детали (A. 统计零件内部的孔洞数量)
    % ---------------------------------------------------------------------
    % Инвертируем матрицу детали: фон и отверстия становятся 1, сама деталь = 0
    % (对单个零件图取反：外部背景和内部孔洞变为1，零件本体变为0)
    Di_inv = imcomplement(Di);
    [L_bg, num_bg] = bwlabel(Di_inv);
    % Внешний фон всегда представляет собой 1 связную область, 
    % поэтому число отверстий = (общее число областей фона - 1)
    % (外部背景占1个连通域，因此零件内部孔洞数量 = 连通域总数 - 1)
    num_holes = num_bg - 1;
    
    if num_holes == 4
        four_holes_id = i;
    end
    
    % ---------------------------------------------------------------------
    % Б. Анализ формы по центроидальному профилю (B. 利用质心轮廓识别正五边形)
    % ---------------------------------------------------------------------
    R = CentProf(Di); % Вычисляем нормированный центроидальный профиль (计算归一化质心轮廓)
    
    % Сглаживаем профиль скользящим средним для устранения ступенчатости пикселей
    % (对轮廓进行周期平滑滤波，消除像素网格带来的锯齿毛刺)
    R_pad = [R(end-9:end); R; R(1:10)];
    R_smooth = conv(R_pad, ones(11,1)/11, 'same');
    R_smooth = R_smooth(11:end-10);
    
    % Находим локальные максимумы (вершины многоугольника) на круговом профиле
    % (在360度环形轮廓上寻找局部极大值点，即多边形的顶点波峰)
    peaks_angle = [];
    peaks_val = [];
    win = 18; % Окно поиска локального максимума +/- 18 градусов (局部极值搜索窗口)
    for ang = 1:360
        idx_win = mod((ang - win : ang + win) - 1, 360) + 1;
        if R_smooth(ang) == max(R_smooth(idx_win)) && R_smooth(ang) > 1.04
            % Вычисляем циклическое угловое расстояние до всех уже найденных вершин
            % (计算当前角度与所有已找到波峰之间的环状角度距离，并用 min 简化为标量)
            ang_dist = min(abs(ang - peaks_angle), 360 - abs(ang - peaks_angle));
            if isempty(peaks_angle) || min(ang_dist) > win
                peaks_angle(end+1) = ang;
                peaks_val(end+1) = R_smooth(ang);
            end
        end
    end
    
    num_peaks = length(peaks_angle);
    
    % У правильного пятиугольника ровно 5 вершин (без отверстий), 
    % а угловое расстояние между соседними вершинами близко к 360/5 = 72 градусам
    % (正五边形无孔、恰好有5个波峰，且相邻波峰角度间距接近 72 度)
    if num_holes == 0 && num_peaks == 5
        angles_sorted = sort(peaks_angle);
        angle_diffs = diff([angles_sorted, angles_sorted(1) + 360]);
        if max(abs(angle_diffs - 72)) < 15 && std(peaks_val) < 0.05
            pentagon_id = i;
        end
    end
    
    % Отображаем профиль каждой детали (绘制每个零件的归一化质心轮廓图)
    subplot(1, num_parts, i);
    plot(1:360, R, 'Color', [0.7 0.7 0.7]); hold on;
    plot(1:360, R_smooth, 'b', 'LineWidth', 1.5);
    if ~isempty(peaks_angle)
        plot(peaks_angle, peaks_val, 'ro', 'MarkerFaceColor', 'r');
    end
    xlim([0 360]); ylim([0.7 1.3]); grid on;
    title(sprintf('Деталь %d\nОтверстий: %d, Пиков: %d', i, num_holes, num_peaks));
    xlabel('\phi (град.)'); ylabel('R(\phi)');
    
    fprintf('Деталь №%d: отверстий = %d, вершин профиля = %d\n', i, num_holes, num_peaks);
end

% 3. Закрашивание найденных деталей (对识别出的目标零件进行着色：五边形涂红，四孔零件涂绿)
Red_ch   = uint8(imcomplement(B) * 255);
Green_ch = uint8(imcomplement(B) * 255);
Blue_ch  = uint8(imcomplement(B) * 255);

% Закрашиваем пятиугольную деталь КРАСНЫМ цветом (255, 0, 0) (将正五边形零件涂成红色)
if pentagon_id > 0
    idx_pent = find(D == pentagon_id);
    Red_ch(idx_pent)   = 255;
    Green_ch(idx_pent) = 0;
    Blue_ch(idx_pent)  = 0;
    fprintf('-> Пятиугольная деталь найдена (Деталь №%d) и закрашена КРАСНЫМ.\n', pentagon_id);
else
    warning('Пятиугольная деталь не обнаружена!');
end

% Закрашиваем деталь с четырьмя отверстиями ЗЕЛЕНЫМ цветом (0, 255, 0) (将四孔零件涂成绿色)
if four_holes_id > 0
    idx_4holes = find(D == four_holes_id);
    Red_ch(idx_4holes)   = 0;
    Green_ch(idx_4holes) = 255;
    Blue_ch(idx_4holes)  = 0;
    fprintf('-> Деталь с 4 отверстиями найдена (Деталь №%d) и закрашена ЗЕЛЕНЫМ.\n', four_holes_id);
else
    warning('Деталь с 4 отверстиями не обнаружена!');
end

% Собираем итоговое цветное изображение (合成最终的 RGB 彩色结果图像)
Result_RGB = cat(3, Red_ch, Green_ch, Blue_ch);

% 4. Вывод результатов на экран (显示原图、标记图与最终着色结果图)
figure('Name', 'Часть 2: Распознавание и закрашивание деталей', 'Position', [150, 150, 1000, 400]);
subplot(1, 3, 1);
imshow(A_orig);
title('Исходное изображение'); % 原始图像

subplot(1, 3, 2);
imshow(D, []);
colormap(gca, jet);
title('Разметка деталей'); % 连通域标记图

subplot(1, 3, 3);
imshow(Result_RGB);
title('Результат распознавания'); % 识别与着色结果