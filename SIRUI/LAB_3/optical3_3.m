clear; close all; clc;

imgPath = fullfile(getenv('USERPROFILE'), 'Desktop', '5_angle.png');
A0 = imread(imgPath);
[h, w, p] = size(A0);
if p == 3, A0 = rgb2gray(A0); end
A = A0;
E = edge(im2double(A0), 'Sobel');

RMAX = round(sqrt(w^2 + h^2)) + 2;
FMAX = 360;
H = zeros(RMAX, FMAX);

phi = 1:FMAX;
cos_table = cosd(phi);
sin_table = sind(phi);

tic
for x = 1:w
    for y = 1:h
        if E(y,x)
            for f = 1:FMAX
                rho = x * cos_table(f) + y * sin_table(f);
                R = round(rho) + 1;
                if R >= 1 && R <= RMAX
                    H(R, f) = H(R, f) + 1;
                end
            end
        end
    end
end
toc
fprintf('法线形式 Hough 完成\n');

figure, imshow(-H, []), title('参数空间 <ρ,φ>（正弦峰）');


A_draw = A0;
d = 6;

for pass = 1:5
    [~, idx] = max(H(:));
    [Rbest, Fbest] = ind2sub(size(H), idx);
    rho = Rbest - 1;
    phi = Fbest;
    
    if abs(sin_table(phi)) > 1/sqrt(2)         
        for x = 1:w
            y = (rho - x*cos_table(phi)) / sin_table(phi);
            y = round(y);
            if y >= 1 && y <= h
                A_draw(y, x) = 0;
            end
        end
    else                                        
        for y = 1:h
            x = (rho - y*sin_table(phi)) / cos_table(phi);
            x = round(x);
            if x >= 1 && x <= w
                A_draw(y, x) = 0;
            end
        end
    end
    
    r1 = max(1, Rbest-d); r2 = min(RMAX, Rbest+d);
    c1 = max(1, Fbest-d); c2 = min(FMAX, Fbest+d);
    H(r1:r2, c1:c2) = 0;
end

figure, imshow(A_draw), title('法线形式检测到的全部直线');