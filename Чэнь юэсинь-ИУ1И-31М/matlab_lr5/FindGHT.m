function [H,info]=FindGHT(A,B)
%FINDGHT 无梯度约束的完整点对投票，不以FFT替代。
if ~isstruct(A), A=ght_features(A); end
if ~isstruct(B), B=ght_features(B); end
nh=A.size(1)-B.size(1)+1; nw=A.size(2)-B.size(2)+1;
assert(nh>0 && nw>0,'模板不能大于地图。');
H=zeros(nh,nw); xa=A.x; ya=A.y; xb=B.x; yb=B.y;
for i=1:numel(xa)
    for j=1:numel(xb)
        % 差值是零起点位移；+1转换为MATLAB的一起点左上角坐标。
        x=xa(i)-xb(j)+1; y=ya(i)-yb(j)+1;
        if x>=1 && x<=nw && y>=1 && y<=nh, H(y,x)=H(y,x)+1; end
    end
end
info=struct('mapPoints',numel(xa),'templatePoints',numel(xb), ...
    'allPairs',double(numel(xa))*numel(xb));
end
