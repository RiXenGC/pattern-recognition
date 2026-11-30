%% 图像识别 实验2：lab2.2 2026 wsr

clear; close all; clc;

%% Load image from Desktop
filename = 'lab_bin_2020.png';          
imgPath  = fullfile(getenv('USERPROFILE'), 'Desktop', filename);
A = imread(imgPath);

figure, imshow(A), title('Original image');

%%  Convert to binary
if size(A, 3) == 3
    A = rgb2gray(A);
end

B = im2bw(A, graythresh(A));
B = imcomplement(B);

se = strel('disk', 2);
B = imopen(B, se);
B = imclose(B, se);
B = bwareaopen(B, 100);

figure, imshow(B), title('Binary image');

%%  Label objects
[L, num] = bwlabel(B);
stats = regionprops(L, 'EulerNumber', 'Area', 'Centroid');

fprintf('Found %d objects\n', num);

%% Find object with 4 holes (EulerNumber = -3)
hole_idx = [];
for k = 1:num
    if stats(k).EulerNumber == -3
        hole_idx = k;
        break;
    end
end

%% Find pentagon with smoothed centroidal profile
fprintf('\nSmoothed peak counts:\n');
peak_counts = zeros(1, num);

for k = 1:num
    obj = (L == k);
    R = CentProf(obj);
    
    % Smooth the profile to remove noise
    R = smooth(R, 21);        
    
    % Count strong peaks
    peaks = 0;
    for i = 3:length(R)-2
        if R(i) > R(i-1) && R(i) > R(i+1) && ...
           R(i) > R(i-2) && R(i) > R(i+2) && R(i) > 1.08
            peaks = peaks + 1;
        end
    end
    peak_counts(k) = peaks;
    
    fprintf('  Object #%d : %d peaks   (Euler = %d)\n', ...
            k, peaks, stats(k).EulerNumber);
end

% Select the object whose peak count is closest to 5
pentagon_idx = [];
best_diff = 99;
for k = 1:num
    if k == hole_idx, continue; end
    diff = abs(peak_counts(k) - 5);
    if diff < best_diff
        best_diff = diff;
        pentagon_idx = k;
    end
end

%% 6. Paint result
Result = repmat(uint8(B)*60, [1 1 3]);

% RED = pentagon
if ~isempty(pentagon_idx)
    mask = (L == pentagon_idx);
    Result(:,:,1) = Result(:,:,1) + uint8(mask)*195;
    Result(:,:,2) = Result(:,:,2) .* uint8(~mask);
    Result(:,:,3) = Result(:,:,3) .* uint8(~mask);
    fprintf('\nPentagon selected: object #%d  (%d peaks)\n', ...
            pentagon_idx, peak_counts(pentagon_idx));
else
    warning('Pentagon not found');
end

% GREEN = 4 holes
if ~isempty(hole_idx)
    mask = (L == hole_idx);
    Result(:,:,2) = Result(:,:,2) + uint8(mask)*195;
    Result(:,:,1) = Result(:,:,1) .* uint8(~mask);
    Result(:,:,3) = Result(:,:,3) .* uint8(~mask);
    fprintf('Object with 4 holes: object #%d\n', hole_idx);
else
    warning('Object with 4 holes not found');
end

figure, imshow(Result);
title('Result: Pentagon = RED,  4 holes = GREEN');

figure, imshow(label2rgb(L, 'jet', 'k', 'shuffle'));
title('All labeled objects');


%% Function from Lab Appendix 5
function R = CentProf(B)
E = bwperim(B);

[y, x] = find(B == 1);
xc = mean(x);
yc = mean(y);

[y, x] = find(E == 1);
dx = x - xc;
dy = y - yc;

ro = sqrt(dx.^2 + dy.^2);
fi = atan2d(dy, dx);
f  = floor(fi) + 180 + 1;

n = length(x);
R = zeros(360, 1);

for i = 1:n
    R(f(i)) = max(R(f(i)), ro(i));
end

R = R ./ mean(R);
end