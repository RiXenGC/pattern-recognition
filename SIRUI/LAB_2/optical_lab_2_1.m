%% 图像识别 实验2：独立实验1 2026 wsr

% Student ID = 2  →  show grain number 2*5 = 10



clear; close all; clc;



%% 1. Load image

A = imread('rice.png');

figure, imshow(A), title('Original image');



%% 2. Local binarization (upper + lower parts)

A1 = A(1:180, :);

A2 = A(181:end, :);



B1 = im2bw(A1, graythresh(A1));

B2 = im2bw(A2, graythresh(A2));



B = zeros(size(A));

B(1:180, :)   = B1;

B(181:end, :) = B2;



figure, imshow(B), title('binarization');



%% 3. Morphological filtering

se = strel('disk', 2);

B = imopen(B, se);          

B = imclose(B, se);        

B = bwareaopen(B, 30);    



figure, imshow(B), title('After filtering');



%% Labeling and counting

[L, num] = bwlabel(B);

fprintf('Total number of grains: %d\n', num);



figure, imshow(label2rgb(L, 'jet', 'k', 'shuffle'));

title(['Labeled grains (total = ', num2str(num), ')']);



%% Show grain number 10 (ID * 5)

target = 2 * 5;             % = 10



grain = (L == target);

figure, imshow(grain);

title(['Grain #', num2str(target)]);



%% Find possibly touching grains (large area)

stats = regionprops(L, 'Area', 'BoundingBox', 'Centroid');

areas = [stats.Area];

th = mean(areas) + 1.5 * std(areas);



large = find(areas > th);

fprintf('Possible touching grains:\n');



figure, imshow(B); hold on;

for k = 1:length(large)

    idx = large(k);

    rectangle('Position', stats(idx).BoundingBox, 'EdgeColor', 'r', 'LineWidth', 2);

    c = stats(idx).Centroid;

    text(c(1), c(2), num2str(idx), 'Color', 'y', 'FontWeight', 'bold');

    fprintf('  #%d  area = %.0f\n', idx, areas(idx));

end

hold off;

title('Red boxes: possible touching grains');