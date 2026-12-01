function H = FindGHT2(A,B)
%FindGHT2 Обобщённое преобразование Хафа с направлением градиента.
%   H = FindGHT2(A,B) - как FindGHT, но для каждой точки контура карты
%   перебираются только точки контура кадра, направление градиента которых
%   отличается не более чем на epsDeg = 5 градусов (фильтр Собеля 3x3).
%   A - карта, B - кадр.

epsDeg = 5;   % допуск по направлению градиента, град

[h,w]   = size(A);
[hb,wb] = size(B);

H = zeros(h,w);

% контуры
Ca = edge(A,'Sobel');
Cb = edge(B,'Sobel');

% направления градиента
[~,gammaA] = imgradient(A,'Sobel');
[~,gammaB] = imgradient(B,'Sobel');

% списки точек контура
[y,x]   = find(Ca==1);
[y1,x1] = find(Cb==1);
n  = length(x);
n1 = length(x1);
if n==0 || n1==0
    return;
end

% списки направлений градиента в точках контура
ga = zeros(size(x));
for i = 1:n, ga(i) = gammaA(y(i),x(i)); end
gb = zeros(size(x1));
for i = 1:n1, gb(i) = gammaB(y1(i),x1(i)); end

% угол 180 и -180 - одно направление; приводим углы к диапазону [-180,180)
ga = mod(ga+180,360)-180;
gb = mod(gb+180,360)-180;

% сортируем точки кадра по возрастанию направления градиента
if n1>1, QSort(1,n1); end
% проверка сортировки
assert(all(diff(gb)>=0),'Точки кадра отсортированы неверно.');
assert(gb(1)>=-180 && gb(end)<180,'Направления градиента вне [-180,180).');

% закладки на подсписки: Q(b) - номер первого элемента с углом из [b-181,b-180)
N = 360;
Q = zeros(N+1,1);
Q(1) = 1;
j = 1;
for b = 1:N
    while j<=n1 && gb(j)<b-181
        j = j+1;
    end
    Q(b) = j;
end
Q(N+1) = n1+1;
% проверка закладок
assert(Q(1)==1 && all(diff(Q)>=0) && Q(end)==n1+1,'Закладки заполнены неверно.');

% голосование: для точки карты перебираем только близкие по направлению точки кадра
for i = 1:n
    q = round(ga(i)+181);                 % закладка "своего" подсписка
    for k = -epsDeg:epsDeg
        b = mod(q+k-1,360)+1;             % соседние подсписки, mod - через +-180
        for j = Q(b):Q(b+1)-1
            dx = x(i)-x1(j)+1;
            dy = y(i)-y1(j)+1;
            if (dx>=1)&&(dy>=1)&&(dx<=w-wb+1)&&(dy<=h-hb+1)
                H(dy,dx) = H(dy,dx)+1;
            end
        end
    end
end

    function QSort(a,b)
        % быстрая сортировка по возрастанию gb; x1,y1 переставляются вместе с gb
        L = a; R = b;
        m = gb(round((a+b)/2));
        while L<=R
            while gb(L)<m, L = L+1; end
            while gb(R)>m, R = R-1; end
            if L<=R
                t = gb(L); gb(L) = gb(R); gb(R) = t;
                t = x1(L); x1(L) = x1(R); x1(R) = t;
                t = y1(L); y1(L) = y1(R); y1(R) = t;
                L = L+1;
                R = R-1;
            end
        end
        if a<R, QSort(a,R); end
        if L<b, QSort(L,b); end
    end

end
