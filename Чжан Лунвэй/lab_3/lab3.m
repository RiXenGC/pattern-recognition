% =========================================================================
% 终极双语版：自动生成图像 + 完整实验代码 + 测速
% 无需任何外部文件，直接运行即可
% =========================================================================
clear; close all; clc;

%% --- 自动生成五边形图像 (Автогенерация изображения) ---
filename = 'pentagon.bmp';
if ~isfile(filename)
    disp('未找到 pentagon.bmp，正在自动生成... (Файл не найден, генерация...)');
    % 创建一个 500x500 的白色背景图像
    img = 255 * ones(500, 500, 'uint8'); 
    % 定义五边形的顶点坐标
    x = [250, 450, 380, 120, 50];
    y = [50, 200, 450, 450, 200];
    % 创建掩码并填充为黑色
    mask = poly2mask(x, y, 500, 500);
    img(mask) = 0; 
    % 保存图像
    imwrite(img, filename);
    disp('图像 pentagon.bmp 生成完毕！ (Изображение сгенерировано!)');
end

%% ==========================================
% Часть 1: Поиск границ (第一部分：边缘检测)
% ==========================================
fprintf('\n--- Запуск Части 1 (开始第一部分) ---\n');
A = imread(filename); 
[h,w,p] = size(A);
if p == 3, A = rgb2gray(A); end 
figure('Name', 'Часть 1: Загруженное изображение'), imshow(A), title('Загруженное изображение (加载的图像)');

Sx = [-1 0 1; -2 0 2; -1 0 1]; 
Sy = Sx';
A_double = im2double(A);
Dx = imfilter(A_double, Sx); 
Dy = imfilter(A_double, Sy); 

figure('Name', 'Часть 1: Вертикальные границы'), imshow(Dx, []), title('Вертикальные границы (垂直边缘)');
figure('Name', 'Часть 1: Горизонтальные границы'), imshow(Dy, []), title('Горизонтальные границы (水平边缘)');

G = sqrt(Dx.^2 + Dy.^2); 
gamma = atan2(Dy, Dx); 
figure('Name', 'Часть 1: Градиент яркости'), imshow(imcomplement(G), []), title('Градиент яркости (亮度梯度)');

E = edge(A); 
figure('Name', 'Часть 1: Границы единичной толщины'), imshow(imcomplement(E)), title('Границы единичной толщины (单像素边缘)');
fprintf('Часть 1 завершена. (第一部分完成)\n');


%% ==========================================
% Часть 2: Поиск прямых (k, b) + Оптимизация (第二部分：霍夫变换 k,b)
% ==========================================
fprintf('\n--- Запуск Части 2 (开始第二部分) ---\n');
A = imread(filename); 
[h,w,p] = size(A);
if p == 3, A = rgb2gray(A); end 
E = edge(A); 

KMAX = 1000; BMAX = 1000;
kmax = 5; bmax = 1000;
[h,w] = size(A);

% 1. Оригинальный алгоритм (原始算法)
H1 = zeros(KMAX, BMAX);
tic;
for x = 1:w
    for y = 1:h
        if E(y,x) == 1
            for KI = 1:KMAX
                k = (KI-1) * (2*kmax) / (KMAX-1) - kmax;
                b = -x*k + y;
                BI = round((b+bmax) * (BMAX-1) / (2*bmax) + 1);
                if (BI >= 1) && (BI <= BMAX)
                    H1(KI, BI) = H1(KI, BI) + 1;
                end
            end
        end
    end
end
time_orig2 = toc;
fprintf('Часть 2: Оригинальное время = %.4f сек. (原始算法时间)\n', time_orig2);

% 2. Оптимизированный алгоритм (优化算法)
H2 = zeros(KMAX, BMAX);
k_vec = ((1:KMAX)-1) * (2*kmax) / (KMAX-1) - kmax;
scale_b = (BMAX-1) / (2*bmax);

tic;
for x = 1:w
    for y = 1:h
        if E(y,x) == 1
            for KI = 1:KMAX
                b = -x*k_vec(KI) + y;
                BI = round((b + bmax) * scale_b + 1);
                if (BI >= 1) && (BI <= BMAX)
                    H2(KI, BI) = H2(KI, BI) + 1;
                end
            end
        end
    end
end
time_opt2 = toc;
fprintf('Часть 2: Оптимизированное время = %.4f сек. (优化算法时间)\n', time_opt2);
fprintf('Часть 2: Прирост производительности = %.2f раз(а) (性能提升)\n', time_orig2 / time_opt2);

figure('Name', 'Часть 2: Пространство поиска'), imshow(-H2, []), title('Пространство поиска k,b (k,b 搜索空间)');
A_draw = A; 
for Pass = 1:4
    Hbest = max(H2(:));
    [KIbest, BIbest] = find(H2 == Hbest);
    KIbest = KIbest(1); BIbest = BIbest(1);
    kbest = (KIbest-1) * (2*kmax) / (KMAX-1) - kmax;
    bbest = (BIbest-1) * (2*bmax) / (BMAX-1) - bmax;
    for x = 1:w
        y = round(kbest*x + bbest);
        if (y >= 1) && (y <= h), A_draw(y,x) = 0; end
    end
    d = 5;
    H2(KIbest-d:KIbest+d, BIbest-d:BIbest+d) = 0;
end
figure('Name', 'Часть 2: Найденные прямые'), imshow(A_draw), title('Найденные прямые k,b (找到的直线)');


%% ==========================================
% Часть 3: Поиск прямых (ro, f) + Оптимизация (第三部分：霍夫变换 ro,f)
% ==========================================
fprintf('\n--- Запуск Части 3 (开始第三部分) ---\n');
A = imread(filename); 
[h,w,p] = size(A);
if p == 3, A = rgb2gray(A); end 
E = edge(A); 

[h,w] = size(A);
RMAX = round(sqrt(w^2 + h^2)) + 1;
FMAX = 360;

% 1. Оригинальный алгоритм (原始算法)
H1 = zeros(RMAX, FMAX);
tic;
for x = 1:w
    for y = 1:h
        if E(y,x) == 1
            for f = 1:360
                ro = x*cosd(f) + y*sind(f);
                R = round(ro) + 1;
                if (R >= 1) && (R <= RMAX)
                    H1(R, f) = H1(R, f) + 1;
                end
            end
        end
    end
end
time_orig3 = toc;
fprintf('Часть 3: Оригинальное время = %.4f сек. (原始算法时间)\n', time_orig3);

% 2. Оптимизированный алгоритм (优化算法)
H2 = zeros(RMAX, FMAX);
cos_table = cosd(1:360);
sin_table = sind(1:360);

tic;
for x = 1:w
    for y = 1:h
        if E(y,x) == 1
            for f = 1:360
                ro = x*cos_table(f) + y*sin_table(f);
                R = round(ro) + 1;
                if (R >= 1) && (R <= RMAX)
                    H2(R, f) = H2(R, f) + 1;
                end
            end
        end
    end
end
time_opt3 = toc;
fprintf('Часть 3: Оптимизированное время = %.4f сек. (优化算法时间)\n', time_opt3);
fprintf('Часть 3: Прирост производительности = %.2f раз(а) (性能提升)\n', time_orig3 / time_opt3);

figure('Name', 'Часть 3: Пространство поиска'), imshow(-H2, []), title('Пространство поиска ro,f (ro,f 搜索空间)');
A_draw = A;
for pass = 1:5
    Hmax = max(H2(:));
    [Rbest, Fbest] = find(H2 == Hmax);
    Rbest = Rbest(1); Fbest = Fbest(1);
    ro = Rbest - 1;
    if abs(sind(Fbest)) > 1/sqrt(2)
        for x = 1:w
            y = (ro - x*cosd(Fbest)) / sind(Fbest);
            y = round(y);
            if (y >= 1) && (y <= h), A_draw(y,x) = 0; end
        end
    else
        for y = 1:h
            x = (ro - y*sind(Fbest)) / cosd(Fbest);
            x = round(x);
            if (x >= 1) && (x <= w), A_draw(y,x) = 0; end
        end
    end
    d = 5;
    H2(Rbest-d:Rbest+d, Fbest-d:Fbest+d) = 0; 
end
figure('Name', 'Часть 3: Найденные прямые'), imshow(A_draw), title('Найденные прямые ro,f (找到的直线)');


%% ==========================================
% Часть 4: Поиск отрезков + Оптимизация (第四部分：检测线段+梯度优化)
% ==========================================
fprintf('\n--- Запуск Части 4 (开始第四部分) ---\n');
A_orig = imread(filename); 
[h,w,p] = size(A_orig);
if p == 3, A_orig = rgb2gray(A_orig); end 
E = edge(A_orig); 

A_double = im2double(A_orig);
Sx = [-1 0 1; -2 0 2; -1 0 1]; Sy = Sx';
Dx = imfilter(A_double, Sx); Dy = imfilter(A_double, Sy);
gamma = atan2d(Dy, Dx); 
gamma(gamma < 0) = gamma(gamma < 0) + 360; 

RMAX = round(sqrt(w^2 + h^2)) + 1;
FMAX = 360;
d_angle = 10; 

% 1. Оригинальный алгоритм (原始算法)
H1 = zeros(RMAX, FMAX);
Xmin1 = H1+w; Ymin1 = H1+h; Xmax1 = H1; Ymax1 = H1;
tic;
for x = 1:w
    for y = 1:h
        if E(y,x) == 1
            for f = 1:360
                ro = x*cosd(f) + y*sind(f);
                R = round(ro) + 1;
                if (R >= 1) && (R <= RMAX)
                    H1(R, f) = H1(R, f) + 1;
                    Xmin1(R, f) = min(x, Xmin1(R, f));
                    Ymin1(R, f) = min(y, Ymin1(R, f));
                    Xmax1(R, f) = max(x, Xmax1(R, f));
                    Ymax1(R, f) = max(y, Ymax1(R, f));
                end
            end
        end
    end
end
time_orig4 = toc;
fprintf('Часть 4: Оригинальное время = %.4f сек. (原始算法时间)\n', time_orig4);

% 2. Оптимизированный алгоритм (优化算法 - 使用梯度方向)
H2 = zeros(RMAX, FMAX);
Xmin2 = H2+w; Ymin2 = H2+h; Xmax2 = H2; Ymax2 = H2;
tic;
for x = 1:w
    for y = 1:h
        if E(y,x) == 1
            f_center = gamma(y,x); 
            f_range = round(f_center - d_angle) : round(f_center + d_angle);
            for f_raw = f_range
                f = mod(f_raw - 1, 360) + 1; 
                ro = x*cosd(f) + y*sind(f);
                R = round(ro) + 1;
                if (R >= 1) && (R <= RMAX)
                    H2(R, f) = H2(R, f) + 1;
                    Xmin2(R, f) = min(x, Xmin2(R, f));
                    Ymin2(R, f) = min(y, Ymin2(R, f));
                    Xmax2(R, f) = max(x, Xmax2(R, f));
                    Ymax2(R, f) = max(y, Ymax2(R, f));
                end
            end
        end
    end
end
time_opt4 = toc;
fprintf('Часть 4: Оптимизированное время = %.4f сек. (优化算法时间)\n', time_opt4);
fprintf('Часть 4: Прирост производительности = %.2f раз(а) (性能提升)\n\n', time_orig4 / time_opt4);

figure('Name', 'Часть 4: Пространство поиска'), imshow(-H2, []), title('Пространство поиска (Отрезки) (线段搜索空间)');
B_draw = zeros(size(A_orig)) + 255; 

for pass = 1:5
    Hmax = max(H2(:));
    [Rbest, Fbest] = find(H2 == Hmax);
    Rbest = Rbest(1); Fbest = Fbest(1);
    ro = Rbest - 1;

    if abs(sind(Fbest)) > 1/sqrt(2)
        for x = Xmin2(Rbest, Fbest) : Xmax2(Rbest, Fbest)
            y = (ro - x*cosd(Fbest)) / sind(Fbest);
            y = round(y);
            if (y >= 1) && (y <= h), B_draw(y,x) = 0; end
        end
    else
        for y = Ymin2(Rbest, Fbest) : Ymax2(Rbest, Fbest)
            x = (ro - y*sind(Fbest)) / cosd(Fbest);
            x = round(x);
            if (x >= 1) && (x <= w), B_draw(y,x) = 0; end
        end
    end
    d = 5;
    H2(Rbest-d : Rbest+d, Fbest-d : Fbest+d) = 0; 
end

B_draw = uint8(B_draw); 
R = bitor(A_orig, imcomplement(B_draw)); 
G = bitand(A_orig, B_draw); 
B = bitand(A_orig, B_draw); 
C = cat(3, R, G, B); 
figure('Name', 'Часть 4: Найденные отрезки'), imshow(C), title('Найденные отрезки - Красным (找到的线段 - 红色)');

fprintf('=== ВСЕ ЗАДАНИЯ ВЫПОЛНЕНЫ (所有任务已完成) ===\n');