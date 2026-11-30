%% ================= 任务二：几何特征识别 (五边形与四孔) =================
clear; close all; clc;

filename = 'my_shapes.png'; 

% ============ 如果没有文件，自动生成测试图片 ============
if ~isfile(filename)
    disp('未找到 my_shapes.png，正在自动生成测试图片...');
    auto_img = uint8(255 * ones(400, 400, 3));
    
    % 1. 画一个正五边形 (黑色)
    t = linspace(pi/2, 2*pi+pi/2, 6);
    x_pent = 100 + 60 * cos(t); 
    y_pent = 100 + 60 * sin(t);
    mask_pent = poly2mask(x_pent, y_pent, 400, 400);
    for c = 1:3
        ch = auto_img(:,:,c); ch(mask_pent) = 0; auto_img(:,:,c) = ch;
    end
    
    % 2. 画一个黑色矩形
    rect_mask = zeros(400, 400);
    rect_mask(50:180, 220:350) = 1; 
    for c = 1:3
        ch = auto_img(:,:,c); ch(rect_mask==1) = 0; auto_img(:,:,c) = ch;
    end
    
    % 3. 在矩形上挖四个白色的孔洞
    [X, Y] = meshgrid(1:400, 1:400);
    centers = [250, 80; 320, 80; 250, 150; 320, 150]; 
    for i = 1:4
        hole_mask = (X - centers(i,1)).^2 + (Y - centers(i,2)).^2 <= 12^2;
        hole_mask = hole_mask & rect_mask; 
        for c = 1:3
            ch = auto_img(:,:,c); ch(hole_mask) = 255; auto_img(:,:,c) = ch;
        end
    end
    imwrite(auto_img, filename);
end
% =================================================================

% 1. 加载图像
A = imread(filename);
if size(A, 3) == 3
    A = rgb2gray(A);
end
figure, imshow(A), title('原始图像');

% 2. 二值化与预处理
B = im2bw(A, graythresh(A));
B = imcomplement(B); 

se = strel('disk', 2);
B = imopen(B, se);
B = imclose(B, se);
B = bwareaopen(B, 100); 
figure, imshow(B), title('二值化及形态学滤波后');

% 3. 标记对象并提取特征
[L, num] = bwlabel(B);
stats = regionprops(L, 'EulerNumber', 'Area', 'Centroid');
fprintf('共找到 %d 个对象。\n', num);

%% 4. 寻找含有四个孔的对象 (EulerNumber == -3)
hole_idx = [];
for k = 1:num
    if stats(k).EulerNumber == -3
        hole_idx = k;
        break;
    end
end

%% 5. 寻找五边形 (使用改进后的质心轮廓法)
fprintf('\n计算各对象的质心轮廓波峰数量：\n');
peak_counts = zeros(1, num);

for k = 1:num
    obj = (L == k);
    R = CentProf(obj); % 调用修复后的自定义函数
    
    % 平滑轮廓曲线
    try
        R_smooth = smooth(R, 15); 
    catch
        R_smooth = movmean(R, 15);
    end
    R_smooth = movmean(R_smooth, 11); % 二次平滑
    
    % 统计波峰 (大于1.05倍均值)
    peaks = 0;
    for i = 2:359
        if R_smooth(i) > R_smooth(i-1) && R_smooth(i) >= R_smooth(i+1) && R_smooth(i) > 1.05
            peaks = peaks + 1;
        end
    end
    % 处理首尾相连的波峰
    if R_smooth(1) > R_smooth(360) && R_smooth(1) > R_smooth(2) && R_smooth(1) > 1.05
        peaks = peaks + 1;
    elseif R_smooth(360) > R_smooth(359) && R_smooth(360) > R_smooth(1) && R_smooth(360) > 1.05
        peaks = peaks + 1;
    end
    
    peak_counts(k) = peaks;
    fprintf('  对象 #%d : 波峰数量 = %d (Euler数 = %d)\n', k, peaks, stats(k).EulerNumber);
end

% 选出波峰数量最接近5的对象作为五边形 
pentagon_idx = [];
best_diff = 99;
for k = 1:num
    if k == hole_idx, continue; end
    diff_val = abs(peak_counts(k) - 5);
    if diff_val < best_diff
        best_diff = diff_val;
        pentagon_idx = k;
    end
end

%% 6. 涂色显示结果 (五边形=红色，四孔=绿色)
Result = repmat(uint8(B)*60, [1 1 3]); 

% 涂抹红色
if ~isempty(pentagon_idx)
    mask = (L == pentagon_idx);
    Result(:,:,1) = Result(:,:,1) + uint8(mask)*195; 
    Result(:,:,2) = Result(:,:,2) .* uint8(~mask);   
    Result(:,:,3) = Result(:,:,3) .* uint8(~mask);   
    fprintf('\n✔ 识别：正五边形是对象 #%d\n', pentagon_idx);
end

% 涂抹绿色
if ~isempty(hole_idx)
    mask = (L == hole_idx);
    Result(:,:,2) = Result(:,:,2) + uint8(mask)*195; 
    Result(:,:,1) = Result(:,:,1) .* uint8(~mask);   
    Result(:,:,3) = Result(:,:,3) .* uint8(~mask);   
    fprintf('✔ 识别：四孔形状是对象 #%d\n', hole_idx);
end

figure, imshow(Result);
title('最终结果：五边形=红色, 四孔形状=绿色');


%% ================= 修复后的中心质轮廓函数 =================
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
    
    % ★ 修复越界 Bug：当 fi = 180 时，原代码会得到 361 导致报错
    f = mod(floor(fi) + 180, 360) + 1; 
    
    n = length(x);
    R = zeros(360, 1);
    for i = 1:n
        R(f(i)) = max(R(f(i)), ro(i));
    end
    
    % ★ 修复平滑时产生假波峰的 Bug：填充没有覆盖到的角度（0值）
    idx = find(R > 0);
    if ~isempty(idx) && length(idx) < 360
        R = interp1(idx, R(idx), 1:360, 'linear', 'extrap')';
        R(R < 0) = 0; 
    end
    
    R = R ./ mean(R);
end