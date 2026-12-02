function lr5_plot_results()
% 从保存的数据重绘图，不必重新运行全部投票实验。
out=fullfile(fileparts(mfilename('fullpath')),'results'); D=load(fullfile(out,'results.mat')); S=D.results.summary;
factors={'noise','rotation','scale'}; labels={'Salt & pepper (%)','Rotation (deg)','Scale (%)'};
groups={{'GHT_direction','GHT_direction_window7','contour','contour_window7'}, ...
    {'GHT_direction','phase','gradient','gradientxy','contour'}};
for g=1:2
    f=figure('Name','Part 3: robustness','Position',[40 40 1450 760]);
    for metric=1:2
        field='MedianTopLeftError'; tag='Top-left';
        if metric==2, field='MedianCenterError'; tag='Center'; end
        for j=1:3
            subplot(2,3,(metric-1)*3+j); hold on;
            for m=1:numel(groups{g})
                name=groups{g}{m}; Q=S(strcmp(S.Method,name) & strcmp(S.Factor,factors{j}),:);
                plot(Q.Value,max(Q.(field),0.1),'-o','MarkerSize',3,'DisplayName',name);
            end
            yline(20,'k--','DisplayName','20 px threshold'); set(gca,'YScale','log');
            if j==3, set(gca,'XDir','reverse'); end
            grid on; xlabel(labels{j}); ylabel([tag ' error (zero shown at 0.1)']);
            legend('Location','best','Interpreter','none','FontSize',7);
        end
    end
    names={'part3_window_comparison','part3_spectral_comparison'};
    exportgraphics(f,fullfile(out,[names{g} '.png']),'Resolution',150);
    savefig(f,fullfile(out,[names{g} '.fig']));
end
end
