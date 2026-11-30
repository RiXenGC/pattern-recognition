function results = lr3_run(parts, inputFile, ~)
%LR3_RUN  实验3的完整实现（MATLAB R2021a 或更新版本）。
%
%   results = lr3_run(1:4)           运行全部任务。
%   results = lr3_run(4,'my.png')    在自己的图片上运行第4部分。
%   第三参数为兼容旧调用保留，不再使用；本版本只在命令行与图窗中显示结果，
%   不向磁盘写入任何文件。
%
%   约定：
%     A(y,x)      — 图像矩阵，x 向右，y 向下；
%     角度        — 法线方向，单位为度。
%
%   霍夫变换、峰搜索、线段端点累计均手写，不调用 hough/houghlines。

    %% ---------- 输入参数与图像加载 ----------
    if nargin < 1, parts = 1:4; end
    root = fileparts(mfilename('fullpath'));

    if nargin < 2 || isempty(inputFile)
        inputFile = fullfile(root, 'pentagon.bmp');
        if ~isfile(inputFile), make_demo(inputFile); end
    end

    validateattributes(parts, {'numeric'}, {'integer','>=',1,'<=',4});
    assert(exist('edge','file') == 2, 'Требуется Image Processing Toolbox.');

    [A, map] = imread(inputFile);
    if ~isempty(map), A = im2uint8(ind2gray(A, map)); end
    if size(A, 3) == 3, A = rgb2gray(A); end

    A = im2uint8(A);
    I = im2double(A);
    [h, w] = size(I);
    assert(h >= 7 && w >= 7, 'Входное изображение слишком мало.');

    %% ---------- Sobel 滤波与梯度场 ----------
    Sx = [-1 0 1; -2 0 2; -1 0 1];
    Sy = Sx';

    Dx = imfilter(I, Sx, 'replicate', 'corr');
    Dy = imfilter(I, Sy, 'replicate', 'corr');

    G     = hypot(Dx, Dy);
    gamma = atan2d(Dy, Dx);

    gammaVote = atan2d(imgaussfilt(Dy, 1), imgaussfilt(Dx, 1));

    E = edge(I, 'Sobel');
    assert(nnz(E) > 0, 'Границы не обнаружены; проверьте входное изображение.');

    results = struct( ...
        'inputFile',             inputFile, ...
        'image',                 A, ...
        'edges',                 E, ...
        'gradientMagnitude',     G, ...
        'gradientAngle',         gamma, ...
        'votingGradientAngle',   gammaVote);

    fprintf('MATLAB %s | изображение %d x %d | граничных пикселей %d\n', ...
            version, w, h, nnz(E));

    timings = cell(0, 4);

    %% ==================================================================
    %  第 1 部分 — 边缘检测
    %  ==================================================================
    if ismember(1, parts)
        [Ec, tc] = edge(I, 'Canny');
        [Es, ts] = edge(I, 'Sobel');

        N  = nonmax(G, gamma);
        En = N > ts * max(G(:));

        f = figure('Name', 'Часть 1: границы', ...
                   'Position', [40 50 1250 750]);

        subplot(2,4,1); imshow(A);                title('Исходный пятиугольник');
        subplot(2,4,2); imshow(Dx, []);           title('Собель Dx');
        subplot(2,4,3); imshow(Dy, []);           title('Собель Dy');
        subplot(2,4,4); imshow(1 - G/max(G(:)));  title('Модуль градиента');
        subplot(2,4,5); imshow(gamma, [-180 180]); title('Угол градиента (град)');
        subplot(2,4,6); imshow(~Es);              title('Границы: Собель');
        subplot(2,4,7); imshow(~Ec);              title('Границы: Кэнни');
        subplot(2,4,8); imshow(~En);              title('Ручной NMS + порог');

        T = table([nnz(Es); nnz(Ec); nnz(En)], ...
                  'VariableNames', {'EdgePixels'}, ...
                  'RowNames',      {'Sobel','Canny','ManualNMS'});
        fprintf('\n--- Часть 1: число граничных пикселей ---\n');
        disp(T);
        fprintf('Порог Собеля = %.4g   Пороги Кэнни = [%.4g %.4g]\n', ...
                ts, tc(1), tc(2));

        results.part1 = struct( ...
            'Dx', Dx, 'Dy', Dy, ...
            'sobel', Es, 'canny', Ec, 'manualNMS', En, ...
            'sobelThreshold',  ts, ...
            'cannyThresholds', tc);
    end

    %% ==================================================================
    %  第 2 部分 — 标准霍夫变换  y = k x + b
    %  ==================================================================
    if ismember(2, parts)
        cfg = struct('nk', 1000, 'nb', 1000, 'kmax', 5, 'bmax', 1000);

        H0 = standard_votes(E, cfg, false);
        H  = standard_votes(E, cfg, true);
        assert(isequal(H0, H), ...
               'Аккумулятор до и после оптимизации не совпадает (форма y = kx + b).');

        [peaks, remaining] = standard_peaks(H, cfg, 5);

        lines4 = standard_lines(peaks(1:min(4, height(peaks)), :));
        mask4  = draw_normals(lines4, [h w], false);

        HT = standard_votes(E', cfg, true);
        nearVertical = abs(linspace(-cfg.kmax, cfg.kmax, cfg.nk)) <= 0.15;
        HT(~nearVertical, :) = 0;
        pt = standard_peaks(HT, cfg, 1);

        extra = table( ...
            pt.b ./ hypot(1, pt.k), ...
            atan2d(-pt.k, ones(height(pt), 1)), ...
            pt.votes, ...
            'VariableNames', {'rho','theta','votes'});

        complete = [lines4; extra];
        mask5    = draw_normals(complete, [h w], false);

        f = figure('Name', 'Часть 2: стандартное преобразование Хафа', ...
                   'Position', [60 60 1200 730]);

        subplot(2,2,1);
        imagesc(linspace(-1000,1000,1000), linspace(-5,5,1000), H);
        axis xy; xlabel('b'); ylabel('k');
        title('H(k,b): четыре доминирующие стороны');
        colorbar;

        subplot(2,2,2); imshow(overlay(A, mask4));
        title('Четыре линии: y = kx + b');

        subplot(2,2,3); imshow(overlay(A, mask5));
        title('Вертикальная сторона через x = ky + b');

        fprintf('\n--- Часть 2: первые 5 пиков стандартного преобразования Хафа ---\n');
        disp(peaks);
        fprintf('--- Часть 2: восстановленные 5 прямых (нормальные параметры) ---\n');
        disp(complete);

        [t0, t1] = compare_time( ...
            @() standard_votes(E, cfg, false), ...
            @() standard_votes(E, cfg, true));
        timings(end+1, :) = {'Standard_constant_tables', t0, t1, t0/t1};

        results.part2 = struct( ...
            'H',                    H, ...
            'peaks',                peaks, ...
            'fourLines',            lines4, ...
            'recoveredLines',       complete, ...
            'remainingAccumulator', remaining);
    end

    %% ---------- 法线式参数空间配置 ----------
    cfg = normal_config([h w], false);

    %% ==================================================================
    %  第 3 部分 — 法线式霍夫变换  rho = x cos θ + y sin θ
    %  ==================================================================
    if ismember(3, parts)
        H0 = normal_votes(E, gamma, cfg, false, false, false);
        H  = normal_votes(E, gamma, cfg, true,  false, false);
        assert(isequal(H0, H), ...
               'Аккумулятор до и после оптимизации с таблицами sin/cos не совпадает.');

        L = normal_peaks(H, cfg, 5);

        centered = normal_config([h w], true);
        HC = normal_votes(E, gamma, centered, true, false, false);
        LC = normal_peaks(HC, centered, 5);

        LC.rho = LC.rho + centered.cx*cosd(LC.theta) + ...
                          centered.cy*sind(LC.theta);

        f = figure('Name', 'Часть 3: нормальное преобразование Хафа', ...
                   'Position', [70 70 1200 730]);

        subplot(2,2,1); show_accumulator(H, cfg);
        title('Начало в левом верхнем углу; rho >= 0');

        subplot(2,2,2); imshow(overlay(A, draw_normals(L, [h w], false)));
        title('Пять линий в нормальной форме');

        subplot(2,2,3); show_accumulator(HC, centered);
        title('Центрированное начало; знаковый rho');

        subplot(2,2,4); imshow(overlay(A, draw_normals(LC, [h w], false)));
        title('Центрированные координаты: пять линий');

        fprintf('\n--- Часть 3: первые 5 прямых в нормальной форме (координаты от левого верхнего угла) ---\n');
        disp(L);
        fprintf('--- Часть 3: восстановление в центрированных координатах (пересчитано в координаты исходного изображения) ---\n');
        disp(LC);

        [t0, t1] = compare_time( ...
            @() normal_votes(E, gamma, cfg, false, false, false), ...
            @() normal_votes(E, gamma, cfg, true,  false, false));
        timings(end+1, :) = {'Normal_trig_tables', t0, t1, t0/t1};

        results.part3 = struct( ...
            'H',            H,  ...
            'lines',        L,  ...
            'centeredH',    HC, ...
            'centeredLines', LC);
    end

    %% ==================================================================
    %  第 4 部分 — 线段检测（扩展参数空间）
    %  ==================================================================
    if ismember(4, parts)
        [H, bounds] = normal_votes(E, gammaVote, cfg, true, false, true);

        [Hg, bg]    = normal_votes(E, gammaVote, cfg, true, true,  true);

        L  = normal_peaks(H,  cfg, 5);
        Lg = normal_peaks(Hg, cfg, 5);

        S  = get_segments(L,  bounds, cfg);
        Sg = get_segments(Lg, bg,     cfg);

        mask  = draw_normals(S,  [h w], true);
        maskg = draw_normals(Sg, [h w], true);

        f = figure('Name', 'Часть 4: отрезки', ...
                   'Position', [80 80 1200 730]);

        subplot(2,3,1); imshow(A);              title('Исходное');
        subplot(2,3,2); imshow(~mask);          title('Пять отрезков на чистом полотне');
        subplot(2,3,3); imshow(overlay(A,mask));title('Отрезки красным');
        subplot(2,3,4); show_accumulator(H, cfg);
        title('Полное голосование');
        subplot(2,3,5); show_accumulator(Hg, cfg);
        title('Направление градиента ±10°');
        subplot(2,3,6); imshow(overlay(A, maskg));
        title('Отрезки по направлению градиента');

        fprintf('\n--- Часть 4: 5 отрезков при полном голосовании ---\n');
        disp(S);
        fprintf('--- Часть 4: 5 отрезков при направлении градиента ±10° ---\n');
        disp(Sg);

        [t0, t1] = compare_time( ...
            @() vote_with_bounds(E, gammaVote, cfg, false), ...
            @() vote_with_bounds(E, gammaVote, cfg, true));
        timings(end+1, :) = {'Segments_gradient_10deg', t0, t1, t0/t1};

        assert(all(Hg(:) <= H(:)), ...
               'Голоса в каждой ячейке при ограничении направления должны быть подмножеством полного голосования.');

        results.part4 = struct( ...
            'H',                H,  ...
            'gradientH',        Hg, ...
            'bounds',           bounds, ...
            'segments',         S,  ...
            'gradientSegments', Sg);
    end

    %% ---------- 汇总计时到命令行 ----------
    if ~isempty(timings)
        T = cell2table(timings, 'VariableNames', ...
            {'Method','BaselineSeconds','OptimizedSeconds','Speedup'});
        fprintf('\n--- Сводка ускорения ---\n');
        disp(T);
        results.timings = T;
    end

    fprintf('Готово (результаты только в командной строке и на фигурах).\n');
end


% ======================================================================
%  局部函数
% ======================================================================

function make_demo(filename)
%MAKE_DEMO  生成演示用五边形（仅当输入图不存在时才写盘）。
    vertices = [80 160; 180 50; 300 140; 240 290; 80 260];
    BW = poly2mask(vertices(:,1), vertices(:,2), 340, 360);

    A = uint8(255 * ones(340, 360));
    A(BW) = 0;
    imwrite(repmat(A, 1, 1, 3), filename);
end


function N = nonmax(G, angle)
    [h, w] = size(G);
    N = zeros(h, w);

    for y = 3:h-2
        for x = 3:w-2
            a = mod(angle(y, x), 180);

            if a < 22.5 || a >= 157.5
                p = [0 1];
            elseif a < 67.5
                p = [-1 -1];
            elseif a < 112.5
                p = [-1 0];
            else
                p = [-1 1];
            end

            v = G(y, x);
            if v > G(y+p(1), x+p(2)) && v >= G(y-p(1), x-p(2))
                N(y, x) = v;
            end
        end
    end
end


function H = standard_votes(E, cfg, fast)
    [yy, xx] = find(E);
    H = zeros(cfg.nk, cfg.nb);

    if fast
        ktable = (0:cfg.nk-1) * (2*cfg.kmax) / (cfg.nk-1) - cfg.kmax;
        bscale = (cfg.nb-1) / (2*cfg.bmax);
    end

    for p = 1:numel(xx)
        x = xx(p); y = yy(p);

        for ki = 1:cfg.nk
            if fast
                k   = ktable(ki);
                bin = (y - k*x + cfg.bmax) * bscale + 1;
            else
                k   = (ki-1) * (2*cfg.kmax) / (cfg.nk-1) - cfg.kmax;
                bin = (y - k*x + cfg.bmax) * (cfg.nb-1) / (2*cfg.bmax) + 1;
            end

            bi = floor(bin + 0.5 + 32*eps(max(1, abs(bin))));
            if bi >= 1 && bi <= cfg.nb
                H(ki, bi) = H(ki, bi) + 1;
            end
        end
    end
end


function [P, H] = standard_peaks(H, cfg, count)
    rows = zeros(0, 3);

    for i = 1:count
        [v, idx] = max(H(:));
        if v <= 0, break; end

        [ki, bi] = ind2sub(size(H), idx);
        k = (ki-1) * 2*cfg.kmax / (cfg.nk-1) - cfg.kmax;
        b = (bi-1) * 2*cfg.bmax / (cfg.nb-1) - cfg.bmax;
        rows(end+1, :) = [k b v]; %#ok<AGROW>

        H(max(1, ki-30):min(cfg.nk, ki+30), ...
          max(1, bi-12):min(cfg.nb, bi+12)) = 0;
    end

    P = array2table(rows, 'VariableNames', {'k','b','votes'});
end


function L = standard_lines(P)
    L = table( ...
        P.b ./ hypot(P.k, 1), ...
        atan2d(ones(height(P),1), -P.k), ...
        P.votes, ...
        'VariableNames', {'rho','theta','votes'});
end


function cfg = normal_config(sz, centered)
    if centered
        cfg.cx = (sz(2) + 1) / 2;
        cfg.cy = (sz(1) + 1) / 2;
        d = ceil(hypot((sz(2)-1)/2, (sz(1)-1)/2));
        cfg.rhos   = -d:d;
        cfg.angles = 0:179;
    else
        cfg.cx = 0; cfg.cy = 0;
        cfg.rhos   = 0:ceil(hypot(sz(2), sz(1)));
        cfg.angles = 1:360;
    end

    cfg.nr = numel(cfg.rhos);
    cfg.na = numel(cfg.angles);
    cfg.c  = cosd(cfg.angles);
    cfg.s  = sind(cfg.angles);
end


function [H, B] = normal_votes(E, gamma, cfg, fast, guided, withBounds)
    [yy, xx] = find(E);
    H = zeros(cfg.nr, cfg.na);
    B = struct;

    if withBounds
        B.Xmin =  inf(size(H));  B.Ymin =  inf(size(H));
        B.Xmax = -inf(size(H));  B.Ymax = -inf(size(H));
    end

    for p = 1:numel(xx)
        x = xx(p) - cfg.cx;
        y = yy(p) - cfg.cy;

        if guided
            a = gamma(yy(p), xx(p));
            delta = abs(mod(cfg.angles - a + 90, 180) - 90);
            indices = find(delta <= 10 + 1e-10);
        else
            indices = 1:cfg.na;
        end

        for fi = indices
            if fast
                rho = x*cfg.c(fi) + y*cfg.s(fi);
            else
                rho = x*cosd(cfg.angles(fi)) + y*sind(cfg.angles(fi));
            end

            if rho < cfg.rhos(1) || rho > cfg.rhos(end), continue; end

            ri = round(rho) - cfg.rhos(1) + 1;
            if ri < 1 || ri > cfg.nr, continue; end

            H(ri, fi) = H(ri, fi) + 1;

            if withBounds
                B.Xmin(ri, fi) = min(B.Xmin(ri, fi), xx(p));
                B.Ymin(ri, fi) = min(B.Ymin(ri, fi), yy(p));
                B.Xmax(ri, fi) = max(B.Xmax(ri, fi), xx(p));
                B.Ymax(ri, fi) = max(B.Ymax(ri, fi), yy(p));
            end
        end
    end
end


function H = vote_with_bounds(E, gamma, cfg, guided)
    [H, ~] = normal_votes(E, gamma, cfg, true, guided, true);
end


function L = normal_peaks(H, cfg, count)
    rows = zeros(0, 5);

    for i = 1:count
        [v, idx] = max(H(:));
        if v <= 0, break; end

        [ri, fi] = ind2sub(size(H), idx);
        r = cfg.rhos(ri);
        a = cfg.angles(fi);

        rows(end+1, :) = [r a v ri fi]; %#ok<AGROW>

        da       = abs(mod(cfg.angles - a + 180, 360) - 180);
        same     = da <= 6;
        opposite = abs(da - 180) <= 6;

        H(abs(cfg.rhos - r) <= 10, same)     = 0;
        H(abs(cfg.rhos + r) <= 10, opposite) = 0;
    end

    L = array2table(rows, 'VariableNames', ...
        {'rho','theta','votes','rhoIndex','angleIndex'});
end


function S = get_segments(L, B, cfg)
    S = L;
    n = height(L);
    endpoints = zeros(n, 4);

    for i = 1:n
        r = L.rhoIndex(i);
        f = L.angleIndex(i);
        c = cfg.c(f);  s = cfg.s(f);
        rho = L.rho(i);

        if abs(s) > abs(c)
            x1 = B.Xmin(r, f);  x2 = B.Xmax(r, f);
            y1 = (rho - c*(x1 - cfg.cx)) / s + cfg.cy;
            y2 = (rho - c*(x2 - cfg.cx)) / s + cfg.cy;
        else
            y1 = B.Ymin(r, f);  y2 = B.Ymax(r, f);
            x1 = (rho - s*(y1 - cfg.cy)) / c + cfg.cx;
            x2 = (rho - s*(y2 - cfg.cy)) / c + cfg.cx;
        end

        endpoints(i, :) = [x1 y1 x2 y2];
    end

    S = [S array2table(endpoints, 'VariableNames', {'x1','y1','x2','y2'})];
    S.length = hypot(S.x2 - S.x1, S.y2 - S.y1);
end


function mask = draw_normals(L, sz, segments)
    h = sz(1); w = sz(2);
    mask = false(h, w);

    for i = 1:height(L)
        c = cosd(L.theta(i));
        s = sind(L.theta(i));
        r = L.rho(i);

        if abs(s) > abs(c)
            lo = 1; hi = w;
            if segments
                lo = max(1, ceil(min(L.x1(i), L.x2(i))));
                hi = min(w, floor(max(L.x1(i), L.x2(i))));
            end
            x = lo:hi;
            y = round((r - c*x) / s);
        else
            lo = 1; hi = h;
            if segments
                lo = max(1, ceil(min(L.y1(i), L.y2(i))));
                hi = min(h, floor(max(L.y1(i), L.y2(i))));
            end
            y = lo:hi;
            x = round((r - s*y) / c);
        end

        valid = x >= 1 & x <= w & y >= 1 & y <= h & isfinite(x) & isfinite(y);
        mask(sub2ind([h w], y(valid), x(valid))) = true;
    end
end


function C = overlay(A, mask)
    C = repmat(A, 1, 1, 3);

    for channel = 1:3
        plane = C(:,:,channel);
        if channel == 1
            plane(mask) = 255;
        else
            plane(mask) = 0;
        end
        C(:,:,channel) = plane;
    end
end


function show_accumulator(H, cfg)
    imagesc(cfg.angles, cfg.rhos, H);
    axis xy;
    xlabel('Угол нормали (град)');
    ylabel('rho (пиксели)');
    colorbar;
end


function [t0, t1] = compare_time(base, fast)
    base();  fast();
    a = zeros(1, 3);  b = a;

    for k = 1:3
        if mod(k, 2)
            tic; base(); a(k) = toc;
            tic; fast(); b(k) = toc;
        else
            tic; fast(); b(k) = toc;
            tic; base(); a(k) = toc;
        end
    end

    t0 = median(a);
    t1 = median(b);
end