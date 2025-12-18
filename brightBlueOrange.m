function cmap = brightBlueOrange(m)
% 高亮度蓝→青→橙→红的平滑过渡
if nargin < 1, m = 256; end

% 控制点颜色 (RGB)
cpts = [
    0.2 0.5 1.0;  % 亮蓝
    0.4 0.9 0.9;  % 青色
    1.0 0.85 0.4; % 浅橙
    1.0 0.4 0.3   % 亮红
];

x  = linspace(0, 1, size(cpts, 1));
xi = linspace(0, 1, m);

% 对 R/G/B 通道分别插值
cmap = [interp1(x, cpts(:,1), xi, 'linear')', ...
        interp1(x, cpts(:,2), xi, 'linear')', ...
        interp1(x, cpts(:,3), xi, 'linear')'];
end
