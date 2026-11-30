function P=ght_features(A)
%GHT_FEATURES 一次提取边缘坐标与有向梯度，允许缓存地图特征。
validateattributes(A,{'numeric','logical'},{'2d','nonempty','finite','real'});
A=double(A); lo=min(A(:)); span=max(A(:))-lo;
if span>0, I=(A-lo)/span; else, I=zeros(size(A)); end
E=edge(I,'Sobel'); [~,g]=imgradient(I,'Sobel');
[y,x]=find(E);
P=struct('size',size(A),'x',x,'y',y,'angle',mod(g(E)+180,360)-180);
end
