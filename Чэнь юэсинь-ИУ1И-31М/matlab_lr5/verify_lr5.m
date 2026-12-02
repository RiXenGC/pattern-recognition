function checks=verify_lr5()
% 独立暴力遍历作为基准，检查空组、角度环绕、重复角度及图像边界。
rng(5); A=struct('size',[40 50],'x',randi(50,120,1),'y',randi(40,120,1), ...
    'angle',360*rand(120,1)-180);
B=struct('size',[10 12],'x',randi(12,30,1),'y',randi(10,30,1), ...
    'angle',360*rand(30,1)-180);
A.angle(1:5)=[179;-179;0;5;-5]; B.angle(1:5)=[-179;179;0;0;0];
R=zeros(31,39);
for i=1:numel(A.x)
    for j=1:numel(B.x)
        x=A.x(i)-B.x(j)+1; y=A.y(i)-B.y(j)+1;
        d=abs(mod(A.angle(i)-B.angle(j)+180,360)-180);
        if d<=5+1e-10 && x>=1 && x<=39 && y>=1 && y<=31, R(y,x)=R(y,x)+1; end
    end
end
H=FindGHT2(A,B); assert(isequal(H,R),'分组投票与暴力参考不一致。');
empty=B; empty.x=[]; empty.y=[]; empty.angle=[];
H=FindGHT2(A,empty); assert(~any(H(:)),'空模板边缘处理失败。');
A=rand(40,50); B=A(1:10,1:12);
H=FindGHT(A,B); R=spectral_corr(A,B,'contour');
err=max(abs(H(:)-R(:))); assert(err<1e-8,'GHT与轮廓频谱相关不一致。');
P=struct('size',[10 12],'x',1,'y',1,'angle',179);
Q=struct('size',[2 3],'x',1,'y',1,'angle',-179);
H=FindGHT2(P,Q); assert(H(1,1)==1,'零位移或角度环绕失败。');
P.x=10; P.y=9; H=FindGHT2(P,Q); assert(H(9,10)==1,'末端有效位置遗漏。');
checks=struct('passed',true,'maxFFTError',err);
fprintf('Independent checks passed; FFT equivalence error %.3g\n',err);
end
