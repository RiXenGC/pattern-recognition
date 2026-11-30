function test_lr4
% Numerical checks use independent direct summation and known translations.
rng(41); A=randn(17,19); B=randn(5,4);
D=DirectCorr(A,B,inf,false); F=FindCorr(A,B);
assert(max(abs(D(:)-reshape(F(1:13,1:16),[],1)))<1e-10);
methods={'raw','phase','gradient','gradient_xy','contour'};
A=255*rand(90,100); B=A(26:65,34:73);
for k=1:numel(methods)
    [R,c]=SpectralCorr(A,B,methods{k});
    V=R(1:51,1:61); [~,i]=max(V(:)); [y,x]=ind2sub(size(V),i);
    assert(x==34&&y==26,'Known crop not recovered');
    Q=SpectralCorr(A,B,methods{k},c); assert(max(abs(R(:)-Q(:)))<1e-8);
    Z=SpectralCorr(zeros(10),zeros(3),methods{k});
    assert(all(isfinite(Z(:)))&&all(Z(:)==0));
end
% Equal-size periodic shift: phase correlation has an exact unit impulse.
A=rand(31,33); B=circshift(A,[-7,-9]); R=PhaseCorr(A,B);
[v,i]=max(R(:)); [y,x]=ind2sub(size(R),i);
assert(x==10&&y==8&&abs(v-1)<1e-10);
% Last valid placement and uint8 arithmetic must not overflow.
A=uint8(randi([0,255],7,8)); B=A(5:7,6:8);
D=DirectCorr(A,B,inf,false); R=FindCorr(A,B);
assert(abs(D(end,end)-R(5,6))<1e-8);
fprintf('PASS: direct/FFT, known locations (all 5 methods), cache, zero spectra, shift, borders, uint8.\n');
end
