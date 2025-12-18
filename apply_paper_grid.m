%% =========================
%  论文风格网格函数（放在脚本末尾或单独文件）
% =========================
function apply_paper_grid(ax, xticks_major, yticks_major)
% 主/次网格浅灰；网格盖在曲线上
set(ax, 'Layer','top', 'Box','on', 'LineWidth',1.2, ...
    'XGrid','on','YGrid','on','XMinorGrid','on','YMinorGrid','on', ...
    'GridLineStyle','--', 'GridColor',[0.75 0.75 0.75], 'GridAlpha',0.6, ...
    'MinorGridColor',[0.88 0.88 0.88], 'MinorGridAlpha',0.3);                 % 次网格更淡
try, set(ax,'MinorGridLineStyle',':'); end      % 某些版本支持

% 主刻度（如需固定）
if ~isempty(xticks_major), ax.XTick = xticks_major; end
if ~isempty(yticks_major), ax.YTick = yticks_major; end

% 字体（若需全局 Times，可启用下面两行）
% set(ax, 'FontName','Times New Roman');
% set(ax, 'FontSize',12);
end

