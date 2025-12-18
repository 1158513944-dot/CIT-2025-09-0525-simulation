clc
clear
close all
tic

n=2; % 系统维数

% 定义空间和时间范围
a1 = 0; 
a2 =6; % 空间范围
ht = 0.001; % 时间步长
hs = 0.1;   % 空间步长

% 定义仿真参数
T = 25;   % 最大仿真时间
Nt = fix(T / ht) + 1; % 时间步数
Ns = fix((a2 - a1) / hs) + 1; % 空间步数

% 定义空间和时间向量
s = a1:hs:a2;   % 空间离散化后向量形式
t = 0:ht:T;     % 时间离散化后向量形式

% 初始化状态变量
x1 = zeros(Nt, Ns);
x2 = zeros(Nt, Ns);
y1 = zeros(Nt, Ns);
y2 = zeros(Nt, Ns);
u=zeros(Nt, 1);
ye=zeros(Nt, 1);
f1_values = zeros(Nt, Ns);

% 初始条件
x1(1,:)=0.1 * cos(pi * s / 5);  % 添加一些随机噪声
x2(1,:)=0.05 * cos(pi * s / 5) + 0.02 * sin(pi * s / 2);

y1(1,:) =0.2 * cos(pi * s / 5);  % 添加一些随机噪声
y2(1,:) =0.01* cos(pi * s / 5) + 0.01 * sin(pi * s / 2);% 添加一些随机噪声

% 定义延迟函数
tau2 = @(sigma) 0.2 + 0.1 * cos(sigma);
tau1 = @(sigma) 0.5 + 0.2 * sin(sigma);

% 定义H∞控制的gamma增益
gamma=0.2678;
alpha=0.2;
beta=0.2;
L=1;
L_m=0.8;
theta=0.2;
% 状态反馈增益值
% L1 = 0.1166 ;
% L0 = 1.0740;
L1 = 1.0e+04*5.2989;
L0 = 1.0e+04*(-5.3777);
K1 = 134.1587;

transition_matrix = [-0.1, 0.1; 0.8, -0.8];  % 转移速率矩阵
current_state = 1;
r = zeros(1, Nt);
r(1) = current_state;

for n = 1:Nt-1
    if current_state == 1
        if rand < -transition_matrix(1,1) * ht
            current_state = 2;
        end
    else
        if rand < -transition_matrix(2,2) * ht
            current_state = 1;
        end
    end
    r(n+1) = current_state;
end


% 定义 DoS 攻击的时间区间，按实际情况填写
dos_intervals = [5 8; 15 17; 22 24];  % 示例：3 个攻击区间

% 转移概率矩阵
G1 = 1;
G2 = 0;
transition_matrix =[-0.1,0.1;0.8,-0.8];

% 初始马尔可夫状态
current_state = 1;
    
% 主循环，求解状态方程
for n = 1:Nt-1
    % 更新马尔可夫状态
    if current_state == 1
        if rand < -transition_matrix(1,1) * ht
            current_state = 2;
        end
    else
        if rand < -transition_matrix(2,2) * ht
            current_state = 1;
        end
    end
    state(n+1) = current_state;
    for i = 2:Ns-1
        % 延迟索引
        delay_idx1 = max(1, n - round(tau1(t(n)) / ht));
        delay_idx2 = max(1, n - round(tau2(t(n)) / ht));
        
        % 扰动项
        omega = (1 + 2 * s(i)) * exp(-1.5 * t(n));
        
        % 估计误差
        eetk = [x1(n,i) - y1(n,i); x2(n,i) - y2(n,i)];
        
        % 欺骗攻击项
      f1 = sqrt(theta^2/12) * sin(t(n) + s(i));
        
        % 当前时间
        current_time = t(n);
        period_idx = floor(current_time / L);
        period_start = period_idx * L;
        dos_start = period_start;
        dos_end = period_start + L_m;
  
        
% --- 控制器设计 ---
        if current_time >= dos_start && current_time < dos_end
            % --- 非DoS攻击时段 ---
            if current_state == 1
                % 状态1下的控制律
                u(n+1) =(1-alpha)*(1-beta)*(-G1)*K1*(x1(n,Ns) - y1(n,Ns))+ alpha*(1-beta)*K1;
            else
                % 状态2下的控制律（可以保持一致，或者这里你可以调整策略）
                u(n+1) = (1-alpha)*(1-beta)*(-G2)*K1*(x1(n,Ns) - y1(n,Ns))+alpha*(1-beta)*K1;
            end
        else
            % --- DoS攻击时段 ---
            u(n+1)= 0; % 控制为0
        end
   
         % 系统状态方程
        x1(n+1,i) = x1(n,i) + ht * ( (x1(n,i+1) - 2*x1(n,i) + x1(n,i-1)) / hs^2 ...
                          + x1(n,i) - x1(n,i)^3 - x2(n,i) ...
                          - 0.5 * x1(delay_idx1,i)  ...
                          + omega);
        x2(n+1,i) = x2(n,i) + ht * ( (x2(n,i+1) - 2*x2(n,i) + x2(n,i-1)) / hs^2 ...
                          + x1(n,i) - x2(n,i) ...
                          - 0.1 * x2(delay_idx1,i) );

        % --- 观测器更新 ---
        y1(n+1,i) = y1(n,i) + ht * ( (y1(n,i+1) - 2*y1(n,i) + y1(n,i-1)) / hs^2 ...
                        + y1(n,i) - y1(n,i)^3 - y2(n,i) ...
                        - 0.1 * y1(delay_idx1,i) ) ;
        
        y2(n+1,i) = y2(n,i) + ht * ( (y2(n,i+1) - 2*y2(n,i) + y2(n,i-1)) / hs^2 ...
                        + y1(n,i) - y2(n,i) ...
                        - 0.2 * y2(delay_idx1,i));
    end
end
   
    % 边界条件
    x1(n+1,1) = x1(n+1,2);
    x1(n+1,Ns) = x1(n+1,Ns-1);
    x2(n+1,1) = x2(n+1,2);
    x2(n+1,Ns) = x2(n+1,Ns-1);
    
    y1(n+1,1) = y1(n+1,2);
    y1(n+1,Ns) = y1(n+1,Ns-1);
    y2(n+1,1) = y2(n+1,2);
    y2(n+1,Ns) = y2(n+1,Ns-1);

% 计算误差状态
error1 = x1 - y1;
error2 = x2 - y2;
% 计算误差范数
x_norm1 = sqrt(sum(x1.^2, 2));
x_norm2 = sqrt(sum(x2.^2, 2));
y_norm1 = sqrt(sum(y1.^2, 2));
y_norm2 = sqrt(sum(y2.^2, 2));
error_norm1 = sqrt(sum(error1.^2, 2));
error_norm2 = sqrt(sum(error2.^2, 2));


% 计算控制输入的范数
u_norm = sqrt(sum(u.^2, 2));
% 构造 U(s,t) 矩阵，用于绘制三维图
U_matrix = repmat(u, 1, Ns);  

% 改成
[TT, SS] = meshgrid(t, s); 

%% 绘制 x1 的变化
figure;
surf(TT, SS, x1', 'EdgeColor', 'none'); 
xlabel('$$t$$', 'Interpreter', 'latex');
ylabel('$$r$$', 'Interpreter', 'latex');
zlabel('$$\vartheta_{1}(r,t)$$', 'Interpreter', 'latex');
set(gca, 'LineWidth', 1.5, 'FontSize', 12, ...
    'XGrid','on','YGrid','on','ZGrid','on', ...
    'GridLineStyle','--', 'GridColor',[0.75 0.75 0.75], 'GridAlpha',0.6);
colormap(brightBlueOrange(256));
cl = 0.6 * max(abs(caxis)); 
caxis([-cl cl]);


%% 绘制 x2 的变化
figure;
surf(TT, SS, x2', 'EdgeColor', 'none');
xlabel('$$t$$', 'Interpreter', 'latex');
ylabel('$$r$$', 'Interpreter', 'latex');
zlabel('$$\vartheta_{2}(r,t)$$', 'Interpreter', 'latex');
set(gca, 'LineWidth', 1.5, 'FontSize', 12, ...
    'XGrid','on','YGrid','on','ZGrid','on', ...
    'GridLineStyle','--', 'GridColor',[0.75 0.75 0.75], 'GridAlpha',0.6);
colormap(brightBlueOrange(256));
cl = 0.6 * max(abs(caxis)); 
caxis([-cl cl]);
delete(findall(gcf, 'Type', 'colorbar'));
