function R = corr_contour(A, B)
% 中文：轮廓相关，使用 Canny 边缘。
% Русский: Контурная корреляция с использованием Canny.
A = double(A); B = double(B);
[hA, wA] = size(A);

EA = double(edge(A, 'Canny'));
EB = double(edge(B, 'Canny'));

Sa = fft2(EA);
Sb = fft2(EB, hA, wA);
R  = real(ifft2(Sa .* conj(Sb)));
end