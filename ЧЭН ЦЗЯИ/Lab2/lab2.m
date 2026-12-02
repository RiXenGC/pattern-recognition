clear
close all
%% Часть 1. Бинаризация, фильтрация, разметка.

A = imread('rice.png'); figure, imshow(A), title('rice.png');

A1=A(1:180,:); %верхняя часть
A2=A(181:end,:); %нижняя часть
L1=graythresh(A1); %порог для верхней части
L2=graythresh(A2); %порог для нижней части
B1=im2bw(A1,L1); %бинаризация верхней части
B2=im2bw(A2,L2); %бинаризация нижней части
% Склеим результат:
B=zeros(size(A)); %создаём матрицу результата, куда будем копировать части
B(1:180,:)=B1; %копируем верхнюю часть
B(181:end,:)=B2; %копируем нижнюю часть
figure,imshow(B),title('бинаризация по частям');

C = medfilt2(B);
se = ones(3,3);
C = imopen(C,se);
C = imclose(C,se);
C = bwareaopen(C,20);
figure;imshow(C);title('Отфильтрованное изображение');

[L, num] = bwlabel(C);
figure,imshow(L,[]),title('разметка')
fprintf('Общее количество зёрен = %d\n', num);

number=10; findnumber=number*5; findrice=zeros(size(L)); findrice(find(L==50))=1; figure,imshow(findrice),title('Деталь 50');

stats = regionprops(L, 'Area');  areas = [stats.Area];  medianArea = median(areas);  merged = find(areas > 1.5 * medianArea);  fprintf('Возможные склеенные объекты:\n'); disp(merged);

M_all = ismember(L, merged);
figure; imshow(M_all); title('Возможные склеенные зёрна');


%% Часть 2. Характеристики бинарных объектов

A = imread('D:\BaiduSyncdisk\cjy\学业\鲍曼\研二上\Распознавание образов\33.png');  figure; imshow(A); title('Исходное изображение');
B = im2bw(A, 0.5);
B = imcomplement(B);

[D,N] = bwlabel(B);
figure;imshow(D,[]);title('Разметка деталей');
fprintf('Количество деталей = %d\n',N);

M0=imread('D:\BaiduSyncdisk\cjy\学业\鲍曼\研二上\Распознавание образов\22.png');
figure,imshow(M0),title('исходное изображение');
M1=im2bw(M0,0.5);
M1=imcomplement(M1);
figure,imshow(M1),title('результат бинаризации');
E=bwperim(M1);
[y,x]=find(M1==1);
xc=mean(x);
yc=mean(y);
M1(round(yc),round(xc))=0;
figure,imshow(B),title('центр масс');
[y,x]=find(E==1);
figure,imshow(E),title('границы');
dx=x-xc;
dy=y-yc;
ro=sqrt(dx.^2+dy.^2);
fi=atan2d(dy,dx);
f=floor(fi)+180+1;
n=length(x);
R=zeros(360,1);
for i=1:n
R(f(i))=max(R(f(i)),ro(i));
end
figure,plot(R),title('Центроидальный профиль');
R=R./mean(R);
figure,bar(R),title('Нормированный центроидальный профиль');

Red = ones(size(B));  Green = ones(size(B));  Blue = ones(size(B));
for i = 1:N  
    Q = zeros(size(B));  
    Q(D == i) = 1;  
    Q1 = imcomplement(Q);  
    [W,N1] = bwlabel(Q1);  
    W_RGB = label2rgb(W);  
    figure; subplot(2,1,1);imshow(Q,[]); title(sprintf('Объект N%d',i));  
    subplot(2,1,2); imshow(W_RGB,[]);  
    title(sprintf('Разметка инвертированного изображения N%d',i));  
    if N1 == 5  
        fprintf('Объект %d имеет четыре отверстия\n',i);  
        Red = Red - Q;  
        Blue = Blue - Q;  
    elseif N1 == 1  
        fprintf('Объект %d не имеет отверстий\n',i);  
        Ri = CentProf(Q);  
        E=norm(Ri-R);  
        fprintf('Объект %d: E = %g\n',i,E);  
        if E < 4  
            fprintf('Объект %d распознан как пятиугольник\n',i);  
            Green = Green - Q;  
            Blue = Blue - Q;  
        else
            fprintf('Объект %d не является пятиугольником\n',i);
            Red = Red - Q;
            Green = Green - Q;
            Blue = Blue - Q;
        end
    else
        fprintf('Объект %d - другая деталь\n',i);
        Red = Red - Q;
        Green = Green - Q;
        Blue = Blue - Q;
    end
end
Result = cat(3,Red,Green,Blue);
figure;imshow(Result); title('Результат распознавания');

%% CentProf

function [ R ] = CentProf( B )
%CentProf строит нормированный центроидальный профиль объекта
%B-бинаризованное изображение
E=bwperim(B);
[y,x]=find(B==1);
xc=mean(x);
yc=mean(y);
[y,x]=find(E==1);
dx=x-xc;
dy=y-yc;
ro=sqrt(dx.^2+dy.^2);
fi=atan2d(dy,dx);
f=floor(fi)+180+1;
n=length(x);
R=zeros(360,1);
for i=1:n
R(f(i))=max(R(f(i)),ro(i));
end
R=R./mean(R);
end

