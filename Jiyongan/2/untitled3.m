% Найти пятиугольную деталь и деталь с четырьмя отверстиями.
% Пятиугольник закрашивается красным, деталь с отверстиями — зелёным.
clear; close all; clc;

inputFile = 'detali_zadanie2.png';
outputFile = 'detali_zadanie2_result.png';
A = imread(inputFile);
if ndims(A) == 3
    gray = rgb2gray(A);
else
    gray = A;
end

% Получение очищенной бинарной маски деталей.
B = ~im2bwCompat(gray, 0.5);
B = medfilt2(B, [3 3]);
B = imopen(B, ones(3, 3));
B = imclose(B, ones(3, 3));
B = bwareaopen(B, 200, 8);

[L, numberOfObjects] = bwlabel(B, 8);
S = regionprops(L, 'Area', 'EulerNumber');
holes = 1 - [S.EulerNumber];
fourHole = find(holes == 4);

% После упрощения контура у пятиугольника может получиться 5--7
% вершин из-за дискретизации изображения. Выбираем крупнейший такой
% объект, исключая уже найденную деталь с отверстиями.
pentagon = [];
bestArea = -Inf;
for k = 1:numberOfObjects
    if ismember(k, fourHole)
        continue;
    end
    boundary = bwboundaries(L == k, 'noholes');
    if isempty(boundary)
        continue;
    end
    polygon = reducepoly(boundary{1}, 0.02);
    vertexCount = size(polygon, 1);
    if vertexCount >= 5 && vertexCount <= 7 && S(k).Area > bestArea
        pentagon = k;
        bestArea = S(k).Area;
    end
end

% Закрашиваем только требуемые детали.
if ndims(A) == 2
    result = repmat(A, 1, 1, 3);
else
    result = A;
end
for k = fourHole(:)'
    result = paintMask(result, L == k, [0 255 0]);
end
if ~isempty(pentagon)
    result = paintMask(result, L == pentagon, [255 0 0]);
end

imshow(result);
title('Красный: пятиугольник; зелёный: деталь с 4 отверстиями');
imwrite(result, outputFile);

function B = im2bwCompat(A, level)
    if exist('imbinarize', 'file') == 2
        B = imbinarize(A, level);
    else
        B = im2bw(A, level);
    end
    B = logical(B);
end

function out = paintMask(rgb, mask, color)
    out = rgb;
    for c = 1:3
        channel = out(:, :, c);
        channel(mask) = uint8(color(c));
        out(:, :, c) = channel;
    end
end
