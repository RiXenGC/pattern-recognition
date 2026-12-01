
function RunLab4()
% 中文：实验四：频谱相关法目标定位。所有函数保存在本文件中。
% Русский: ЛР №4: поиск объекта спектральной корреляцией.
% Все функции находятся в одном файле.

clc; close all;
root = fileparts(mfilename('fullpath'));
out = fullfile(root,'results');
if ~exist(out,'dir'), mkdir(out); end

% 中文：实验参数，默认完成五种方法和三种干扰的完整测试。
% Русский: Параметры опытов для пяти методов и трёх видов помех.
noiseLevels = 0:5:100; 
angles = 0:1:20;
scales = 100:-1:80;
brightness = [-100 -50 -20 0 20 50 100];
threshold = 20;
noiseRepeats = 1;
manualXY = [];
methods = {'FindCorr','PhaseCorr','GradCorr','GradCorrXY','ContCorr'};

% 中文：检查图像处理工具箱。
% Русский: Проверка Image Processing Toolbox.
assert(exist('imgradient','file')==2 && exist('imnoise','file')==2 && ...
       exist('edge','file')==2 && exist('imrotate','file')==2, ...
       'Missing Image Processing Toolbox functions.');

% 中文：读取当前目录中的两张实验图片。
% Русский: Загрузка исходной карты и искомого кадра.
mapFile = fullfile(root,'concordorthophoto.png');
patchFile = fullfile(root,'westconcordorthophoto.png');
assert(isfile(mapFile) && isfile(patchFile), ...
       'Required PNG images were not found.');

A = readGray(mapFile);
B = readGray(patchFile);
[H,W] = size(A);
[h,w] = size(B);
assert(h<=H && w<=W,'Template is larger than map.');

fprintf('Map: %d x %d; Frame: %d x %d\n',W,H,w,h);

%% 第一部分：直接相关 / Часть 1: Прямая корреляция

% 中文：在小图上执行四重循环，避免原图计算时间过长。
% Русский: Прямой расчёт выполняется на малых изображениях.
As = A(1:min(70,H),1:min(90,W));
Bs = B(1:min(12,h),1:min(14,w));

tic;
Rd = directCorr(As,Bs);
directTime = toc;

tic;
Psmall = prepareMap(As,'FindCorr');
Rf = correlate(Psmall,Bs);
fftTinyTime = toc;

Rf = Rf(1:size(Rd,1),1:size(Rd,2));

relativeDifference = max(abs(Rd(:)-Rf(:))) / ...
                     max(max(abs(Rd(:))),eps);

% 中文：估算原图直接相关的运算时间。
% Русский: Оценка времени прямой корреляции для полной карты.
smallOps = numel(Rd)*numel(Bs);
fullOps = (H-h+1)*(W-w+1)*h*w;
fullEstimateSeconds = directTime*fullOps/smallOps;

fid = fopen(fullfile(out,'Part1_DirectBenchmark.txt'),'w');
fprintf(fid,'Small direct time (s): %.6f\n',directTime);
fprintf(fid,'Small FFT time (s): %.6f\n',fftTinyTime);
fprintf(fid,'Relative difference: %.6g\n',relativeDifference);
fprintf(fid,'Estimated full direct time (s): %.3f\n',fullEstimateSeconds);
fprintf(fid,'Note: estimated, not measured on full map.\n');
fclose(fid);

fprintf('Part 1: direct=%.3fs, FFT=%.3fs, difference=%.3g\n', ...
        directTime,fftTinyTime,relativeDifference);

%% 第二部分：普通频谱相关 / Часть 2: Спектральная корреляция

% 中文：计算原始模板的相关图，并绘制定位位置。
% Русский: Корреляция исходного кадра и отображение положения.
P = prepareMap(A,'FindCorr');
R = correlate(P,B);
[x,y] = findPeak(R,size(B));

saveMatch(A,B,x,y,fullfile(out,'Part2_OriginalMatch.png'));
saveSurface(R,size(B),fullfile(out,'Part2_OriginalCorrelation.png'));

% 中文：将模板亮度减少20个灰度级，重复定位。
% Русский: Уменьшаем яркость кадра на 20 уровней и повторяем поиск.
Bminus = min(1,max(0,B-20/255));
R2 = correlate(P,Bminus);
[x2,y2] = findPeak(R2,size(Bminus));

saveMatch(A,Bminus,x2,y2,fullfile(out,'Part2_Minus20Match.png'));
saveSurface(R2,size(Bminus),fullfile(out,'Part2_Minus20Correlation.png'));

clear P R R2;
fprintf('Part 2: original=(%d,%d), corrected=(%d,%d)\n',x,y,x2,y2);

%% 准备参考位置 / Определение эталонного положения

% 中文：默认用相位相关的无干扰结果作为参考位置。
% Русский: Эталон определяется фазовой корреляцией без помех.
if isempty(manualXY)
    Pref = prepareMap(A,'PhaseCorr');
    Rref = correlate(Pref,B);
    [xTrue,yTrue] = findPeak(Rref,size(B));
    clear Pref Rref;
else
    assert(isnumeric(manualXY) && numel(manualXY)==2);
    xTrue = manualXY(1);
    yTrue = manualXY(2);
end

% 中文：采用模板中心点计算误差，避免尺寸变化造成坐标偏移。
% Русский: Ошибка определяется по центрам изображений.
trueCenter = [xTrue+(w-1)/2, yTrue+(h-1)/2];

%% 第三至六部分：算法比较 / Части 3–6: Сравнение методов

nMethods = numel(methods);

% 中文：建立用于保存实验数据的矩阵。
% Русский: Создание матриц для хранения результатов.
noiseError = zeros(nMethods,numel(noiseLevels));
noiseStd = zeros(nMethods,numel(noiseLevels));
angleError = zeros(nMethods,numel(angles));
scaleError = zeros(nMethods,numel(scales));
brightError = zeros(nMethods,numel(brightness));
baseError = zeros(nMethods,1);
timeSec = zeros(nMethods,1);
baseX = zeros(nMethods,1);
baseY = zeros(nMethods,1);

for m = 1:nMethods
    method = methods{m};
    fprintf('\nMethod %d/%d: %s\n',m,nMethods,method);

    % 中文：完整计算时间包括地图预处理和相关函数计算。
    % Русский: Измеряем полное время подготовки и корреляции.
    sampleTimes = zeros(2,1);
    for rep = 1:2
        tic;
        Ptemp = prepareMap(A,method);
        Rtemp = correlate(Ptemp,B);
        sampleTimes(rep) = toc;
        clear Ptemp Rtemp;
    end
    timeSec(m) = median(sampleTimes);

    % 中文：缓存地图频谱，提高批量实验的运行效率。
    % Русский: Кэширование спектра карты ускоряет серию опытов.
    P = prepareMap(A,method);
    R0 = correlate(P,B);
    [bx,by] = findPeak(R0,size(B));

    baseX(m) = bx;
    baseY(m) = by;
    baseError(m) = positionError(bx,by,size(B),trueCenter);

    saveSurface(R0,size(B),fullfile(out,[method '_Correlation.png']));
    saveMatch(A,B,bx,by,fullfile(out,[method '_Match.png']));
    clear R0;

    %% 亮度实验 / Исследование яркости
    for k = 1:numel(brightness)
        % 中文：改变模板亮度，并限制到合法灰度范围。
        % Русский: Изменение яркости с ограничением диапазона.
        Bt = min(1,max(0,B+brightness(k)/255));
        R = correlate(P,Bt);
        [px,py] = findPeak(R,size(Bt));
        brightError(m,k) = positionError(px,py,size(Bt),trueCenter);
    end

    %% 噪声实验 / Исследование шума
    % 中文：每种方法使用相同随机种子，实现公平比较。
    % Русский: Одинаковое зерно генератора для всех методов.
    rng(2026,'twister');

    for k = 1:numel(noiseLevels)
        trial = zeros(noiseRepeats,1);
        for rep = 1:noiseRepeats
            Bt = imnoise(B,'salt & pepper',noiseLevels(k)/100);
            R = correlate(P,Bt);
            [px,py] = findPeak(R,size(Bt));
            trial(rep) = positionError(px,py,size(Bt),trueCenter);
        end
        noiseError(m,k) = mean(trial);
        noiseStd(m,k) = std(trial);
    end

    %% 旋转实验 / Исследование поворота
    for k = 1:numel(angles)
        % 中文：loose 保留旋转后的完整图像。
        % Русский: Режим loose сохраняет повернутый кадр целиком.
        Bt = imrotate(B,angles(k),'bilinear','loose');
        R = correlate(P,Bt);
        [px,py] = findPeak(R,size(Bt));
        angleError(m,k) = positionError(px,py,size(Bt),trueCenter);
    end

    %% 缩放实验 / Исследование масштаба
    for k = 1:numel(scales)
        Bt = imresize(B,scales(k)/100,'bilinear');
        R = correlate(P,Bt);
        [px,py] = findPeak(R,size(Bt));
        scaleError(m,k) = positionError(px,py,size(Bt),trueCenter);
    end

    clear P;
    fprintf('Baseline error: %.2f px; Runtime: %.3f s\n', ...
            baseError(m),timeSec(m));
end

%% 第六部分：临界值统计 / Часть 6: Критические значения

% 中文：第一次超过20像素误差的干扰等级为临界值。
% Русский: Критический уровень — первое превышение порога ошибки.
critNoise = nan(nMethods,1);
critAngle = nan(nMethods,1);
critScale = nan(nMethods,1);

for m = 1:nMethods
    critNoise(m) = firstFailure(noiseLevels,noiseError(m,:),threshold);
    critAngle(m) = firstFailure(angles,angleError(m,:),threshold);
    critScale(m) = firstFailure(scales,scaleError(m,:),threshold);
end

%% 保存数据 / Сохранение результатов

writeCurveCSV(fullfile(out,'NoiseError.csv'), ...
    'NoisePercent',noiseLevels,noiseError,methods);

writeCurveCSV(fullfile(out,'NoiseStd.csv'), ...
    'NoisePercent',noiseLevels,noiseStd,methods);

writeCurveCSV(fullfile(out,'RotationError.csv'), ...
    'AngleDeg',angles,angleError,methods);

writeCurveCSV(fullfile(out,'ScaleError.csv'), ...
    'ScalePercent',scales,scaleError,methods);

writeCurveCSV(fullfile(out,'BrightnessError.csv'), ...
    'BrightnessOffset',brightness,brightError,methods);

% 中文：生成最终性能对比表格。
% Русский: Формирование итоговой таблицы сравнения.
Summary = table(methods(:),baseX,baseY,baseError,timeSec, ...
    critNoise,critAngle,critScale, ...
    'VariableNames',{'Method','X','Y','BaselineError_px','Runtime_s', ...
    'CriticalNoise_percent','CriticalAngle_deg','CriticalScale_percent'});

writetable(Summary,fullfile(out,'Summary.csv'));

save(fullfile(out,'AllMeasurements.mat'), ...
    'methods','noiseLevels','angles','scales','brightness', ...
    'noiseError','noiseStd','angleError','scaleError','brightError', ...
    'baseError','timeSec','critNoise','critAngle','critScale', ...
    'baseX','baseY','xTrue','yTrue','threshold');

%% 绘制图表 / Построение графиков

plotComparison(noiseLevels,noiseError,methods,threshold, ...
    'Noise (%)',fullfile(out,'NoiseRobustness.png'));

plotComparison(angles,angleError,methods,threshold, ...
    'Rotation (degrees)',fullfile(out,'RotationRobustness.png'));

plotComparison(scales,scaleError,methods,threshold, ...
    'Scale (%)',fullfile(out,'ScaleRobustness.png'));

plotComparison(brightness,brightError,methods,threshold, ...
    'Brightness offset',fullfile(out,'BrightnessRobustness.png'));

plotBars(methods,timeSec,'Runtime (s)',fullfile(out,'Runtime.png'));

plotBars(methods,baseError,'Baseline error (pixels)', ...
    fullfile(out,'BaselineAccuracy.png'));

% 中文：显示总结表。NaN 表示在测试范围内尚未超过阈值。
% Русский: NaN означает, что порог ошибки не был превышен.
disp(Summary);
fprintf('\nFinished. Results: %s\n',out);

end

%% 辅助函数 / Вспомогательные функции

function I = readGray(fileName)
% 中文：读取图像并转换为双精度灰度图。
% Русский: Чтение изображения в формате double.
I = imread(fileName);
if ndims(I)==3
    I = rgb2gray(I);
end
I = im2double(I);
end

function R = directCorr(A,B)
% 中文：四重循环计算直接互相关。
% Русский: Прямая взаимная корреляция четырьмя циклами.
[H,W] = size(A);
[h,w] = size(B);
R = zeros(H-h+1,W-w+1);

for y = 1:H-h+1
    for x = 1:W-w+1
        s = 0;
        for dy = 1:h
            for dx = 1:w
                s = s+A(y+dy-1,x+dx-1)*B(dy,dx);
            end
        end
        R(y,x) = s;
    end
end
end

function P = prepareMap(A,method)
% 中文：计算指定方法的地图频谱。
% Русский: Вычисление спектра карты выбранным методом.
[P.H,P.W] = size(A);
P.method = method;

switch method
    case {'FindCorr','PhaseCorr'}
        P.S1 = fft2(A);

    case 'GradCorr'
        P.S1 = fft2(imgradient(A,'Sobel'));

    case 'GradCorrXY'
        [Gx,Gy] = imgradientxy(A,'Sobel');
        P.S1 = fft2(Gx);
        P.S2 = fft2(Gy);

    case 'ContCorr'
        P.S1 = fft2(double(edge(A,'Sobel')));

    otherwise
        error('Unknown method: %s',method);
end
end

function R = correlate(P,B)
% 中文：计算五种相关算法对应的相关函数。
% Русский: Вычисление корреляционной функции пяти методов.
H = P.H;
W = P.W;

switch P.method
    case {'FindCorr','PhaseCorr'}
        S = P.S1.*conj(fft2(B,H,W));

        if strcmp(P.method,'PhaseCorr')
            % 中文：保留相位，防止除零。
            % Русский: Фазовая нормализация с защитой от деления на ноль.
            S = S./max(abs(S),eps);
        end

    case 'GradCorr'
        S = P.S1.*conj(fft2(imgradient(B,'Sobel'),H,W));

    case 'GradCorrXY'
        [Gx,Gy] = imgradientxy(B,'Sobel');
        S = P.S1.*conj(fft2(Gx,H,W)) + ...
            P.S2.*conj(fft2(Gy,H,W));

    case 'ContCorr'
        S = P.S1.*conj(fft2(double(edge(B,'Sobel')),H,W));
end

R = real(ifft2(S));
end

function [x,y] = findPeak(R,sz)
% 中文：在模板可完整放入地图的区域寻找最大相关峰。
% Русский: Поиск максимума только в допустимой области.
[H,W] = size(R);
h = sz(1);
w = sz(2);

assert(h<=H && w<=W,'Transformed frame exceeds map size.');

valid = R(1:H-h+1,1:W-w+1);
[~,idx] = max(valid(:));
[y,x] = ind2sub(size(valid),idx);
end

function e = positionError(x,y,sz,refCenter)
% 中文：计算检测中心与真实中心之间的欧氏距离。
% Русский: Евклидово расстояние между найденным и эталонным центрами.
cx = x+(sz(2)-1)/2;
cy = y+(sz(1)-1)/2;
e = hypot(cx-refCenter(1),cy-refCenter(2));
end

function value = firstFailure(levels,errors,limit)
% 中文：确定首次超过误差阈值的干扰等级。
% Русский: Поиск первого критического уровня помехи.
k = find(errors>limit,1,'first');

if isempty(k)
    value = NaN;
else
    value = levels(k);
end
end

function writeCurveCSV(fileName,axisName,x,Y,methods)
% 中文：保存各算法的误差数据表。
% Русский: Экспорт таблицы ошибок всех алгоритмов.
T = array2table([x(:),Y'], ...
    'VariableNames',[{axisName},methods]);
writetable(T,fileName);
end

function plotComparison(x,Y,methods,limit,xLabel,fileName)
% 中文：生成五种算法的误差曲线及阈值线。
% Русский: Графики ошибок пяти методов и линии порога.
f = figure('Visible','off','Color','w', ...
    'Position',[100 100 1000 650]);

hold on;
grid on;

for i = 1:size(Y,1)
    plot(x,Y(i,:),'-o','LineWidth',1.2,'MarkerSize',3);
end

plot([min(x),max(x)],[limit,limit],'k--','LineWidth',1.5);
xlabel(xLabel);
ylabel('Position error (pixels)');
legend([methods,{'20-pixel threshold'}],'Location','best');
title('Lab 4: Correlation methods');

saveas(f,fileName);
close(f);
end

function plotBars(methods,values,yLabel,fileName)
% 中文：生成运行时间和定位误差柱状图。
% Русский: Столбчатые диаграммы времени работы и ошибок.
f = figure('Visible','off','Color','w', ...
    'Position',[100 100 950 600]);

bar(values);
grid on;
set(gca,'XTick',1:numel(methods),'XTickLabel',methods);
ylabel(yLabel);
title('Lab 4: Method comparison');

saveas(f,fileName);
close(f);
end

function saveSurface(R,sz,fileName)
% 中文：保存有效区域内的二维相关函数图像。
% Русский: Сохранение изображения корреляционной поверхности.
[H,W] = size(R);
h = sz(1);
w = sz(2);

f = figure('Visible','off','Color','w');
imagesc(R(1:H-h+1,1:W-w+1));
axis image;
colorbar;
title('Correlation function');
xlabel('x');
ylabel('y');

saveas(f,fileName);
close(f);
end

function saveMatch(A,B,x,y,fileName)
% 中文：在地图上标记找到的模板位置。
% Русский: Отображение найденного положения кадра на карте.
[h,w] = size(B);

f = figure('Visible','off','Color','w');
imshow(A,[]);
hold on;

rectangle('Position',[x,y,w,h], ...
    'EdgeColor','r','LineWidth',2);

title(sprintf('Matched position: x=%d, y=%d',x,y));
saveas(f,fileName);
close(f);
end
