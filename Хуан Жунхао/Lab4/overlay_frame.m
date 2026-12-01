function Aov = overlay_frame(A, B, y, x, offset)
% 中文：将帧 B 叠加到地图 A 的 (y,x) 位置。
% Русский: Наложить кадр B на карту A в позицию (y,x).
Aov = A;
[hA, wA] = size(A);
[hB, wB] = size(B);

y = max(1, min(y, hA));
x = max(1, min(x, wA));

y2 = min(y + hB - 1, hA);
x2 = min(x + wB - 1, wA);
if y2 < y || x2 < x
    return;
end

Aov(y:y2, x:x2) = B(1:y2-y+1, 1:x2-x+1) + offset;
end