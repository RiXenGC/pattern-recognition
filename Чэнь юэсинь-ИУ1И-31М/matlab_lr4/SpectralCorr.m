function [R, cache] = SpectralCorr(A, B, method, cache)
% Circular spectral correlation. Valid placements occupy R(1:H-h+1,1:W-w+1).
% Optional cache reuses map features/FFT in repeated-frame experiments.
A=double(A); B=double(B);
assert(ismatrix(A)&&ismatrix(B)&&all(size(B)<=size(A)), 'Invalid image sizes');
assert(all(isfinite(A(:)))&&all(isfinite(B(:))), 'Nonfinite image');
if nargin<4 || isempty(cache)
    cache.size=size(A); cache.method=method;
    F=features(A,method); cache.spectra=cell(size(F));
    for k=1:numel(F), cache.spectra{k}=fft2(F{k}); end
end
assert(isequal(cache.size,size(A))&&strcmp(cache.method,method),'Wrong cache');
F=features(B,method); S=zeros(size(A));
for k=1:numel(F)
    S=S+cache.spectra{k}.*conj(fft2(F{k},size(A,1),size(A,2)));
end
if strcmp(method,'phase')
    amplitude=abs(S); mask=amplitude>eps(max(amplitude(:)));
    S(~mask)=0; S(mask)=S(mask)./amplitude(mask);
end
R=real(ifft2(S));
end

function F=features(I,method)
switch method
    case {'raw','phase'}, F={I};
    case 'gradient', F={imgradient(I,'sobel')};
    case 'gradient_xy'
        [gx,gy]=imgradientxy(I,'sobel'); F={gx,gy};
    case 'contour'
        % The appendix specifies Sobel (not Canny). Float range is normalized
        % without clipping: additive brightness changes remain reversible.
        F={double(edge(I/255,'sobel'))};
    otherwise, error('Unknown method: %s',method);
end
end
