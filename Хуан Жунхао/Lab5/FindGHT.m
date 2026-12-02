function [H,pairs] = FindGHT(A,B)
% Vote for every pair of Sobel edge points.
[h,w] = size(A);
[y,x] = find(edge(A,'Sobel'));
[v,u] = find(edge(B,'Sobel'));
H = zeros(h,w);
pairs = numel(x)*numel(u);
for j = 1:numel(u)
    for i = 1:numel(x)
        dx=x(i)-u(j); dy=y(i)-v(j);
        if dx>=0 && dy>=0 && dx<w && dy<h
            H(dy+1,dx+1)=H(dy+1,dx+1)+1;
        end
    end
end
end
