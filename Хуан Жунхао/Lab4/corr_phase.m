function R = corr_phase(A, B)
% 中文：相位相关，去除交叉谱振幅。
% Русский: Фазовая корреляция без амплитуды кросс-спектра.
A = double(A); B = double(B);
[hA, wA] = size(A);

Sa = fft2(A);
Sb = fft2(B, hA, wA);
Sr = Sa .* conj(Sb);
Sr = Sr ./ (abs(Sr) + eps);   % 中文：只保留相位 / Только фаза.
R  = real(ifft2(Sr));
end