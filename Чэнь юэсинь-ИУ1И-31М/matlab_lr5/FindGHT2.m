function [H,info]=FindGHT2(A,B)
%FINDGHT2 快速排序+1度分组书签，精确筛选有向梯度差不超过5度。
% 仅遍历相邻角度组，既处理空组，也环绕处理-180/180度接缝。
if ~isstruct(A), A=ght_features(A); end
if ~isstruct(B), B=ght_features(B); end
nh=A.size(1)-B.size(1)+1; nw=A.size(2)-B.size(2)+1;
assert(nh>0 && nw>0,'模板不能大于地图。');
xa=A.x; ya=A.y; ga=mod(A.angle+180,360)-180;
xb=B.x; yb=B.y; gb=mod(B.angle+180,360)-180;
n=numel(gb); if n>1, quicksort(1,n); end
Q=ones(361,1); j=1;
for b=1:360
    while j<=n && gb(j)<b-181, j=j+1; end
    Q(b)=j;
end
Q(361)=n+1;
assert(all(diff(gb)>=0) && all(diff(Q)>=0),'排序或书签错误。');
H=zeros(nh,nw); candidates=0; accepted=0;
for i=1:numel(xa)
    bin=floor(ga(i)+180)+1;
    for offset=-5:5
        b=mod(bin-1+offset,360)+1;
        for j=Q(b):Q(b+1)-1
            candidates=candidates+1;
            delta=abs(mod(ga(i)-gb(j)+180,360)-180);
            if delta>5+1e-10, continue; end
            accepted=accepted+1;
            x=xa(i)-xb(j)+1; y=ya(i)-yb(j)+1;
            if x>=1 && x<=nw && y>=1 && y<=nh, H(y,x)=H(y,x)+1; end
        end
    end
end
info=struct('mapPoints',numel(xa),'templatePoints',n, ...
    'allPairs',double(numel(xa))*n,'candidatePairs',candidates, ...
    'angleMatchedPairs',accepted,'bookmarks',Q,'sortedAngles',gb, ...
    'sortedX',xb,'sortedY',yb,'toleranceDegrees',5);
    function quicksort(left,right)
        % 原地交换角度及对应坐标，保持数据一一对应。
        L=left; R=right; pivot=gb(floor((left+right)/2));
        while L<=R
            while gb(L)<pivot, L=L+1; end
            while gb(R)>pivot, R=R-1; end
            if L<=R
                t=gb(L); gb(L)=gb(R); gb(R)=t;
                t=xb(L); xb(L)=xb(R); xb(R)=t;
                t=yb(L); yb(L)=yb(R); yb(R)=t;
                L=L+1; R=R-1;
            end
        end
        if left<R, quicksort(left,R); end
        if L<right, quicksort(L,right); end
    end
end
