function [y, x, Rmax] = find_peak_position(R)
% 中文：查找相关函数最大值位置；俄语：Поиск максимума корреляционной функции.
[Rmax, idx] = max(R(:));
[y, x] = ind2sub(size(R), idx);
end