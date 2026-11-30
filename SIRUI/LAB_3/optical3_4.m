clear; close all; clc;

imgPath = fullfile(getenv('USERPROFILE'), 'Desktop', '5_angle.png');
A0 = imread(imgPath);
[h, w, p] = size(A0);
if p == 3, A0 = rgb2gray(A0); end
E = edge(im2double(A0), 'Sobel');

RMAX = round(sqrt(w^2 + h^2)) + 2;
FMAX = 360;
H    = zeros(RMAX, FMAX);
Xmin = ones(RMAX, FMAX) * w;
Ymin = ones(RMAX, FMAX) * h;
Xmax = zeros(RMAX, FMAX);
Ymax = zeros(RMAX, FMAX);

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
                    H(R,f) = H(R,f) + 1;
                    Xmin(R,f) = min(Xmin(R,f), x);
                    Ymin(R,f) = min(Ymin(R,f), y);
                    Xmax(R,f) = max(Xmax(R,f), x);
                    Ymax(R,f) = max(Ymax(R,f), y);
                end
            end
        end
    end
end
toc
fprintf('线段检测 Hough 完成\n');

figure, imshow(-H, []), title('参数空间（线段）');

B = 255 * ones(h, w, 'uint8');     
d = 6;

for pass = 1:5
    [~, idx] = max(H(:));
    [Rbest, Fbest] = ind2sub(size(H), idx);
    rho = Rbest - 1;
    phi = Fbest;
    
    xmin = Xmin(Rbest, Fbest);
    xmax = Xmax(Rbest, Fbest);
    ymin = Ymin(Rbest, Fbest);
    ymax = Ymax(Rbest, Fbest);
    
    if abs(sin_table(phi)) > 1/sqrt(2)
        for x = xmin:xmax
            y = (rho - x*cos_table(phi)) / sin_table(phi);
            y = round(y);
            if y >= 1 && y <= h
                B(y, x) = 0;
            end
        end
    else
        for y = ymin:ymax
            x = (rho - y*sin_table(phi)) / cos_table(phi);
            x = round(x);
            if x >= 1 && x <= w
                B(y, x) = 0;
            end
        end
    end
    

    r1 = max(1, Rbest-d); r2 = min(RMAX, Rbest+d);
    c1 = max(1, Fbest-d); c2 = min(FMAX, Fbest+d);
    H(r1:r2, c1:c2) = 0;
end

figure, imshow(B), title('检测到的线段（白底）');

A_u8 = uint8(A0);
R = bitor(A_u8, imcomplement(B));
G = bitand(A_u8, B);
Bl= bitand(A_u8, B);
C = cat(3, R, G, Bl);

figure, imshow(C), title('线段叠加在原图上（红色）');