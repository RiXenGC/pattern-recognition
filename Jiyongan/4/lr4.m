%% Лабораторная работа № 4
% Поиск объекта методами спектральной корреляции.
% Скрипт выполняет все части задания 1-6 и сохраняет таблицы и рисунки
% в папку lr4_results. Требуется Image Processing Toolbox.

clear; close all; clc;
rng(4,'twister');

%% ------------------------------ Настройки ------------------------------
FULL_DIRECT = false;       % true - полный прямой расчёт (занимает часы)
ERROR_LIMIT = 20;          % допустимая ошибка положения, пикс (в задании 20..25)
REPEATS     = 3;           % число повторов при замере времени

% Часть 3: изменение яркости кадра (+-20, +-50, +-100 из задания)
Brightness = [-100 -50 -20 0 20 50 100];

% Часть 6: диапазоны возмущений и шаги из задания
N   = 0:5:100;             % уровень шума, %      (шаг 5 %)
Ang = 0:1:20;              % угол поворота, град. (шаг 1 град)
M   = 100:-1:80;           % масштаб, %           (шаг 1 %)

folder = fileparts(mfilename('fullpath'));
if isempty(folder)
    folder = pwd;
end
outDir = fullfile(folder,'lr4_results');
if ~exist(outDir,'dir')
    mkdir(outDir);
end

%% --------------------------- Загрузка данных ---------------------------
A = double(imread(fullfile(folder,'concordorthophoto.png')));   % карта
B = double(imread(fullfile(folder,'westconcordorthophoto.png')));% кадр

[h,w]   = size(A);
[hb,wb] = size(B);
assert(ismatrix(A) && ismatrix(B),'Требуются полутоновые изображения.');

fprintf('Размер карты: %d x %d\n',w,h);
fprintf('Размер кадра: %d x %d\n',wb,hb);
fprintf('Всего допустимых положений кадра на карте: %d\n',(w-wb+1)*(h-hb+1));

f = figure('Name','Исходные изображения','Color','w');
subplot(1,2,1); imshow(A,[0 255]); title('Карта');
subplot(1,2,2); imshow(B,[0 255]); title('Искомый кадр');
SaveFig(f,fullfile(outDir,'01_input.png'));
close all;      % чтобы открытые окна не искажали замеры времени

% Пять методов, которые рассматриваются в работе (части 2-5).
methods    = {@FindCorr,@PhaseCorr,@GradCorr,@GradCorrXY,@ContCorr};
names      = {'Обычная корреляция (БПФ)', ...
              'Фазовая корреляция', ...
              'Корреляция модулей градиента', ...
              'Корреляция компонент градиента', ...
              'Контурная корреляция'};
shortNames = {'FindCorr','PhaseCorr','GradCorr','GradCorrXY','ContCorr'};
nm  = numel(methods);

%% ---------------- Часть 1. Прямой расчёт корреляции ----------------
% Предварительный вызов, чтобы первый запуск не искажал замер.
DirectCorr(A(1:8,1:8),B(1:3,1:3),1,1,false);

if FULL_DIRECT
    nx = w-wb+1;
    ny = h-hb+1;
else
    % Одна полная строка положений: все столбцы, один y.
    % Такой замер (тысячи положений) не зависит от разогрева цикла.
    nx = w-wb+1;
    ny = 1;
end
totalPositions = (w-wb+1)*(h-hb+1);

DirectCorr(A,B,nx,ny,true);        % диагностический вывод по столбцам

ttd = zeros(REPEATS,1);
for rep = 1:REPEATS
    tic; Rd = DirectCorr(A,B,nx,ny,false); ttd(rep) = toc;
end
directMeasured = median(ttd);

directEstimated = directMeasured*totalPositions/(nx*ny);

fprintf('\n--- Часть 1. Прямой расчёт корреляционной функции ---\n');
fprintf('  Прямо посчитано положений: %d из %d (%.2f %%)\n', ...
        nx*ny,totalPositions,100*nx*ny/totalPositions);
fprintf('  Время: %.4f с, то есть %.2f мс на одно положение\n', ...
        directMeasured,1000*directMeasured/(nx*ny));
fprintf('  Оценка полного расчёта: %.0f с = %.2f ч\n', ...
        directEstimated,directEstimated/3600);
if FULL_DIRECT
    fprintf('  Полный расчёт выполнен.\n');
else
    fprintf('  Полный расчёт НЕ выполнялся: он занимает часы (см. оценку выше).\n');
end

%% ---------------- Часть 2. Спектральный расчёт ----------------
R = FindCorr(A,B);

% Проверка: спектральный расчёт должен совпадать с прямым.
sample = R(1:ny,1:nx);
difference = max(abs(Rd(:)-sample(:)))/max(1,max(abs(Rd(:))));
assert(difference < 1e-9,'Прямой и спектральный расчёт не совпадают.');

tt = zeros(REPEATS,1);
for rep = 1:REPEATS
    tic; R = FindCorr(A,B); tt(rep) = toc;
end
tFind = median(tt);

[xFind,yFind] = FindPeak(R,size(B));

fprintf('\n--- Часть 2. Спектральный расчёт ---\n');
fprintf('  Расхождение с прямым методом: %.2e (относительное)\n',difference);
fprintf('  Время FindCorr: %.3f с\n',tFind);
fprintf('  Ускорение относительно прямого метода: %.0f раз (%.1f порядка)\n', ...
        directEstimated/tFind,log10(directEstimated/tFind));
fprintf('  Производительность: %.2f кадра/с\n',1/tFind);

% Вид корреляционной функции: широкий ложный максимум.
f = figure('Name','Корреляционная функция FindCorr','Color','w', ...
           'Position',[80 80 900 620]);
imshow(mat2gray(-R));
hold on;
plot(xFind,yFind,'r+','MarkerSize',14,'LineWidth',1.5);
hold off;
title(sprintf('FindCorr: R(x, y), глобальный максимум в (%d, %d)',xFind,yFind));
SaveFig(f,fullfile(outDir,'02_R_FindCorr.png'));

% Ложный максимум и коррекция яркости (страница 6 задания).
f = figure('Name','Положение кадра','Color','w','Position',[60 60 1500 620]);
subplot(1,2,1);
DrawLocation(A,B,xFind,yFind);
title(sprintf('Без коррекции: x=%d, y=%d (ложный максимум)',xFind,yFind));

R = FindCorr(A,B-20);
[xFix,yFix] = FindPeak(R,size(B));
subplot(1,2,2);
DrawLocation(A,B-20,xFix,yFix);
title(sprintf('После B = B-20: x=%d, y=%d',xFix,yFix));
SaveFig(f,fullfile(outDir,'03_false_maximum.png'));

fprintf('  Максимум без коррекции: (%d, %d) - ложный.\n',xFind,yFind);
fprintf('  Максимум после B = B-20: (%d, %d) - правильный.\n',xFix,yFix);

%% --------- Эталонное положение кадра (часть 6 задания) ---------
R = PhaseCorr(A,B);
[xtrue,ytrue] = FindPeak(R,size(B));
trueCenter = [xtrue+(wb-1)/2,ytrue+(hb-1)/2];
fprintf('\nЭталонное положение кадра: x=%d, y=%d\n',xtrue,ytrue);

%% ------- Части 2-5. Положение и время работы методов -------
XY = zeros(nm,2);
baseError = zeros(nm,1);
baseTime  = zeros(nm,1);

f = figure('Name','Найденное положение','Color','w', ...
           'Position',[50 50 1500 900]);
for k = 1:nm
    R = methods{k}(A,B);            % прогрев

    times = zeros(REPEATS,1);
    for rep = 1:REPEATS
        tic; R = methods{k}(A,B); times(rep) = toc;
    end
    baseTime(k) = median(times);

    [x,y] = FindPeak(R,size(B));
    XY(k,:) = [x,y];
    baseError(k) = hypot(x-xtrue,y-ytrue);

    subplot(2,3,k);
    DrawLocation(A,B,x,y);
    title(sprintf('%s\nx=%d, y=%d, ошибка %.0f пикс', ...
          names{k},x,y,baseError(k)),'Interpreter','none');
end

% Панель с правильным положением после коррекции яркости.
subplot(2,3,6);
DrawLocation(A,B-20,xFix,yFix);
title(sprintf('Обычная корреляция, B-20\nx=%d, y=%d',xFix,yFix));
SaveFig(f,fullfile(outDir,'04_locations.png'));

baseline = table(string(names(:)),XY(:,1),XY(:,2),baseError,baseTime, ...
                 'VariableNames',{'Метод','Координата_X','Координата_Y', ...
                 'Ошибка_пикс','Время_с'});
disp(baseline);
writetable(baseline,fullfile(outDir,'baseline.csv'),'Encoding','UTF-8');

directTiming = table(directMeasured,directEstimated,tFind, ...
                     directEstimated/tFind, ...
                     'VariableNames',{'Прямой_измеренное_с', ...
                     'Прямой_оценка_с','Спектральный_с','Ускорение'});
writetable(directTiming,fullfile(outDir,'direct_timing.csv'),'Encoding','UTF-8');

%% ---------- Вид корреляционной функции (как в приложении 2) ----------
% Требование частей 2-5: рассмотреть вид корреляционной функции.
f1 = figure('Name','Поля корреляционной функции','Color','w', ...
            'Position',[30 30 1800 420]);
for k = 1:nm
    R = methods{k}(A,B);
    [x,y] = FindPeak(R,size(B));

    figure(f1);
    subplot(1,nm,k);
    ShowField(R,x,y,sprintf('%s\nx=%d, y=%d',names{k},x,y));
end
SaveFig(f1,fullfile(outDir,'05_R_fields.png'));

%% ------------------ Часть 3. Влияние яркости ------------------
% Форма корреляционной функции не должна меняться при изменении яркости.
nb = numel(Brightness);
brightnessError = zeros(nb,nm);

f = figure('Name','Влияние яркости','Color','w', ...
           'Position',[10 10 2300 2100]);
for j = 1:nb
    B1 = B+Brightness(j);        % считаем в double, без насыщения uint8
    for k = 1:nm
        R = methods{k}(A,B1);
        [x,y] = FindPeak(R,size(B1));
        brightnessError(j,k) = hypot(x-xtrue,y-ytrue);

        figure(f);
        subplot(nb,nm,(j-1)*nm+k);
        ShowField(R,x,y,sprintf('%s, %d\nошибка %.0f пикс', ...
                  shortNames{k},Brightness(j),brightnessError(j,k)),8);
    end
end
SaveFig(f,fullfile(outDir,'06_brightness.png'));

brightnessTable = array2table([Brightness(:),brightnessError], ...
    'VariableNames',[{'Изменение_яркости'},names]);
disp(brightnessTable);
writetable(brightnessTable,fullfile(outDir,'brightness.csv'),'Encoding','UTF-8');

%% ----------------- Часть 6. Сравнение методов -----------------
parameters = {N,Ang,M};
tags       = {'noise','rotation','scale'};
expTitles  = {'Устойчивость к шуму', ...
              'Устойчивость к повороту', ...
              'Устойчивость к масштабированию'};
xlabels    = {'Уровень шума, %','Угол поворота, град.','Масштаб, %'};

results      = struct();
critical     = nan(nm,3);
criticalText = strings(nm,3);

for e = 1:3
    P  = parameters{e};
    np = numel(P);

    E        = zeros(np,nm);   % ошибка центра кадра
    Ecorner  = zeros(np,nm);   % ошибка левого верхнего угла
    T        = zeros(np,nm);
    X        = zeros(np,nm);
    Y        = zeros(np,nm);

    for pass = 1:np
        switch e
            case 1
                % uint8 нужен, чтобы "соль" имела яркость 255, а не 1.
                B1 = double(imnoise(uint8(B),'salt & pepper',P(pass)/100));
            case 2
                B1 = imrotate(B,P(pass));
            case 3
                B1 = imresize(B,P(pass)/100);
        end
        [h1,w1] = size(B1);

        for k = 1:nm
            tic; R = methods{k}(A,B1); T(pass,k) = toc;

            [x,y] = FindPeak(R,size(B1));
            X(pass,k) = x;
            Y(pass,k) = y;

            % Ошибка левого верхнего угла (как в приложении к заданию).
            Ecorner(pass,k) = hypot(x-xtrue,y-ytrue);

            % Ошибка центра: учитывает изменение размера кадра
            % при повороте и масштабировании.
            center = [x+(w1-1)/2,y+(h1-1)/2];
            E(pass,k) = hypot(center(1)-trueCenter(1), ...
                              center(2)-trueCenter(2));
        end
        fprintf('%s: %d/%d\n',expTitles{e},pass,np);
    end

    % Критическое значение: первое превышение допустимой ошибки.
    for k = 1:nm
        index = find(E(:,k)>ERROR_LIMIT,1,'first');
        if isempty(index)
            switch e
                case 1, criticalText(k,e) = ">"+string(max(P));
                case 2, criticalText(k,e) = ">"+string(max(P));
                case 3, criticalText(k,e) = "<"+string(min(P));
            end
        else
            critical(k,e)     = P(index);
            criticalText(k,e) = string(P(index));
        end
    end

    S.parameter   = P;
    S.error       = E;
    S.cornerError = Ecorner;
    S.time        = T;
    S.x           = X;
    S.y           = Y;
    results.(tags{e}) = S;

    % Сначала сохраняем измерения, затем загружаем их для графика.
    save(fullfile(outDir,[tags{e} '.mat']),'S','names','ERROR_LIMIT');

    raw = table(repmat(P(:),nm,1), ...
        repelem(string(names(:)),np),X(:),Y(:),E(:),Ecorner(:),T(:), ...
        'VariableNames',{'Параметр','Метод','Координата_X', ...
        'Координата_Y','Ошибка_центра_пикс','Ошибка_угла_кадра_пикс', ...
        'Время_с'});
    writetable(raw,fullfile(outDir,[tags{e} '.csv']),'Encoding','UTF-8');

    data = load(fullfile(outDir,[tags{e} '.mat']));

    f = figure('Name',expTitles{e},'Color','w','Position',[100 100 1000 700]);

    % Логарифмическая шкала по Y: ошибка меняется от 0 до нескольких тысяч
    % пикселей (ложные максимумы у края карты), поэтому линейная ось либо
    % прячет порог 20 пикс, либо обрезает выбросы. Нули показаны у нижней
    % границы (0.7), подпись деления "0" стоит на этом уровне.
    plot(data.S.parameter,max(data.S.error,0.7),'-o', ...
         'LineWidth',1.2,'MarkerSize',4);
    set(gca,'YScale','log');
    hold on;
    yline(ERROR_LIMIT,'k--','Порог 20 пикс.','HandleVisibility','off');
    hold off;
    grid on;
    xlabel(xlabels{e});
    ylabel('Ошибка положения центра, пикс (лог. шкала)');
    title(expTitles{e});
    legend(names,'Location','southoutside','NumColumns',2, ...
           'FontSize',9,'Interpreter','none');
    xlim([min(P),max(P)]);
    ylim([0.5,3000]);
    yticks([0.7 1 2 5 10 20 50 100 200 500 1000 2000]);
    yticklabels({'0','1','2','5','10','20','50','100','200','500','1000','2000'});

    if e == 3
        set(gca,'XDir','reverse');
    end
    SaveFig(f,fullfile(outDir,[tags{e} '_comparison.png']));
end

%% --------------------------- Итоговая таблица ---------------------------
% Сравниваются все пять методов, рассмотренных в работе. У обычной
% корреляции порог ошибки превышен уже без возмущений (см. baseline.csv),
% поэтому её критические значения равны нулю, а по масштабу - 100 %.
summaryTable = table(string(names(:)),baseError,baseTime, ...
    criticalText(:,1),criticalText(:,2),criticalText(:,3), ...
    'VariableNames',{'Метод','Ошибка_без_помех_пикс','Время_с', ...
    'Критический_шум_проц','Критический_угол_град', ...
    'Критический_масштаб_проц'});
disp(summaryTable);
writetable(summaryTable,fullfile(outDir,'summary.csv'),'Encoding','UTF-8');

%% ------------------------ Ответы на вопросы ------------------------
fprintf('\n=== Вопросы и задания ===\n');
fprintf('Обычная корреляция: без коррекции максимум ложный (%d, %d), ',xFind,yFind);
fprintf('после B = B-20 - правильный (%d, %d).\n',xFix,yFix);
fprintf('">100" / ">20" / "<80": порог ошибки не достигнут.\n');
fprintf('Для масштаба меньшее значение = большая устойчивость.\n');
fprintf('У обычной корреляции порог превышен уже без возмущений,\n');
fprintf('поэтому её критические значения 0 / 0 / 100.\n\n');

ReportComparison(names,results.noise.error,N,ERROR_LIMIT,'Шум');
ReportComparison(names,results.rotation.error,Ang,ERROR_LIMIT,'Поворот');
ReportComparison(names,results.scale.error,100-M,ERROR_LIMIT,'Уменьшение масштаба');

fprintf('\nТочность (ошибка положения без помех, пикс):\n');
for k = 1:nm
    fprintf('  %s - %.1f\n',names{k},baseError(k));
end
fprintf('  Четыре спектральных метода находят точное положение;\n');
fprintf('  обычная корреляция без коррекции яркости ошибается на %.0f пикс.\n', ...
        baseError(1));
fprintf('  Разница в точности при малых возмущениях - в таблицах CSV.\n');

fprintf('\nВремя работы (медиана из %d замеров):\n',REPEATS);
[~,order] = sort(baseTime);
for i = 1:numel(order)
    fprintf('  %d. %s - %.3f с (%.1f кадра/с)\n', ...
            i,names{order(i)},baseTime(order(i)),1/baseTime(order(i)));
end
fprintf('  Отношение GradCorrXY/GradCorr: %.2f\n',baseTime(4)/baseTime(3));
fprintf('  Ускорение спектрального метода относительно прямого: %.0f раз\n', ...
        directEstimated/tFind);
fprintf('\nРезультаты сохранены: %s\n',outDir);

%% ============================ Функции ============================

function R = DirectCorr(A,B,nx,ny,verbose)
% Приложение 1. Прямой расчёт корреляционной функции.
    [h1,w1] = size(B);
    R = zeros(ny,nx);

    for x = 1:nx
        if verbose && mod(x,250) == 1
            fprintf('Прямой расчёт: столбец %d из %d\n',x,nx);
        end
        for y = 1:ny
            s = 0;
            for dx = 1:w1
                for dy = 1:h1
                    s = s+A(y+dy-1,x+dx-1)*B(dy,dx);
                end
            end
            R(y,x) = s;
        end
    end
end

function R = FindCorr(A,B)
% Приложение 3. Обычная корреляция через БПФ.
    [h,w] = size(A);
    Sa = fft2(double(A));
    Sb = fft2(double(B),h,w);
    Sr = Sa.*conj(Sb);
    R = real(ifft2(Sr));
end

function R = PhaseCorr(A,B)
% Приложение 4. Фазовая корреляция: амплитуда спектра удаляется.
    [h,w] = size(A);
    Sa = fft2(double(A));
    Sb = fft2(double(B),h,w);
    Sr = Sa.*conj(Sb);

    Sr = Sr./max(abs(Sr),realmin);     % делим на модуль: остаётся только фаза

    R = real(ifft2(Sr));
end

function R = GradCorr(A,B)
% Приложение 5. Корреляция модулей градиента.
    [h,w] = size(A);
    Ga = imgradient(double(A),'Sobel');
    Gb = imgradient(double(B),'Sobel');
    Sa = fft2(Ga);
    Sb = fft2(Gb,h,w);
    Sr = Sa.*conj(Sb);
    R = real(ifft2(Sr));
end

function R = GradCorrXY(A,B)
% Приложение 6. Корреляция компонент вектора градиента.
    [h,w] = size(A);
    [Gxa,Gya] = imgradientxy(double(A),'Sobel');
    [Gxb,Gyb] = imgradientxy(double(B),'Sobel');

    Sa = fft2(Gxa);
    Sb = fft2(Gxb,h,w);
    Sr = Sa.*conj(Sb);

    Sa = fft2(Gya);
    Sb = fft2(Gyb,h,w);
    Sr = Sr+Sa.*conj(Sb);

    R = real(ifft2(Sr));
end

function R = ContCorr(A,B)
% Приложение 7. Контурная корреляция с оператором Собеля.
    [h,w] = size(A);
    A = double(A);
    B = double(B);

    % Общая линейная шкала, иначе edge() считает порог по-разному.
    lo = min([0;A(:);B(:)]);
    hi = max([255;A(:);B(:)]);

    Ea = edge((A-lo)/(hi-lo),'Sobel');
    Eb = edge((B-lo)/(hi-lo),'Sobel');

    Sa = fft2(double(Ea));
    Sb = fft2(double(Eb),h,w);
    Sr = Sa.*conj(Sb);
    R = real(ifft2(Sr));
end

function [x,y] = FindPeak(R,templateSize)
% Положение максимума без циклического переноса через границу карты.
    hv = size(R,1)-templateSize(1)+1;
    wv = size(R,2)-templateSize(2)+1;
    assert(hv>0 && wv>0,'Кадр превышает размер карты.');

    valid = R(1:hv,1:wv);
    [~,index] = max(valid(:));
    [y,x] = ind2sub(size(valid),index);
end

function DrawLocation(A,B,x,y)
% Показывает найденный кадр на карте.
    [h,w] = size(B);
    C = A;
    C(y:y+h-1,x:x+w-1) = min(255,max(0,B*1.2+50));

    imshow(C,[0 255]);
    hold on;
    rectangle('Position',[x-0.5,y-0.5,w,h],'EdgeColor','r','LineWidth',1.5);
    hold off;
end

function SaveFig(h,name)
% saveas с повторами и закрытием рисунка (экономия памяти).
% Windows иногда на мгновение блокирует файл, например если рисунок
% открыт в просмотрщике изображений.
    for attempt = 1:5
        try
            saveas(h,name);
            close(h);
            return;
        catch
            pause(0.5);
        end
    end
    saveas(h,name);      % последняя попытка: если не выйдет, ошибка будет видна
    close(h);
end

function ShowField(R,x,y,txt,factor)
% Поле корреляционной функции: пик тёмный, нулевой фон светлый.
% Прореживание берётся по максимуму, чтобы одиночный пик не потерялся.
    if nargin < 5
        factor = 4;
    end
    S = -R/max(abs(R(:))+eps);         % пик = -1, нулевой фон = 0
    S = BlockMax(S,factor);

    imshow(S,[-1 0.15]);    % нулевой фон - светло-серый, пик - тёмный
    box on;
    hold on;
    plot((x-1)/factor+1,(y-1)/factor+1,'r+','MarkerSize',8,'LineWidth',1.2);
    hold off;
    title(txt,'Interpreter','none');
end

function Sd = BlockMax(S,factor)
% Прореживание изображения по максимуму в блоке factor x factor.
    if factor <= 1
        Sd = S;
        return;
    end
    [H,W] = size(S);
    Hn = floor(H/factor);
    Wn = floor(W/factor);
    S  = S(1:Hn*factor,1:Wn*factor);
    Sd = reshape(max(max(reshape(S,factor,Hn,factor,Wn),[],1),[],3),Hn,Wn);
end

function ReportComparison(names,E,strength,threshold,label)
% Сравнение по первому превышению допустимой ошибки.
    score = inf(1,numel(names));

    for k = 1:numel(names)
        index = find(E(:,k)>threshold,1,'first');
        if ~isempty(index)
            score(k) = strength(index);
        end
    end

    strongest = find(score==max(score));
    weakest   = find(score==min(score));

    fprintf('%s - наибольшая устойчивость: %s\n', ...
            label,strjoin(names(strongest),'; '));
    fprintf('%s - наименьшая устойчивость: %s\n', ...
            label,strjoin(names(weakest),'; '));
end
