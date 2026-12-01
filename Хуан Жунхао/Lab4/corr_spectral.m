function R = corr_spectral(A, B)
% 中文：频谱相关 R=F^{-1}[F(A)F*(B)]。
% Русский: Спектральная корреляция R=F^{-1}[F(A)F*(B)].
A = double(A); B = double(B);
[hA, wA] = size(A);

Sa = fft2(A);
Sb = fft2(B, hA, wA);     % 中文：帧补零到地图尺寸 / Кадр дополняется нулями.
Sr = Sa .* conj(Sb);
R  = real(ifft2(Sr));     % 中文：反变换 / Обратное преобразование.
end