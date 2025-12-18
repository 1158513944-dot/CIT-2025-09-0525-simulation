clc;
clear all;
close all;

% === 参数设置 ===
L = 1;
L_m = 0.8;
n = 2;
mu1 = 0.8;
mu2 = 0.2;
theta=0.1;
amp_init = 0.3;   % 初期幅度
amp_final = 0.05; % 后期稳定值
tau = 5;          % 衰减时间常数，值越大衰减越慢
% 系统矩阵
Upsilon = [1  0;
           0  1];
A1 = [1,   -1;
      0.45, -0.1];
Ad2 = [-1.25,  -1;
       0.45,  -0.1];
A2 = [-2,    -2; 
      0.45, -0.1]; % 假设A2为时滞矩阵
B = [1  0;
     0  1];
C = [0.1, 0; 
      0, 0.2];
F1 = [-0.5  0; 
      0  -0.5];
Ad1 = [-1,   -1;
      0.45, -0.1];  

K1=0.1*[ 134.1587  76.6744
         24.9742   15.1842];

K2=0.1*[125.9742, 75.1842;
        23.1587  16.6744];
  
L0=1.0e+04*[ -5.3777,   -3.7158;
             -5.9986  , -3.5296];

L1=1.0e+04*[ 5.2989 ,   3.6266;
             7.4760  ,  4.8219];

h = 0.5;            % 步长
t_begin =0;        % 开始时间
t_end = 60;         % 结束时间
tau = 0.5;          % 延迟时间，示例
rho1 = 0.32;
rho2 = 0.55;
lambda = 0.03;
rho = rho1 + rho2* exp(lambda * h);
index_k=[1];%一个索引
tk=zeros(1,1);%用来装触发的时刻
Tk=[1];
M=-1;%采样点
Omegac = [10.856];

% 普通事件触发机制参数
Omega_normal = [10.856 0; 0 10.856];
rho_normal = rho1; % 对应rho=0.32
tk_normal = 0;      % 初始触发时刻
Tk_normal = [0];    % 存储所有触发时刻

% 初始状态
X = zeros(n, (t_end / h) + 1);
X(:,1) = [0.5; 1];

% 初始估计状态
X_hat = zeros(n, (t_end / h) + 1);
X_hat(:,1) = [0.5; 0.3]; 

% 输出变量初始化
Y = zeros(size(X));

T = length(0:h:t_end);
delta_t = ones(1, T); % DoS攻击标志，1代表无攻击，0代表攻击
% 这里你可以自定义delta_t的变化模拟攻击

u = zeros(n, T);
y = zeros(n, T);
u1 = zeros(n, T);
u2 = zeros(n, T);
index_k = [1]; % 一个索引
tk = zeros(1,1); % 用来装触发的时刻
Tk = [1];
M = 0; % 采样点
tb = 0:h:t_end; t = tb;
T = length(t);
j=0;
delta=0.8;

% 设定马尔可夫状态及开关权重
bs{1} = 1;   % 正常状态
bs{2} = 2;   % 失败/攻击/异常状态
barbs{1} = 2;
barbs{2} = 1;
pi=[-0.3 0.3; 0.6 -0.6];


Prr=[1+h*pi(1,1)  h*pi(1,2);
    h*pi(2,1) 1+h*pi(2,2)];

% 马尔可夫链初始化
rt = zeros(1, T);
rt(1) = 1; % 初始状态

% 转移概率矩阵 Prr 来自生成矩阵 Pi
for k = 1:T-1
    if rt(k) == 1
        rt(k+1) = randsrc(1,1,[1 2; Prr(1,:)]);
    else
        rt(k+1) = randsrc(1,1,[1 2; Prr(2,:)]);
    end
end

% 从时间0开始
% 设置总时间
total_time =t_end ; % 总仿真时间（单位：秒）
time_resolution = 0.1; % 时间分辨率
time_vector = 0:time_resolution:total_time; % 时间轴

% 设置总的 DoS 攻击时间比例 (可调整)
dos_ratio = 0.3;  % 30% 的时间有 DoS 攻击
dos_total_time = dos_ratio * total_time;

% 初始化攻击时间序列
dos_attack = zeros(size(time_vector));

% 生成非周期的攻击模式
current_time = 0;
dos_accumulated_time = 0;

while dos_accumulated_time < dos_total_time
    % 随机生成攻击持续时间（0.5 ~ 2 秒）
    attack_duration = rand() * (2 - 0.5) + 0.5;
    
    % 随机生成攻击间隔时间（5 ~ 10 秒）
    attack_interval = rand() * (8 - 4) + 4;
    
    % 计算攻击开始时间
    attack_start = current_time + attack_interval;
    
    % 确保攻击不会超过总时间
    if attack_start + attack_duration > total_time
        break;
    end

    % 找到对应时间索引
    attack_indices = (time_vector >= attack_start) & (time_vector < attack_start + attack_duration);
    
    % 标记攻击时间段
    dos_attack(attack_indices) = 1;
    
    % 更新累计攻击时间
    dos_accumulated_time = sum(dos_attack) * time_resolution;
    
    % 更新当前时间
    current_time = attack_start + attack_duration;
end

for p = 1:T
    % 当前马尔可夫状态
r = rt(p);
    delta_t(p) = rand < delta;
   % 延迟索引计算，避免越界
    delay_idx1 = max(1, p - round(tau / h));
    amp(p) = amp_final + (amp_init - amp_final) * exp(-t(p)/tau);
    w_t = amp(p) * (2 * rand(n,1) - 1);  % 随机扰动，但随时间递减
%      w_t = [0.1*sin(p); 0];
    % 判断是否进入新的采样周期
    if mod(p, 5) == 0
        M = M + 1; % 采样周期是步长的 5 倍
    end

     lower_bound = 0.1;
    % 计算信号索引
       signal_index = max(1, 5 * M);
       f1 =tanh((theta^2/12)^0.5* X_hat(:, signal_index));
    % 判断当前时间是否在某个区间内
       
    if dos_attack(p) == 1; 
    amp(p) = 0.15 + 0.1 * rand();  % 放大扰动
         X(:, p + 1) = X(:, p) +h*Ad1*X(:, p) +h*A2*X(:, p) + h*F1*w_t;
         
       X_hat(:, p+1) = X_hat(:, p) + h * Ad1 * X_hat(:, p) + h * Ad2 * X_hat(:, delay_idx1);
         u(:,p+1)=0;
         u1(:,p+1)=0;
         u2(:,p+1)=0;
    else 
     % 系统表达式  没有DoS攻击
     X(:, p + 1) = X(:, p) + mu1*h*Ad1*X(:, p)+ mu2*h*Ad2*X(:, delay_idx1) + mu1 *h* delta_t(p) * bs{rt(k)} *B * K1 * X_hat(:, signal_index) ...
                + mu2 *h* delta_t(p) * bs{rt(k)} *B * K2 * X_hat(:, signal_index)+ mu1 *h* (1 - delta_t(p)) *  barbs{rt(k)}*B * K1 * f1 ...
                + mu2 *h* (1 - delta_t(p)) *  barbs{rt(k)}*B * K2 * f1+ h*F1*w_t;
     X_hat(:, p+1) = X_hat(:, p) + h * Ad1 * X_hat(:, p) + h * Ad2 * X_hat(:, delay_idx1)
                   +h*L0 *L1* (X(:, p) - X_hat(:, p));
   % === 控制器输入计算，使用估计状态 ===
    signal_index = p; % 当前时刻索引
    u(:, p+1) = mu1 * delta_t(p)  *bs{rt(k)} *K1 * X_hat(:, signal_index) 
              + mu1 * (1 - delta_t(p)) *barbs{rt(k)}* K1 * f1 
              + mu2 * delta_t(p)  *bs{rt(k)}* K2 * X_hat(:, signal_index) 
              + mu2 * (1 - delta_t(p)) * barbs{rt(k)}*K2 * f1;
     y(:, p+1) = L1* (X(:, p) - X_hat(:, p));       
           
%     u1(:, p+1) = mu1 * delta_t(p) * bs{rt(k)} *K1 * X_hat(:, signal_index) 
%                 +mu2 * delta_t(p) * bs{rt(k)} *K2 * X_hat(:, signal_index);
%            
%     u2(:, p+1) = mu1 * (1 - delta_t(p)) * barbs{rt(k)}*K1 * f1
%                +mu2 * (1 - delta_t(p)) * barbs{rt(k)}*K2 * f1;

% === Step 1: 更新触发时刻 ===
if p >= 2 && p <= T
    % 当前误差（基于上一次触发的状态）
    e1_vec = X(:,p) - X(:,round(tk(end)/h)+1);  % e(t) = x(t) - x(t_k)
    Xk_vec = X(:,round(tk(end)/h)+1);           % x(t_k)

    Omega = [10.856 0; 0 10.856];  % 可调权重（等价于 Omegac）
    LHS = e1_vec' * C' * Omega * C * e1_vec;
    RHS = rho * Xk_vec' * C' * Omega * C * Xk_vec;
    RHS1= rho1 * Xk_vec' * C' * Omega * C * Xk_vec;
    
    if LHS >= RHS
        tk(end+1) = (p-1)*h;   % 新触发时间
        Tk(index_k,1) = tk(end);
        index_k = index_k + 1;
    end   
end

% === 普通事件触发机制判断 ===
if p >= 2
    e_vec = X(:,p) - X(:,round(tk_normal(end)/h)+1); % 当前误差
    xk_vec = X(:,round(tk_normal(end)/h)+1);         % 上次触发状态

    LHS_norm = e_vec' * C' * Omega_normal * C * e_vec;
    RHS_norm = rho_normal * xk_vec' * C' * Omega_normal * C * xk_vec;

    if LHS_norm >= RHS_norm
        tk_normal(end+1) = (p-1)*h;
        Tk_normal(end+1,1) = tk_normal(end);
    end
end


        end

end



%------------------------------
% 图1：非周期性DoS攻击图
%------------------------------
figure;
stairs(time_vector, dos_attack, 'Color',[1, 0.4, 0.6], 'LineWidth', 2.5);
xlabel('$$\mathrm{Time(s)}$$', 'Interpreter', 'latex');
ylabel('$$T_{DoS}(t)$$','Interpreter', 'latex');
ylim([-0.1, 1.1]);

% 计算最终的 DoS 时间占比
actual_dos_time = sum(dos_attack) * time_resolution;
fprintf('实际 DoS 攻击时间: %.2f 秒，占比: %.2f%%\n', ...
    actual_dos_time, (actual_dos_time / total_time) * 100);

% 调用论文风格网格函数（不固定主刻度）
apply_paper_grid(gca, [], []);

% 绘图美化参数
set(0,'DefaultAxesFontName','Times New Roman');
set(0,'DefaultAxesFontSize',12);
set(0,'defaultlinelinewidth',1.5);




%% =========================
%  图2：e1 主图 + 两个放大子图
% ==========================
dos_ranges = find(diff([0 dos_attack]) == 1);  % DoS 开始点索引
dos_ends   = find(diff([dos_attack 0]) == -1); % DoS 结束点索引
dos_durations = time_vector(dos_ends) - time_vector(dos_ranges);
[~, idx_longest] = max(dos_durations);
dos_start = time_vector(dos_ranges(idx_longest));
dos_end   = time_vector(dos_ends(idx_longest));
xlim_dos = [dos_start - 0.5, dos_end + 0.5]; 


% === 计算误差 e1 ===
e1 = X(1,1:end-1) - X_hat(1,1:end-1);

% === DoS 攻击状态插值到 tb 轴 ===
dos_attack_tb = interp1(time_vector, dos_attack, tb, 'previous', 0);

% === f1欺骗攻击生效点（delta_t=0 且非DoS）===
f1_attack_indices = find((delta_t == 0) & (dos_attack_tb == 0));

% === 动态确定欺骗攻击子图区间（最多攻击点的5秒窗口） ===
t_f1 = tb(f1_attack_indices);
best_count = 0; best_range = [5 15];
for t0 = 0:1:(t_end - 5)
    count = sum(t_f1 >= t0 & t_f1 <= t0 + 5);
    if count > best_count
        best_count = count;
        best_range = [t0, t0 + 5];
    end
end
xlim_decep = best_range;

% === 主图 ===
figure; 
hold on; 
box on;

% e1 主曲线
plot(tb, e1, 'b', 'LineWidth', 2.5, 'DisplayName', '$$\|e_1(r,t)\|$$');

% f1 攻击点（荧光红）
scatter(tb(f1_attack_indices), e1(f1_attack_indices), 80, ...
    's', 'MarkerFaceColor', [1 0.05 0.05], 'MarkerEdgeColor', 'none', ...
    'DisplayName', 'Deception attack');

% DoS 背景阴影
yl = ylim;
dos_patch = fill([NaN NaN NaN NaN],[NaN NaN NaN NaN], ...
                 [1 0.4 0.6], 'FaceAlpha', 0.2, 'EdgeColor', 'none', ...
                 'DisplayName', 'DoS attack'); 

for p = 2:length(time_vector)
    if dos_attack(p) == 1 && dos_attack(p-1) == 0
        start_time = time_vector(p);
    elseif dos_attack(p) == 0 && dos_attack(p-1) == 1
        end_time = time_vector(p);
        fill([start_time end_time end_time start_time], ...
             [yl(1) yl(1) yl(2) yl(2)], ...
             [1 0.4 0.6], 'FaceAlpha', 0.2, 'EdgeColor', 'none', ...
             'HandleVisibility','off'); 
    end
end

xlabel('$$\mathrm{Time(s)}$$', 'Interpreter', 'latex');
ylabel('$$\|e_1(r,t)\|$$',      'Interpreter', 'latex');
lgd = legend('show');
set(lgd, 'Interpreter','latex','Location','northeast');


% 应用网格风格
apply_paper_grid(gca, [], []);  

%% ------------------------------
% 子图 1（右下）：DoS 放大图 [10, 20]
% -------------------------------
inset_dos = axes('Position',[0.65 0.15 0.27 0.27]); hold(inset_dos,'on'); box(inset_dos,'on');

% DoS 阴影
for i = 1:length(tb)-1
    if dos_attack_tb(i)==1 && dos_attack_tb(i+1)==1 && tb(i)>=10 && tb(i)<=20
        fill(inset_dos, [tb(i) tb(i+1) tb(i+1) tb(i)], ...
                        [min(e1)-0.1 min(e1)-0.1 max(e1)+0.1 max(e1)+0.1], ...
                        [1 0.4 0.6], 'FaceAlpha', 0.25, 'EdgeColor','none');
    end
end

% 误差包络（±margin）
idx_zoom = (tb >= 10) & (tb <= 20);
tb_zoom  = tb(idx_zoom);
e1_zoom  = e1(idx_zoom);
margin   = 0.005;
fill(inset_dos, [tb_zoom, fliplr(tb_zoom)], ...
                 [e1_zoom+margin, fliplr(e1_zoom-margin)], ...
                 [0.9 0.9 1], 'EdgeColor','none', 'FaceAlpha',0.5);

% 主线
plot(inset_dos, tb, e1, 'b', 'LineWidth', 2.5);

% 轴与网格
xlim(inset_dos, [10 20]);
ylim(inset_dos, [min(e1(tb>=10 & tb<=20))-0.02, max(e1(tb>=10 & tb<=20))+0.02]);
title(inset_dos, '\bf Close-up View under DoS Attack', 'Interpreter','latex','FontSize',9);
set(inset_dos,'FontSize',9);
apply_paper_grid(inset_dos, 10:2:20, []);  

% 论文风格网格
apply_paper_grid(gca, [], []);  
%% ------------------------------
% 子图 2（左上）：欺骗攻击放大图（区间可改；此处示例 [0,5]）
% -------------------------------
inset_decep = axes('Position',[0.15 0.60 0.27 0.27]); hold(inset_decep,'on'); box(inset_decep,'on');

% 主线
plot(inset_decep, tb, e1, 'b', 'LineWidth', 2.5);

% 攻击点（荧光红、无边框、方块）
scatter(inset_decep, tb(f1_attack_indices), e1(f1_attack_indices), 80, ...
    's', 'MarkerFaceColor', [1 0.05 0.05], 'MarkerEdgeColor','none');

% 区间（根据需要改：如 [10 20]、[0 5] 等）
time_range = [0 5];
xlim(inset_decep, time_range);
ylim(inset_decep, [min(e1(tb>=time_range(1) & tb<=time_range(2)))-0.02, ...
                   max(e1(tb>=time_range(1) & tb<=time_range(2)))+0.02]);

title(inset_decep, '\bf Close-up View under Deception Attack', 'Interpreter','latex','FontSize',9);
set(inset_decep,'FontSize',9);
apply_paper_grid(inset_decep, time_range(1):1:time_range(2), []);  

ax = gca;  
ax.TickLabelInterpreter = 'latex';  



%------------------------------ 
% 图3: 状态估计误差 e2(t)
%------------------------------
% === 计算误差 e2 ===
e2 = X(2,1:end-1) - X_hat(2,1:end-1);

% === DoS 攻击状态插值到 tb 轴 ===
dos_attack_tb = interp1(time_vector, dos_attack, tb, 'previous', 0);

% === f1欺骗攻击生效点（delta_t=0 且非DoS）===
f1_attack_indices = find((delta_t == 0) & (dos_attack_tb == 0));

% === 动态确定欺骗攻击子图区间 ===
t_f1 = tb(f1_attack_indices);
best_count = 0; best_range = [5 15];
for t0 = 0:1:(t_end - 5)
    count = sum(t_f1 >= t0 & t_f1 <= t0 + 5);
    if count > best_count
        best_range = [t0, t0 + 5];
        best_count = count;
    end
end
xlim_decep = best_range;

% === 主图 ===
figure; 
hold on; 
box on;
                                                                                                                                                
% 主曲线（亮橙色）
plot(tb, e2, 'Color',[1 0.5 0], 'LineWidth', 2.5, 'DisplayName', '$$\|e_2(r,t)\|$$'); 

% 欺骗攻击点（荧光红）
scatter(tb(f1_attack_indices), e2(f1_attack_indices), 80, ...
    's', 'MarkerFaceColor', [1 0.05 0.05], ...
    'MarkerEdgeColor', 'none', ...
    'DisplayName', 'Deception attack');

% DoS 攻击背景阴影
yl = ylim;
fill([NaN NaN NaN NaN],[NaN NaN NaN NaN], ...
     [1 0.4 0.6], 'FaceAlpha', 0.2, 'EdgeColor', 'none', ...
     'DisplayName', 'DoS attack');  

for p = 2:length(time_vector)
    if dos_attack(p) == 1 && dos_attack(p-1) == 0
        start_time = time_vector(p);
    elseif dos_attack(p) == 0 && dos_attack(p-1) == 1
        end_time = time_vector(p);
        fill([start_time, end_time, end_time, start_time], ...
             [yl(1), yl(1), yl(2), yl(2)], ...
             [1, 0.4, 0.6], 'FaceAlpha', 0.2, 'EdgeColor', 'none', ...
             'HandleVisibility','off');  
    end
end

xlabel('$$\mathrm{Time(s)}$$', 'Interpreter', 'latex');
ylabel('$$\|e_2(r,t)\|$$', 'Interpreter', 'latex');
lgd = legend('show');
set(lgd, 'Interpreter','latex','Location','northeast','Box','on','LineWidth',1.1);

% ——（主图）——
set(gca,'Box','on','LineWidth',1.2,'Layer','top', ...
    'XGrid','on','YGrid','on','XMinorGrid','on','YMinorGrid','on', ...
    'GridLineStyle','--','GridColor',[0.75 0.75 0.75],'GridAlpha',0.6, ...
    'MinorGridColor',[0.88 0.88 0.88], 'MinorGridAlpha',0.3);
try, set(gca,'MinorGridLineStyle',':'); end

%------------------------------
% 子图 1（右下）：DoS 攻击放大图 [10, 20]
%------------------------------
inset_dos2 = axes('Position',[0.65 0.15 0.27 0.27]); 
hold(inset_dos2,'on'); box(inset_dos2,'on');

% DoS 阴影
for i = 1:length(tb)-1
    if dos_attack_tb(i)==1 && dos_attack_tb(i+1)==1 && tb(i)>=10 && tb(i)<=20
        fill(inset_dos2, [tb(i) tb(i+1) tb(i+1) tb(i)], ...
                        [min(e2)-0.1, min(e2)-0.1, max(e2)+0.1, max(e2)+0.1], ...
                        [1, 0.4, 0.6], 'FaceAlpha', 0.25, 'EdgeColor','none');
    end
end

% 误差包络
idx_zoom2 = (tb>=10) & (tb<=20);
tb_zoom = tb(idx_zoom2); e2_zoom = e2(idx_zoom2); margin = 0.005;
fill(inset_dos2, [tb_zoom, fliplr(tb_zoom)], ...
                 [e2_zoom+margin, fliplr(e2_zoom-margin)], ...
                 [0.9 1 0.9], 'EdgeColor','none','FaceAlpha',0.5);

% 主曲线
plot(inset_dos2, tb, e2, 'Color',[1 0.5 0], 'LineWidth', 2.5);

xlim(inset_dos2,[10 20]);
ylim(inset_dos2,[min(e2(tb>=10 & tb<=20))-0.02, max(e2(tb>=10 & tb<=20))+0.02]);

% ——（子图1）——
set(inset_dos2,'FontSize',9,'Box','on','LineWidth',1.2,'Layer','top', ...
    'XGrid','on','YGrid','on','XMinorGrid','on','YMinorGrid','on', ...
    'GridLineStyle','--','GridColor',[0.75 0.75 0.75],'GridAlpha',0.6, ...
    'MinorGridColor',[0.88 0.88 0.88], 'MinorGridAlpha',0.3);
try, set(inset_dos2,'MinorGridLineStyle',':'); end
title(inset_dos2,'\bf Close-up View under DoS Attack','Interpreter','latex','FontSize',9);

%------------------------------
% 子图 2（左上）：欺骗攻击放大图
%------------------------------
inset_decep2 = axes('Position',[0.15 0.6 0.27 0.27]);
hold(inset_decep2,'on'); box(inset_decep2,'on');

% 主曲线
plot(inset_decep2, tb, e2, 'Color',[1 0.5 0], 'LineWidth', 2.5);

% 攻击点
scatter(inset_decep2, tb(f1_attack_indices), e2(f1_attack_indices), 80, ...
    's', 'MarkerFaceColor', [1 0.05 0.05], 'MarkerEdgeColor','none','LineWidth',1.2);

% 设置 X 轴范围为 0~5
xlim(inset_decep2,[0 5]);

% Y 轴范围根据 0~5 区间内的 e2 自动计算
ylim(inset_decep2,[min(e2(tb>=0 & tb<=5))-0.02, ...
                   max(e2(tb>=0 & tb<=5))+0.02]);


% ——（子图2）——
set(inset_decep2,'FontSize',9,'Box','on','LineWidth',1.2,'Layer','top', ...
    'XGrid','on','YGrid','on','XMinorGrid','on','YMinorGrid','on', ...
    'GridLineStyle','--','GridColor',[0.75 0.75 0.75],'GridAlpha',0.6, ...
    'MinorGridColor',[0.88 0.88 0.88], 'MinorGridAlpha',0.3);
try, set(inset_decep2,'MinorGridLineStyle',':'); end
title(inset_decep2,'\bf Close-up View under Deception Attack','Interpreter','latex','FontSize',9);




%% =========================
%  图4：u(t) 主图 + 2 个放大子图 + Markov 子图
% =========================

% ---------- 预处理 ----------
f1_attack_indices = find((delta_t == 0) & (dos_attack_tb == 0));  % 欺骗攻击点
t_f1 = tb(f1_attack_indices);

mainBlue   = [0 0.4470 0.7410];  % 主线蓝
jumpGreen  = [0 0.85 0.3];       % 马跳亮绿
dosPink    = [1 0.4 0.6];        % DoS 阴影粉
attackRed  = [1 0.05 0.05];      % 欺骗点荧光红

%% =========================
%   主图绘制
% =========================
figure('Position',[100, 100, 600, 400]);
axMain = gca; hold(axMain,'on');

% 蓝色/绿色主线
for i = 1:length(tb)-1
    if rt(i) == 1
        plot(tb(i:i+1), u(1,i:i+1), '-', 'Color', [0 0.4470 0.7410], 'LineWidth', 2.5); 
    else
        plot(tb(i:i+1), u(1,i:i+1), '-', 'Color', [0 0.85 0.3], 'LineWidth', 2.5); 
    end
    hold on;
end

% 欺骗攻击点（红色方块）
f1_attack_indices = find((delta_t == 0) & (dos_attack_tb == 0));
scatter(tb(f1_attack_indices), u(1,f1_attack_indices), 80, ...
    's', 'MarkerFaceColor', [1 0.05 0.05], 'MarkerEdgeColor', 'none', ...
    'LineWidth', 1.2);

% DoS 攻击粉色区域
y_limits = ylim;
for p = 2:length(time_vector)
    if dos_attack(p) == 1 && dos_attack(p-1) == 0
        start_time = time_vector(p);
    elseif dos_attack(p) == 0 && dos_attack(p-1) == 1
        end_time = time_vector(p);
        fill([start_time, end_time, end_time, start_time], ...
             [y_limits(1), y_limits(1), y_limits(2), y_limits(2)], ...
             [1, 0.4, 0.6], 'FaceAlpha', 0.2, 'EdgeColor', 'none');
    end
end 

xlabel('$$\mathrm{Time(s)}$$','Interpreter', 'latex');
ylabel('$$\|u(r,t)\|$$', 'Interpreter', 'latex');

% === 最后再创建 dummy handles ===
h_u   = plot(axMain, nan, nan, '-', 'Color', mainBlue,  'LineWidth', 2.5);
h_r   = plot(axMain, nan, nan, '-', 'Color', jumpGreen, 'LineWidth', 2.5);
h_dec = scatter(axMain, nan, nan, 80, 's', 'MarkerFaceColor', attackRed, ...
    'MarkerEdgeColor','none', 'LineWidth', 1.2);
h_dos = patch(axMain, [nan nan nan nan], [nan nan nan nan], dosPink, ...
    'FaceAlpha',0.2, 'EdgeColor','none');

legend(axMain, [h_u h_r h_dec h_dos], ...
    {'$$\|u(r,t)\|$$','r(t)','Deception attack','DoS attack'}, ...
    'Interpreter','latex','Location','northeast');

% 应用网格风格
apply_paper_grid(gca, [], []);

%% ============== 子图 1：DoS 放大 [10,20] ==============
inset1 = axes('Position',[0.15 0.65 0.27 0.27]); hold(inset1,'on'); box(inset1,'on');

% 阴影
for i = 1:length(tb)-1
    if dos_attack_tb(i)==1 && dos_attack_tb(i+1)==1 && tb(i)>=10 && tb(i)<=20
        fill(inset1, [tb(i) tb(i+1) tb(i+1) tb(i)], ...
                      [min(u(1,:))-0.1 min(u(1,:))-0.1 max(u(1,:))+0.1 max(u(1,:))+0.1], ...
                      dosPink, 'FaceAlpha',0.25, 'EdgeColor','none');
    end
end
% 分段线
for i = 1:length(tb)-1
    if tb(i) < 10 || tb(i+1) > 20, continue; end
    segColor = mainBlue; if rt(i) ~= 1, segColor = jumpGreen; end
    plot(inset1, tb(i:i+1), u(1,i:i+1), '-', 'Color', segColor,'LineWidth',2.5);
end
xlim(inset1, [10 20]);
ylim(inset1, [min(u(1,tb>=10 & tb<=20))-0.02, max(u(1,tb>=10 & tb<=20))+0.02]);
title(inset1,'\bf Close-up View under DoS Attack','Interpreter','latex','FontSize',9);
set(inset1,'FontSize',9);
apply_paper_grid(inset1, 10:2:20, []);

%% ============== 子图 2：欺骗攻击放大 [0,5]（可改） ==============
inset2 = axes('Position',[0.58 0.65 0.27 0.27]); hold(inset2,'on'); box(inset2,'on');
time_range = [0 5];

% 分段线
for i = 1:length(tb)-1
    if tb(i) < time_range(1) || tb(i+1) > time_range(2), continue; end
    segColor = mainBlue; if rt(i) ~= 1, segColor = jumpGreen; end
    plot(inset2, tb(i:i+1), u(1,i:i+1), '-', 'Color', segColor, 'LineWidth',2.5);
end
% 欺骗点
scatter(inset2, t_f1, u(1,f1_attack_indices), 80, ...
    's', 'MarkerFaceColor', attackRed, 'MarkerEdgeColor','none','LineWidth',1.2);

xlim(inset2, time_range);
ylim(inset2, [min(u(1, tb>=time_range(1) & tb<=time_range(2)))-0.02, ...
              max(u(1, tb>=time_range(1) & tb<=time_range(2)))+0.02]);
title(inset2,'\bf Close-up View under Deception Attack','Interpreter','latex','FontSize',9);
set(inset2,'FontSize',9);
apply_paper_grid(inset2, time_range(1):1:time_range(2), []);

%% ============== 子图 3：Markov 状态 r(t) ==============
inset3 = axes('Position',[0.65 0.17 0.25 0.25]); hold(inset3,'on'); box(inset3,'on');
stairs(inset3, tb, rt, '-', 'Color', jumpGreen, 'LineWidth', 2.5);
xlim(inset3, [10 20]); ylim(inset3, [0.8 2.2]); yticks(inset3,[1 2]);
title(inset3,'\bf Continuous Markov process','Interpreter','latex','FontSize',9);
set(inset3,'FontSize',9);
apply_paper_grid(inset3, 10:2:20, []);



%------------------------------
% 图5-1: 普通事件触发机制触发间隔
%------------------------------
intervals_normal = diff([0; Tk_normal]);  % 普通触发间隔
figure;
stem(Tk_normal(2:end), intervals_normal(2:end), 'b', 'filled');
xlabel('$$\mathrm{Time(s)}$$','Interpreter', 'latex');
ylabel('Trigger Interval', 'Interpreter', 'latex');

% 应用网格风格
apply_paper_grid(gca, [], []);  



%------------------------------
% 图5-2: 自适应事件触发机制触发间隔
%------------------------------
figure;
intervals_adapt = diff([0; Tk]);  % 自适应触发间隔
stem(Tk, intervals_adapt, 'bo', 'filled');
xlabel('$$\mathrm{Time(s)}$$','Interpreter', 'latex');
ylabel('Trigger Interval', 'Interpreter', 'latex');

% 应用网格风格
apply_paper_grid(gca, [], []);


