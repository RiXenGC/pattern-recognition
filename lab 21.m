%% ================= 任务一：大米图像分析 =================
clear; close all; clc;

% 1. 加载图像
A = imread('rice.png');
figure, imshow(A), title('1. 原始图像 (rice.png)');

% 2. 局部二值化 (根据 PDF 第 4 页的方法)
A1 = A(1:180, :);       % 上半部分
A2 = A(181:end, :);     % 下半部分
L1 = graythresh(A1);    % 上半部分阈值
L2 = graythresh(A2);    % 下半部分阈值
B1 = im2bw(A1, L1);     % 上半部分二值化
B2 = im2bw(A2, L2);     % 下半部分二值化

% 拼接结果
B = zeros(size(A));     
B(1:180, :) = B1;       
B(181:end, :) = B2;     
figure, imshow(B), title('2. 局部二值化结果');

% 3. 滤波去噪 (形态学操作)
se = strel('disk', 2);  % 结构元素
B_filtered = imopen(B, se);  % 开运算去除孤立噪点
B_filtered = imclose(B_filtered, se); % 闭运算填补内部空洞
B_filtered = bwareaopen(B_filtered, 50); % 去除面积小于50的极小噪点
figure, imshow(B_filtered), title('3. 滤波后结果');

% 4. 标记对象
[L, num] = bwlabel(B_filtered);
fprintf('统计结果：图像中总共有 %d 粒大米。\n', num);

% 5. 显示特定编号的大米 (例如：学号 * 7)
student_id = 7; % ★★★ 请将此处的数字修改为您的实际学号 ★★★
target_num = student_id * 5; 

if target_num <= num
    figure, imshow(L == target_num), title(['学号*5 = ', num2str(target_num), ' 号大米']);
    fprintf('已显示第 %d 号大米的图像。\n', target_num);
else
    fprintf('警告：目标编号 %d 超过了大米总数 %d，请修改学号。\n', target_num, num);
end

% 6. 查找粘连在一起的大米 (面积异常大的对象)
stats = regionprops(L, 'Area');
areas = [stats.Area];
mean_area = mean(areas); % 平均面积
% 认为面积大于平均值 1.5 倍的是粘连大米
stuck_idx = find(areas > 1.5 * mean_area); 
stuck_mask = ismember(L, stuck_idx);

figure, imshow(stuck_mask), title('4. 粘连在一起的大米（需进一步分割）');
fprintf('检测到 %d 个疑似粘连的大米目标。\n', length(stuck_idx));