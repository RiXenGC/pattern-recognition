% ЛАБОРАТОРНАЯ РАБОТА N 5
% Поиск объекта методами обобщённого преобразования Хафа.
%
% Скрипт выполняет "Ход работы" из задания:
%   часть 1 - ОПХ без использования направления градиента;
%   часть 2 - ОПХ с использованием направления градиента;
%   часть 3 - исследование ОПХ по повороту, масштабу и уровню шума.
%
% В текущей папке должны находиться файлы concordorthophoto.png,
% westconcordorthophoto.png, FindGHT.m, FindGHT2.m.

close all;

% карта и кадр
A = im2double(imread('concordorthophoto.png'));
B = im2double(imread('westconcordorthophoto.png'));
[hb,wb] = size(B);

% заведомо верное положение кадра на карте (верхний левый пиксель)
trueXY = [222,914];

%% Часть 1. ОПХ без использования направления градиента
fprintf('Часть 1: перебор всех пар точек контура...\n');
tic;
H1 = FindGHT(A,B);
t1 = toc;
[peak1,xy1] = FindMax(H1);
fprintf('  положение (%d,%d), отклик %d, время %.3f с\n', ...
    xy1(1),xy1(2),peak1,t1);
ShowResult(H1,A,xy1,size(B),'Часть 1: ОПХ без направления градиента');

%% Часть 2. ОПХ с использованием направления градиента
fprintf('Часть 2: перебор по направлению градиента (eps = 5 град)...\n');
tic;
H2 = FindGHT2(A,B);
t2 = toc;
[peak2,xy2] = FindMax(H2);
fprintf('  положение (%d,%d), отклик %d, время %.3f с\n', ...
    xy2(1),xy2(2),peak2,t2);
ShowResult(H2,A,xy2,size(B),'Часть 2: ОПХ с направлением градиента');

%% Часть 3. Исследование обобщённого преобразования Хафа
% Граничные характеристики: первое превышение порога ошибки от номинала
% принимается за критическое значение фактора.
errLimit = 10;      % порог "большой" ошибки положения, пикселей

rng(5,'twister');   % воспроизводимость опыта с шумом

angles = -10:1:10;        % угол поворота кадра, град
scales = 0.8:0.02:1.2;    % масштаб кадра
noises = 0:0.05:1.5;      % СКО аддитивного шума

factors = {angles,scales,noises};
titles  = {'поворот','масштаб','шум'};
xlabels = {'Угол поворота, град','Масштаб','СКО шума'};
nominal = [0,1,0];

for f = 1:numel(factors)
    values = factors{f};
    m = numel(values);
    err  = zeros(m,1);    % ошибка без коррекции
    errW = zeros(m,1);    % ошибка после усреднения ПП по окну 7x7

    for k = 1:m
        v = values(k);
        switch f
            case 1
                Bt = imrotate(B,v,'bilinear','crop');
            case 2
                cx = (wb+1)/2; cy = (hb+1)/2;
                T = affine2d([v 0 0; 0 v 0; cx*(1-v) cy*(1-v) 1]);
                Bt = imwarp(B,T,'linear', ...
                    'OutputView',imref2d(size(B)),'FillValues',0);
            case 3
                Bt = min(max(B+v*randn(size(B)),0),1);
        end

        H = FindGHT2(A,Bt);
        [~,p] = FindMax(H);
        err(k) = norm(p-trueXY);

        Hw = imfilter(H,ones(7));        % R1 = imfilter(R,ones(7))
        [~,p] = FindMax(Hw);
        errW(k) = norm(p-trueXY);
    end

    figure('Name',['Часть 3: ' titles{f}]);
    h = plot(values,err,'-o',values,errW,'-s','LineWidth',1);
    grid on;
    xlabel(xlabels{f});
    ylabel('Ошибка положения, пикселей');
    yline(errLimit,'k--','Порог ошибки');
    legend(h,{'без коррекции','усреднение по окну 7x7'},'Location','best');
    title(['Зависимость ошибки от фактора: ' titles{f}]);

    fprintf('Часть 3, %s (порог %g пикс):\n',titles{f},errLimit);
    ReportCritical(values,{err,errW},{'без коррекции','окно 7x7'}, ...
        nominal(f),errLimit);
end

fprintf('Готово.\n');

%% Локальные функции скрипта

function [value,xy] = FindMax(H)
%FindMax максимальный отклик пространства поиска и его координаты
[value,idx] = max(H(:));
[y,x] = ind2sub(size(H),idx);
xy = [x,y];
end

function ShowResult(H,A,xy,frameSize,figName)
%ShowResult пространство поиска и найденное положение кадра на карте
figure('Name',figName);
subplot(1,2,1);
imagesc(H); axis image; colorbar;
title('Пространство поиска'); xlabel('x'); ylabel('y');
subplot(1,2,2);
imshow(A); hold on;
rectangle('Position',[xy(1),xy(2),frameSize(2)-1,frameSize(1)-1], ...
    'EdgeColor','r','LineWidth',2);
title(sprintf('Найденное положение: x = %d, y = %d',xy(1),xy(2)));
end

function ReportCritical(values,errs,names,nominal,limit)
%ReportCritical критические значения фактора (первое превышение порога)
[~,order] = sort(abs(values-nominal));
dv = values(order)-nominal;
for dir = [-1,1]
    idx = order(dir*dv>1e-9);        % индексы по возрастанию |фактор-номинал|
    if isempty(idx), continue; end
    for m = 1:numel(errs)
        e = errs{m};
        crit = NaN;
        for i = idx(:)'
            if e(i)>limit
                crit = values(i);
                break;
            end
        end
        if isnan(crit)
            fprintf('  %-14s направление %+d: порог не превышен\n',names{m},dir);
        else
            fprintf('  %-14s направление %+d: критическое значение %g\n', ...
                names{m},dir,crit);
        end
    end
end
end
