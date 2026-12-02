function R = corr_gradient_mag(A, B)
% 中文：梯度模相关；俄语：Корреляция модуля градиента.
A = double(A); B = double(B);
[hA, wA] = size(A);

Ga = imgradient(A, 'Sobel');
Gb = imgradient(B, 'Sobel');

Sa = fft2(Ga);
Sb = fft2(Gb, hA, wA);
R  = real(ifft2(Sa .* conj(Sb)));
end