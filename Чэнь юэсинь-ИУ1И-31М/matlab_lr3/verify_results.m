function checks = verify_results()
%VERIFY_RESULTS 核验默认演示图的几何结果（请先运行 run_all）。
% 使用生成五边形的真实顶点，独立核对五条边的角度、距离及端点范围。
root=fileparts(mfilename('fullpath'));
data=load(fullfile(root,'results','workspace.mat'),'results'); r=data.results;
V=[80 160;180 50;300 140;240 290;80 260];
assert(isequal(size(r.image),[340 360]),'此核验仅适用于默认 pentagon.bmp。');
assert(isequal(r.image,im2uint8(~poly2mask(V(:,1),V(:,2),340,360))), ...
    '此核验仅适用于默认演示图；自定义图需提供自己的真实顶点。');
names={'Standard_four','Recovered_five','Normal_five','Centered_five', ...
    'Segments_full','Segments_gradient'};
tables={r.part2.fourLines,r.part2.recoveredLines,r.part3.lines, ...
    r.part3.centeredLines,r.part4.segments,r.part4.gradientSegments};
checks=cell(0,5);
for k=1:numel(names)
    L=tables{k}; expected=5; if k==1, expected=4; end
    assert(height(L)==expected,'检出数量错误。');
    matched=zeros(1,height(L)); maxDistance=0; maxAngle=0; minCoverage=inf;
    for i=1:height(L)
        c=cosd(L.theta(i)); s=sind(L.theta(i));
        error=zeros(1,5); angleError=error;
        for j=1:5
            a=V(j,:); b=V(mod(j,5)+1,:);
            error(j)=max(abs([a;b]*[c;s]-L.rho(i)));
            theta=atan2d(b(1)-a(1),-(b(2)-a(2)));
            angleError(j)=abs(mod(L.theta(i)-theta+90,180)-90);
        end
        [d,j]=min(error); matched(i)=j;
        assert(d<3 && angleError(j)<2,'检出直线与真实边不吻合。');
        maxDistance=max(maxDistance,d); maxAngle=max(maxAngle,angleError(j));
        if k>=5
            a=V(j,:); b=V(mod(j,5)+1,:); t=(b-a)/norm(b-a);
            endpoints=[L.x1(i) L.y1(i);L.x2(i) L.y2(i)];
            along=(endpoints-a)*t';
            assert(min(along)>-4 && max(along)<norm(b-a)+4,'线段超出真实边。');
            minCoverage=min(minCoverage,L.length(i)/norm(b-a));
        end
    end
    assert(numel(unique(matched))==expected,'同一条边重复检出。');
    if k>=5, assert(minCoverage>0.85,'线段覆盖率不足。'); else, minCoverage=NaN; end
    checks(end+1,:)={names{k},height(L),maxDistance,maxAngle,minCoverage}; %#ok<AGROW>
end
checks=cell2table(checks,'VariableNames', ...
    {'Method','DetectedSides','MaxVertexDistancePixels','MaxAngleErrorDegrees','MinLengthCoverage'});
writetable(checks,fullfile(root,'results','validation.csv'));
disp(checks); fprintf('All geometry checks passed.\n');
end
