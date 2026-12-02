%% Часть 1. Бинаризация, фильтрация, разметка (第1部分：二值化、滤波与标记)
clear; clc; close all;

% =========================================================================
journal_num = 5; 
% =========================================================================

% 1. Загрузка исходного изображения (加载原始米粒图像)
A = imread('rice.png');
figure('Name', 'Часть 1: Анализ риса', 'Position', [100, 100, 1000, 600]);
subplot(2, 3, 1);
imshow(A);
title('Исходное изображение'); % 原始图像

% 2. Локальная бинаризация по двум частям (分上下两部分进行局部二值化)
A1 = A(1:180, :);       % Верхняя часть (上半部分)
A2 = A(181:end, :);     % Нижняя часть (下半部分)

L1 = graythresh(A1);    % Порог Отсу для верхней части (上半部分 Otsu 阈值)
L2 = graythresh(A2);    % Порог Отсу для нижней части (下半部分 Otsu 阈值)

B1 = im2bw(A1, L1);     % Бинаризация верхней части (上半部分二值化)
B2 = im2bw(A2, L2);     % Бинаризация нижней части (下半部分二值化)

B = zeros(size(A));     % Матрица результата (创建结果矩阵)
B(1:180, :) = B1;       % Копируем верхнюю часть (复制上半部分)
B(181:end, :) = B2;     % Копируем нижнюю часть (复制下半部分)
B = logical(B);

subplot(2, 3, 2);
imshow(B);
title('Локальная бинаризация'); % 局部二值化结果

% 3. Морфологическая фильтрация помех (形态学滤波去除噪点与微小干扰)
B_filt = medfilt2(B);               % Медианный фильтр (中值滤波去孤立噪点)
se = ones(3, 3);                    % Структурный элемент 3x3 (3x3结构元素)
B_filt = imopen(B_filt, se);        % Размыкание (开运算平滑边界并断开细微毛刺)
B_filt = imclose(B_filt, se);       % Замыкание (闭运算填充内部微小孔洞)
B_filt = bwareaopen(B_filt, 15);    % Удаление мелкого шума < 15 пикселей (去除面积小于15像素的残余噪点)

subplot(2, 3, 3);
imshow(B_filt);
title('После фильтрации'); % 滤波后图像

% 4. Разметка объектов и подсчет количества зерен (连通域标记并统计米粒总数)
[D, num_grains] = bwlabel(B_filt);  % D - матрица разметки, num_grains - общее число объектов
fprintf('Общее количество объектов (зёрен риса): %d\n', num_grains); % 输出米粒总数

subplot(2, 3, 4);
imshow(D, []);
colormap(gca, jet);
title(['Разметка (Всего объектов: ', num2str(num_grains), ')']); % 连通域标记图

% 5. Вывод зерна с номером = (номер по журналу * 5) (显示序号*5对应的特定米粒)
target_idx = journal_num * 5;
Grain_target = zeros(size(D));
if target_idx <= num_grains
    Grain_target(find(D == target_idx)) = 1; % Копируем точки нужного зерна (提取目标米粒)
else
    warning('Номер зерна (%d) превышает общее число объектов (%d)! Показано последнее зерно.', target_idx, num_grains);
    target_idx = num_grains;
    Grain_target(find(D == target_idx)) = 1;
end

subplot(2, 3, 5);
imshow(Grain_target);
title(['Зерно № ', num2str(target_idx), ' (', num2str(journal_num), ' \times 5)']);

% 6. Поиск склеившихся зёрен риса (查找粘连在一起的米粒对象)
% Вычисляем площадь каждого объекта в пикселях (计算每个连通域对象的像素面积)
areas = zeros(num_grains, 1);
for i = 1:num_grains
    areas(i) = length(find(D == i));
end

% Одиночное зерно имеет среднюю площадь около медианы всех площадей.
% Склеившиеся зерна имеют площадь примерно в 1.5 раза больше медианной.
% (单颗米粒面积接近中位数，粘连米粒的面积通常大于中位面积的 1.5 倍)
median_area = median(areas);
area_threshold = 1.5 * median_area; 

Touching_grains = zeros(size(D));
touching_ids = find(areas > area_threshold); % Индексы склеившихся зёрен (粘连米粒的编号)

for k = 1:length(touching_ids)
    Touching_grains(find(D == touching_ids(k))) = 1;
end

fprintf('Медианная площадь одного зерна: %.1f пикс.\n', median_area);
fprintf('Найдено склеившихся объектов: %d (номера: %s)\n', ...
    length(touching_ids), num2str(touching_ids'));

subplot(2, 3, 6);
imshow(Touching_grains);
title(['Склеившиеся зёрна (Найдено: ', num2str(length(touching_ids)), ')']);