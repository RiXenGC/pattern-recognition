function H = FindGHT2(A, B)
% FindGHT2 - 利用梯度方向加速的广义霍夫变换
% A - 地图
% B - 帧
% 对帧边缘点按梯度方向快速排序 + 书签加速

[h, w] = size(A);
H = zeros(h, w);

% 边缘
Ca = edge(A, 'Sobel');
Cb = edge(B, 'Sobel');

% 梯度方向（只需要相位）
[~, gammaA] = imgradient(A, 'Sobel');
[~, gammaB] = imgradient(B, 'Sobel');

% 边缘点列表
[y,  x]  = find(Ca == 1);
[y1, x1] = find(Cb == 1);
n  = length(x);
n1 = length(x1);

% 提取各点的梯度方向
ga = zeros(n, 1);
for i = 1:n
    ga(i) = gammaA(y(i), x(i));
end

gb = zeros(n1, 1);
for i = 1:n1
    gb(i) = gammaB(y1(i), x1(i));
end

% ========== 快速排序（嵌套函数，按 gb 排序，同时交换 x1,y1） ==========
    function QSort(a, b)
        L = a; R = b;
        m = gb(round((a + b) / 2));
        while L <= R
            while gb(L) < m, L = L + 1; end
            while gb(R) > m, R = R - 1; end
            if L <= R
                % 交换 gb
                tmp = gb(L); gb(L) = gb(R); gb(R) = tmp;
                % 交换 x1
                tmp = x1(L); x1(L) = x1(R); x1(R) = tmp;
                % 交换 y1
                tmp = y1(L); y1(L) = y1(R); y1(R) = tmp;
                L = L + 1;
                R = R - 1;
            end
        end
        if a < R, QSort(a, R); end
        if L < b, QSort(L, b); end
    end

if n1 > 1
    QSort(1, n1);
end

% ========== 建立书签（每 1° 一个） ==========
N = 360;
Q = zeros(N + 1, 1);
Q(1) = 1;

for i = 2:N+1
    Q(i) = Q(i-1);
    q = (i - 1) - 180;          % 对应角度 -179 ~ 180
    for j = Q(i-1):n1
        if gb(j) > q
            Q(i) = j;
            break;
        end
    end
end
Q(N+1) = n1 + 1;                % 终止书签

% ========== 投票（只在 ±5° 范围内） ==========
eps = 5;                        % 容差（度）
for i = 1:n
    f = ga(i);
    q = round(f + 181);         % 映射到书签索引 1~360
    q = max(1, min(360, q));
    
    q1 = q - eps;  if q1 < 1,   q1 = 1;   end
    q2 = q + eps;  if q2 > 360, q2 = 360; end
    
    for j = Q(q1):Q(q2)-1
        dx = x(i) - x1(j);
        dy = y(i) - y1(j);
        if dx >= 1 && dy >= 1 && dx <= w && dy <= h
            H(dy, dx) = H(dy, dx) + 1;
        end
    end
end
end