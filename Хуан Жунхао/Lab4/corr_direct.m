function R = corr_direct(A, B, step)
% 中文：直接二维相关，仅建议用于小图演示。
% Русский: Прямая двумерная корреляция, только для малых изображений.
if nargin < 3, step = 1; end

A = double(A); B = double(B);
[hA, wA] = size(A);
[hB, wB] = size(B);

R = zeros(hA, wA);
for y = 1:step:(hA - hB + 1)
    fprintf('直接法当前行 / Прямой метод, строка: %d / %d\n', y, hA - hB + 1);
    for x = 1:step:(wA - wB + 1)
        patch = A(y:y+hB-1, x:x+wB-1);
        R(y,x) = sum(patch(:) .* B(:));
    end
end
end