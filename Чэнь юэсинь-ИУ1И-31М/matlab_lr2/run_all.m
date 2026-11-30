% Run the user's two scripts unchanged and save reproducible evidence.
cd(fileparts(mfilename('fullpath')));
if ~exist('results','dir'), mkdir('results'); end
set(groot,'defaultFigureVisible','off');
untitled2;
save('results/rice_workspace.mat');
T=table((1:numel(areas))',areas',ismember((1:numel(areas))',joinedLabels), ...
 'VariableNames',{'Label','Area','JoinedCandidate'});
writetable(T,'results/rice_objects.csv');
f=figure; tiledlayout(2,3);
nexttile;imshow(A);title('Original rice');
nexttile;imshow(~B);title(sprintf('Filtered mask: %d objects',numberOfGrains));
nexttile;imshow(label2rgb(L,'jet','w','shuffle'));title('Connected components');
nexttile;imshow(~(L==targetNumber));title(sprintf('Label %d',targetNumber));
nexttile;imshow(~ismember(L,joinedLabels));title('Large-area candidates');
nexttile;if exist('separated','var'),imshow(~separated);else,imshow(~B);end;title('Original watershed output');
exportgraphics(f,'results/rice_results.png','Resolution',180);
fid=fopen('results/rice_summary.txt','w');
fprintf(fid,'objects=%d\ntarget=%d\nmedian_area=%g\njoined=%d\nupper_threshold=%.8f\nlower_threshold=%.8f\n',numberOfGrains,targetNumber,typicalArea,numel(joinedLabels),graythresh(A(1:splitRow,:)),graythresh(A(splitRow+1:end,:)));
if exist('separated','var'),[~,ns]=bwlabel(separated,8);fprintf(fid,'after_watershed=%d\n',ns);end
fclose(fid);
untitled3;
save('results/parts_workspace.mat');
vertices=zeros(numberOfObjects,1);
for j=1:numberOfObjects
 bb=bwboundaries(L==j,'noholes');pp=reducepoly(bb{1},0.02);vertices(j)=size(pp,1);
end
T=table((1:numberOfObjects)',[S.Area]',[S.EulerNumber]',holes',vertices, ...
 'VariableNames',{'Label','Area','EulerNumber','Holes','StoredContourPoints'});
writetable(T,'results/parts_objects.csv');
f=figure; tiledlayout(1,3);
nexttile;imshow(A);title('Input');nexttile;imshow(~B);title('Cleaned mask');nexttile;imshow(result);title('Detected parts');
exportgraphics(f,'results/parts_results.png','Resolution',180);
assert(numel(fourHole)==1,'Expected one four-hole component');
assert(~isempty(pentagon),'Pentagon not detected');
assert(L(220,220)==pentagon,'Wrong pentagon');
assert(ismember(L(100,560),fourHole),'Wrong four-hole component');
fid=fopen('results/parts_summary.txt','w');fprintf(fid,'objects=%d\npentagon=%d\nfour_hole=%d\n',numberOfObjects,pentagon,fourHole);fclose(fid);
close all;
set(groot,'defaultFigureVisible','on');
disp('LR2 execution and image location checks passed.');
