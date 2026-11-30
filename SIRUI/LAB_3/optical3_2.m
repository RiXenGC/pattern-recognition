clear; close all; clc;


imgPath = fullfile(getenv('USERPROFILE'), 'Desktop', '5_angle.png');
A0 = imread(imgPath);
[h, w, p] = size(A0);
if p == 3, A0 = rgb2gray(A0); end
A = A0;                             
E = edge(im2double(A0), 'Sobel');


KMAX = 1000;
BMAX = 1000;
H = zeros(KMAX, BMAX);

kmax = 5;
bmax = max(h, w) * 1.5;             


k_factor = (2*kmax) / (KMAX-1);
b_factor = (2*bmax) / (BMAX-1);

tic
for x = 1:w
    for y = 1:h
        if E(y,x)
            for KI = 1:KMAX
                k  = (KI-1)*k_factor - kmax;
                b  = -x*k + y;
                BI = round( (b + bmax)/b_factor ) + 1;
                if BI >= 1 && BI <= BMAX
                    H(KI, BI) = H(KI, BI) + 1;
                end
            end
        end
    end
end
toc
fprintf('标准形式 Hough 完成\n');

figure, imshow(-H, []), title('参数空间 <k,b>（蝴蝶峰）');

A_draw = A0;
d = 8;                              
for pass = 1:4
    [Hbest, idx] = max(H(:));
    [KIbest, BIbest] = ind2sub(size(H), idx);
    
    kbest = (KIbest-1)*k_factor - kmax;
    bbest = (BIbest-1)*b_factor - bmax;
    

    for x = 1:w
        y = round(kbest*x + bbest);
        if y >= 1 && y <= h
            A_draw(y, x) = 0;
        end
    end
    
    r1 = max(1, KIbest-d); r2 = min(KMAX, KIbest+d);
    c1 = max(1, BIbest-d); c2 = min(BMAX, BIbest+d);
    H(r1:r2, c1:c2) = 0;
end

figure, imshow(A_draw), title('标准形式检测到的直线（通常缺垂直边）');