% Номер по журналу: 10, поэтому требуется показать зерно 10*5 = 50.
clear; close all; clc;

studentNumber = 10;
targetNumber = 5 * studentNumber;

% Загрузка изображения риса.
A = imread('rice.png');
if ndims(A) == 3
    A = rgb2gray(A);
end

% Бинаризация верхней и нижней частей изображения с разными порогами:
% это компенсирует неравномерное освещение снимка.
splitRow = round(size(A, 1) / 2);
B = false(size(A));
B(1:splitRow, :) = im2bwCompat(A(1:splitRow, :), ...
    graythresh(A(1:splitRow, :)));
B(splitRow + 1:end, :) = im2bwCompat(A(splitRow + 1:end, :), ...
    graythresh(A(splitRow + 1:end, :)));

% Оставляем рис белым, если порог дал обратную полярность.
if nnz(B) > 0 && nnz(B) < numel(B) && ...
        mean(double(A(B))) < mean(double(A(~B)))
    B = ~B;
end

% Фильтрация бинарного изображения.
B = medfilt2(B, [3 3]);
B = imopen(B, ones(3, 3));
B = imclose(B, ones(3, 3));
B = bwareaopen(B, 20, 8);

% Разметка объектов и подсчёт зёрен.
[L, numberOfGrains] = bwlabel(B, 8);
fprintf('Количество зёрен риса: %d\n', numberOfGrains);

% Вывод только требуемого зерна.
if targetNumber <= numberOfGrains
    figure('Name', sprintf('Зерно №%d', targetNumber));
    imshow(L == targetNumber);
    title(sprintf('Зерно №%d', targetNumber));
else
    warning('Зерно №%d отсутствует: найдено только %d объектов.', ...
        targetNumber, numberOfGrains);
end

% Склеенные зёрна определяем по аномально большой площади.
props = regionprops(L, 'Area');
if isempty(props)
    warning('После фильтрации объекты риса не найдены.');
else
    areas = [props.Area];
    typicalArea = median(areas);
    joinedLabels = find(areas > 1.7 * typicalArea);

    if isempty(joinedLabels)
        fprintf('Склеенные зёрна не найдены.\n');
    else
        fprintf('Количество склеенных объектов: %d\n', numel(joinedLabels));

        % Показываем только объекты, подлежащие разделению.
        figure('Name', 'Склеенные зёрна');
        imshow(ismember(L, joinedLabels));
        title('Склеенные зёрна, подлежащие разделению');

        % Разделение соприкасающихся зёрен водоразделом.
        distance = -bwdist(~B);
        distance(~B) = -Inf;
        markers = imextendedmin(-distance, 2);
        watershedLabels = watershed(imimposemin(distance, markers | ~B));
        separated = B;
        separated(watershedLabels == 0) = false;
        separated = bwareaopen(separated, 20, 8);

        figure('Name', 'Разделённые зёрна');
        imshow(separated);
        title('Результат разделения склеенных зёрен');
    end
end

function B = im2bwCompat(A, level)
    if exist('imbinarize', 'file') == 2
        B = imbinarize(A, level);
    else
        B = im2bw(A, level);
    end
    B = logical(B);
end
