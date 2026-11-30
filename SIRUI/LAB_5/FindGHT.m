function H = FindGHT(A, B)
% FindGHT - 基础广义霍夫变换（无梯度方向约束）
% A - 地图图像
% B - 帧图像
% H - 搜索空间（accumulator）

[h, w] = size(A);
H = zeros(h, w);

% 提取边缘
Ca = edge(A, 'Sobel');
Cb = edge(B, 'Sobel');

% 获取边缘点坐标
[y,  x]  = find(Ca == 1);
[y1, x1] = find(Cb == 1);

n  = length(x);
n1 = length(x1);

% 双重循环投票
for i = 1:n
    for j = 1:n1
        dx = x(i) - x1(j);
        dy = y(i) - y1(j);
        if dx >= 1 && dy >= 1 && dx <= w && dy <= h
            H(dy, dx) = H(dy, dx) + 1;
        end
    end
end
end