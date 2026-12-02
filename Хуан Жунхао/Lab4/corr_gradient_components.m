function R = corr_gradient_components(A, B)
% 中文：分量梯度相关：F(GAx)F*(GBx)+F(GAy)F*(GBy)。
% Русский: Покомпонентная градиентная корреляция.
A = double(A); B = double(B);
[hA, wA] = size(A);

[GxA, GyA] = imgradientxy(A, 'Sobel');
[GxB, GyB] = imgradientxy(B, 'Sobel');

Sr = fft2(GxA) .* conj(fft2(GxB, hA, wA)) + ...
     fft2(GyA) .* conj(fft2(GyB, hA, wA));

R = real(ifft2(Sr));
end