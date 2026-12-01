
%% LR3 - Corrected Part 3 & Part 4
% 修正版：法线形式霍夫变换、直线与线段检测
% MATLAB R2016b+ / Image Processing Toolbox

clear; clc; close all;

%% 1. 读取图像
if ~isfile('pentagon.bmp')
    error('找不到 pentagon.bmp，请先运行原程序生成图像。');
end

A = imread('pentagon.bmp');
if size(A,3)==3
    A = rgb2gray(A);
end

I = im2double(A);
[h,w] = size(I);

% Canny检测边缘
E = edge(I,'Canny');

% 梯度
Sx = [-1 0 1;-2 0 2;-1 0 1];
Sy = Sx';

Dx = imfilter(I,Sx,'replicate');
Dy = imfilter(I,Sy,'replicate');

gamma = mod(atan2d(Dy,Dx),180);

[y,x] = find(E);
P = [double(x),double(y)];
gradientAngle = gamma(E);

% 坐标系中心化
cx = (w+1)/2;
cy = (h+1)/2;

Pc = P-[cx,cy];

theta = 0:179;
rhoMax = ceil(hypot(w,h));
rhoAxis = -rhoMax:rhoMax;

%% 2. 对比普通霍夫与梯度引导霍夫

fprintf('\n===== Hough Performance =====\n');

% 普通方式：所有180个角度
tic;
Hfull = voteHough(Pc,theta,rhoMax, ...
    gradientAngle,false);
timeFull = toc;

% 梯度优化：只对附近21个角度投票
tic;
Hguided = voteHough(Pc,theta,rhoMax, ...
    gradientAngle,true);
timeGuided = toc;

fprintf('Full voting time: %.6f s\n',timeFull);
fprintf('Guided voting time: %.6f s\n',timeGuided);
fprintf('Speedup: %.3f x\n', ...
    timeFull/max(timeGuided,eps));

figure('Name','Corrected Hough Spaces');

subplot(1,2,1);
imagesc(theta,rhoAxis,Hfull);
axis xy;
colorbar;
xlabel('Theta (deg)');
ylabel('Signed rho');
title('Full Hough Transform');

subplot(1,2,2);
imagesc(theta,rhoAxis,Hguided);
axis xy;
colorbar;
xlabel('Theta (deg)');
ylabel('Signed rho');
title('Gradient-Guided Hough');

%% 3. 逐条提取五条直线及线段

% 核心改进：
% 找到最强直线 -> 获取支持点 -> 拟合端点
% -> 删除已处理边缘点 -> 继续检测

remaining = true(size(P,1),1);

segments = nan(5,4);
lineParameters = nan(5,2);
supportCounts = zeros(5,1);

figure('Name','Detection Progress');

for n = 1:5

    currentPc = Pc(remaining,:);
    currentGrad = gradientAngle(remaining);

    if size(currentPc,1)<10
        warning('剩余边缘点不足。');
        break;
    end

    Hcurrent = voteHough(currentPc,theta, ...
        rhoMax,currentGrad,true);

    [peakValue,idx] = max(Hcurrent(:));

    if peakValue<5
        warning('未找到足够强的直线峰值。');
        break;
    end

    [ri,ti] = ind2sub(size(Hcurrent),idx);

    rho = rhoAxis(ri);
    phi = theta(ti);

    % 计算全部剩余边缘点到当前直线的距离
    nx = cosd(phi);
    ny = sind(phi);

    dist = abs(currentPc(:,1)*nx + ...
        currentPc(:,2)*ny-rho);

    % 梯度角差，考虑180度周期
    angleDiff = abs(mod(currentGrad-phi+90,180)-90);

    % 距离和方向联合约束
    supportLocal = dist<=2.5 & angleDiff<=15;

    % 若可用点太少，放宽角度约束
    if nnz(supportLocal)<10
        supportLocal = dist<=2.5 & angleDiff<=25;
    end

    if nnz(supportLocal)<5
        warning('第%d条直线支持点不足。',n);
        break;
    end

    currentIds = find(remaining);
    supportIds = currentIds(supportLocal);

    Q = P(supportIds,:);

    % PCA最小二乘直线拟合
    center = mean(Q,1);
    Q0 = Q-center;

    [~,~,V] = svd(Q0,0);
    direction = V(:,1);

    % 沿拟合直线投影，获得端点
    t = Q0*direction;
    tmin = min(t);
    tmax = max(t);

    p1 = center+tmin*direction';
    p2 = center+tmax*direction';

    % 保存线段和直线参数
    segments(n,:) = [p1,p2];
    lineParameters(n,:) = [rho,phi];
    supportCounts(n) = numel(supportIds);

    % 关键：移除本条直线对应的边缘点
    remaining(supportIds) = false;

    % 显示逐步检测结果
    subplot(2,3,n);
    imshow(A); hold on;

    plot([p1(1),p2(1)], ...
         [p1(2),p2(2)], ...
         'r-','LineWidth',3);

    title(sprintf('Segment %d',n));
    hold off;

    fprintf('Segment %d: rho=%8.2f, phi=%6.1f, points=%d\n', ...
        n,rho,phi,supportCounts(n));
end

%% 4. 输出完整直线检测结果

figure('Name','Corrected Lines');
imshow(A); hold on;

for n = 1:5
    if ~all(isfinite(lineParameters(n,:)))
        continue;
    end

    rho = lineParameters(n,1);
    phi = lineParameters(n,2);

    % 计算直线穿过图像的范围
    drawInfiniteLine(rho,phi,w,h,cx,cy);
end

title('Five Detected Lines');
hold off;

%% 5. 输出独立线段和红色叠加结果

figure('Name','Corrected Segments');

subplot(1,2,1);
imshow(ones(h,w)); hold on;

for n = 1:5
    s = segments(n,:);
    if all(isfinite(s))
        plot(s([1 3]),s([2 4]), ...
            'k-','LineWidth',2);
    end
end
title('Detected Segments');
hold off;

subplot(1,2,2);
imshow(A); hold on;

for n = 1:5
    s = segments(n,:);
    if all(isfinite(s))
        plot(s([1 3]),s([2 4]), ...
            'r-','LineWidth',2);
    end
end
title('Segments on Pentagon');
hold off;

%% 6. 完成情况检查

valid = all(isfinite(segments),2);
fprintf('\n===== Detection Summary =====\n');
fprintf('Detected segments: %d / 5\n',nnz(valid));

if nnz(valid)==5
    fprintf('All five candidate segments found.\n');
else
    warning('未成功提取全部五条线段。');
end

%% ======================================================
% 局部函数
%% ======================================================

function H = voteHough(P,theta,rhoMax,grad,guided)

numRho = 2*rhoMax+1;
numTheta = numel(theta);

H = zeros(numRho,numTheta);

% 三角函数提前计算
C = cosd(theta);
S = sind(theta);

for i = 1:size(P,1)

    x = P(i,1);
    y = P(i,2);

    if guided
        % 梯度附近 +/-10 度
        c = round(mod(grad(i),180));
        candidates = mod(c+(-10:10),180);
        fi = candidates+1;
    else
        fi = 1:numTheta;
    end

    rho = x*C(fi)+y*S(fi);
    ri = round(rho)+rhoMax+1;

    ok = ri>=1 & ri<=numRho;

    ri = ri(ok);
    fi = fi(ok);

    ind = sub2ind(size(H),ri,fi);

    % 当前角度集合内每个fi互不相同
    H(ind)=H(ind)+1;
end
end

function drawInfiniteLine(rho,phi,w,h,cx,cy)

nx = cosd(phi);
ny = sind(phi);

% 根据法向分量选择稳定的绘图方向
if abs(ny)>abs(nx)

    x = 1:w;
    y = cy+(rho-(x-cx)*nx)/ny;

    ok = y>=1 & y<=h;
    plot(x(ok),y(ok),'r-','LineWidth',1.5);

else

    y = 1:h;
    x = cx+(rho-(y-cy)*ny)/nx;

    ok = x>=1 & x<=w;
    plot(x(ok),y(ok),'r-','LineWidth',1.5);

end
end
