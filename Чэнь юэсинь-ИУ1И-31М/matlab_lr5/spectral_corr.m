function R=spectral_corr(A,B,method)
%SPECTRAL_CORR 实验4的五种频谱方法，独立实现，无外部实验文件依赖。
% 若仅提供地图和方法，返回缓存；缓存输入时只计算模板频谱。
if nargin==2 && ischar(B)
    F=features(A,B); S=cellfun(@fft2,F,'UniformOutput',false);
    R=struct('size',size(A),'spectra',{S},'method',B); return;
end
if ~isstruct(A), A=spectral_corr(A,method); end
F=features(B,A.method); h=A.size(1); w=A.size(2);
S=A.spectra{1}.*conj(fft2(F{1},h,w));
for k=2:numel(F), S=S+A.spectra{k}.*conj(fft2(F{k},h,w)); end
if strcmp(A.method,'phase')
    mag=abs(S); use=mag>max(mag(:))*1e-12;
    S(use)=S(use)./mag(use); S(~use)=0;
end
R=real(ifft2(S)); R=R(1:h-size(B,1)+1,1:w-size(B,2)+1);
end
function F=features(A,method)
A=double(A);
switch method
    case {'spectral','phase'}, F={A};
    case 'gradient', F={imgradient(A/255,'Sobel')};
    case 'gradientxy', [gx,gy]=imgradientxy(A/255,'Sobel'); F={gx,gy};
    case 'contour'
        P=ght_features(A); E=false(size(A)); E(sub2ind(size(A),P.y,P.x))=true; F={double(E)};
    otherwise, error('未知频谱方法。');
end
end
