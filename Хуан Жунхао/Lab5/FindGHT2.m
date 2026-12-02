function [H,pairs] = FindGHT2(A,B)
% Vote only for edge pairs with circular angular distance <= 5 degrees.
[h,w]=size(A);
[y,x]=find(edge(A,'Sobel'));
[v,u]=find(edge(B,'Sobel'));
[~,ga]=imgradient(A,'Sobel');
[~,gb]=imgradient(B,'Sobel');
ga=mod(ga(sub2ind(size(A),y,x))+180,360);
g=mod(gb(sub2ind(size(B),v,u))+180,360);
if numel(g)>1, qsort(1,numel(g)); end
Q=ones(361,1);
j=1;
for k=2:361
    while j<=numel(g) && g(j)<k-1, j=j+1; end
    Q(k)=j;
end
assert(issorted(g) && all(diff(Q)>=0) && Q(end)==numel(g)+1);
H=zeros(h,w); pairs=0;
for i=1:numel(x)
    lo=floor(ga(i)-5); hi=floor(ga(i)+5);
    % The interval spans at most two runs of consecutive buckets.
    if lo<0
        ranges=[Q(lo+361),Q(361)-1; Q(1),Q(hi+2)-1];
    elseif hi>=360
        ranges=[Q(lo+1),Q(361)-1; Q(1),Q(hi-358)-1];
    else
        ranges=[Q(lo+1),Q(hi+2)-1];
    end
    for k=1:size(ranges,1)
        for j=ranges(k,1):ranges(k,2)
            if abs(mod(g(j)-ga(i)+180,360)-180)>5, continue; end
            pairs=pairs+1;
            dx=x(i)-u(j); dy=y(i)-v(j);
            if dx>=0 && dy>=0 && dx<w && dy<h
                H(dy+1,dx+1)=H(dy+1,dx+1)+1;
            end
        end
    end
end
    function qsort(a,b)
        l=a; r=b; p=g(floor((a+b)/2));
        while l<=r
            while g(l)<p, l=l+1; end
            while g(r)>p, r=r-1; end
            if l<=r
                g([l r])=g([r l]); u([l r])=u([r l]); v([l r])=v([r l]);
                l=l+1; r=r-1;
            end
        end
        if a<r, qsort(a,r); end
        if l<b, qsort(l,b); end
    end
end
