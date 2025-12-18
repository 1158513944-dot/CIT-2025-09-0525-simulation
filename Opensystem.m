clc
clear
close all
tic

n=2;%系统状态变量维数
N=1;%网络节点数
ts=0.05;        %ts:=t_sample,时间采样周期
xs=0.2;         %xs:=x_sample,空间采样周期
theta=0.1;
%Pr=0.5;%姒傜巼鍊?
a=0;b=6;       %空间区间 [a, b]
%h0=b-a;
ht=0.001;               %时间步长（时间离散间隔）
hx=0.1;                 %空间步长（注意需保证 hx<0.8才稳定）
T=25;                   %模拟总时间
Nt=fix(T/ht)+1;         %时间节点总数
Nx=fix((b-a)/hx)+1;     %空间节点总数


%系统中的系数矩阵
% UU=pi^2/hab^2*Upsilon;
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
pii=[-0.1,0.1;0.8,-0.8];
d1=1.2555;
d2=0.6789;

a1=-1.5;
a2=1.5;
Gamma=0.2678;
deta=0.5;
r1=0.0781;
r2=0.2985;

pivar=0.2207;
tao_bar=0.1;
alpha=0.2;
beta=0.2;
L=1;
L_m=0.8;
K1=[ 134.1587  76.6744
   24.9742   15.1842];


L0=1.0e+04*[ -5.3777,   -3.7158;
   -5.9986  , -3.5296];


L1=1.0e+04*[ 5.2989 ,   3.6266;
    7.4760  ,  4.8219];
% K1=1.0e-16 *[0.2418    0.0550
%             -0.3560   -0.0320];
% L0=[-3.8670   -0.2948
%      0.1534    0.9708];
% L1=[0.1678   -0.0808
%     0.5679    0.4835];
t=0:ht:T;  %时间向量
x=a:hx:b;  %空间向量

% 初始函数设定（满足Dirichlet边界条件）
y1=0.6*sin(pi*(2*x-(b+a))/(2*(b-a)))+cos(pi*(3*x-(b+a))/(3*(b-a)));      % 此处需确保边界值满足Dirichlet条件
y2=-0.9*sin(pi/8*(2*x-(b+a))/(2*(b-a)));     % 此处需确保边界值满足Dirichlet条件

%%延迟处理
taut=1;                % 延迟时间
tauts=fix(taut/ht)+1;  % 延迟步数
delta=0.8;             % 丢包率
j=0;
for k=1:(fix(T/ht)+1)
    td(k)=max(1,k-tauts);   % 保证索引不小于1
end
% 初始化系统状态变量的空间分布?
z1=zeros(Nt,Nx);  % 初始化系统状态z1的空间分布
z2=zeros(Nt,Nx);  % 初始化系统状态z2的空间分布
v1=zeros(Nt,Nx);  
v2=zeros(Nt,Nx);  
ee0=zeros(Nt,Nx);  
vv0=zeros(n*N,3);%临时扩维状态向量（6目标节点扩维）
zz=zeros(n*N,3);%临时扩维状态向量（6网络节点扩维）

u=zeros(Nt,Nx);
u1=zeros(Nt,Nx); % 未受攻击控制输入
u2=zeros(Nt,Nx); % 攻击期间控制输入

% af=zeros(Nt,Nx);  %鏀诲嚮鍑芥暟


% aff=zeros(n,1);  %涓存椂鏀诲嚮鍑芥暟
% f=zeros(n,1);    %涓存椂婵?椿鍑芥暟鍚戦噺1
% ff=zeros(n,1);   %涓存椂婵?椿鍑芥暟鍚戦噺2


z=zeros(n,3);      % 临时存储采样状态变量矩阵，用于目标点状态采样
v=zeros(n,3);      % 临时存储采样状态变量矩阵，用于目标点状态采样

% 状态初始化
z1(1,:)=y1;
z2(2,:)=y2;
v1(1,:)=-0.8*y1;
v2(2,:)=0.2*y2;

% % %初始化向量预留空间设定
% w1=zeros(Nt,Ns);
% w2=zeros(Nt,Ns);%目标节点
% w11=zeros(Nt,Ns);
% w21=zeros(Nt,Ns);%网络节点1

f1=zeros(Nt,Nx);
f2=zeros(Nt,Nx);%目标节点
f11=zeros(Nt,Nx);
f21=zeros(Nt,Nx);%网络节点1

u11=zeros(Nt,Nx);
u21=zeros(Nt,Nx);%网络节点3 控制函数
ppg=zeros(Nt,Nx);%攻击函数

f=zeros(n,1);%临时激活函数向量

ee=zz-vv0;%临时误差扩维
ff=zeros(n*N,n);%临时扩维激活函数向量
een=zeros(1,Nt);%扩维误差范数

ee0=[z1(1,:)-v1(1,:),z2(1,:)-v2(1,:)];
een(1,1)=(norm(ee0,2)^2*hx)^0.5;%扩维误差初始范数值
%激活函数
f1=tanh(z1);
f2=tanh(z2);
f11=tanh(v1);
f21=tanh(v2);


%有限差分方法求解
for k=2:Nt
    for p=2:(Nx-1)      
         z=[z1(k-1,p+1),z1(k-1,p),z1(k-1,p-1)
             z2(k-1,p+1),z2(k-1,p),z2(k-1,p-1)];
         f1=A1*tanh(z(:,2));   fb1=Ad2*tanh([z1(td(k-1),p);z2(td(k-1),p)]);   
         %ww0=[w;w;w;w;w;w];
         v=[v1(k-1,p+1),v1(k-1,p),v1(k-1,p-1)
             v2(k-1,p+1),v2(k-1,p),v2(k-1,p-1)]; 
         
    % 时空采样点索引换算
         tk=fix(fix(t(k-1)/ts)*ts/ht)+1;          % 第 k-1 时刻对应的时间采样点索引
         ttk=fix(fix(t(k)/ts)*ts/ht)+1;           % 第 k 时刻对应的时间采样点索引
         xp=fix(fix((x(p-1)-a)/xs)*xs/hx)+1;      % 第 p-1 空间位置对应的空间采样点索引
         xxp=fix(fix((x(p)-a)/xs)*xs/hx)+1;       % 第 p 空间位置对应的空间采样点索引
         
    % 构造 et_k（估计值）：取时间 tk、空间 xp 和 xxp 处四个状态量的均值，作为控制器的输入观测值
         etk=[z1(tk,xp)-v1(tk,xp);z2(tk,xp)-v2(tk,xp)];
         eetk=[z1(ttk,xxp)-v1(ttk,xxp);z2(ttk,xxp)-v2(ttk,xxp)];
%        pp=1*[(theta^2/12)^0.5*sin(t(tk)+x(xxp));(theta^2/12)^0.5*sin(t(tk)+x(xxp))];%欺骗攻击值  
       
       w_t=[(1 + 2 * x(xp)) * exp(-1.5 *t(tk));(1 + 2 * x(xp)) * exp(-1.5 *t(tk))];%外部扰动
        w1_t=[(1 + 2 * x(xxp)) * exp(-1.5 *t(ttk));(1 + 2 * x(xxp)) * exp(-1.5 *t(ttk))];%外部扰动
       fbb=F1*w_t; 
       ffbb=F1*w1_t; 
    
%        pp=1*[(theta^2/12)^0.5*sin(t(ttk)+x(xxp));(theta^2/12)^0.5*sin(t(ttk)+x(xxp))];%欺骗攻击值   
%        ppg(k-1,p-1)=(theta^2/12)^0.5*cos(t(ttk)+x(xxp));%欺骗攻击值
         ppg=[tanh(0.2*C*etk)];%欺骗攻击值
         ee=z-v; 
         ff=A1*tanh(v(:,2));ffb1=Ad2*tanh([v1(td(k-1),p);v2(td(k-1),p)]);   
      
         %有限差分方法求解系统
        z(:,2)=z(:,2)+ht*(Upsilon*(z(:,1)-2*z(:,2)+z(:,3))/hx^2+f1+fb1+fbb);
      
      
        %数值解存储
        z1(k,p)=z(1,2);z2(k,p)=z(2,2);
        v1(k,p)=v(1,2);v2(k,p)=v(2,2);
        
%         u11(i,j)=Kw(1,:)*[(w1(mmb,mmsb)-w11(mmb,mmsb));(w1(mmb,mmsb)-w21(mmb,mmsb))];
%          u21(i,j)=Kw(2,:)*[(w11(mmb,mmsb)-w1(mmb,mmsb));(w21(mmb,mmsb)-w2(mmb,mmsb))];
% 
        v(:,2)=v(:,2)+ht*(Upsilon*(v(:,1)-2*v(:,2)+v(:,3))/hx^2+A1*v(:,2)+ffb1-L0*eetk+ffbb);
    end
   ee0=[z1(k,:)-v1(k,:),z2(k,:)-v2(k,:)];
     ee2=[z1(k,:),z2(k,:)];
%      ee4=[w11(i,:),w21(i,:)];
     een(3,k)=(norm(ee2,2)^2*hx)^0.5; 
%       een(5,i)=(norm(ee4,2)^2*hs)^0.5; 
een(1,k)=(norm(ee0,2)^2*hx)^0.5; 
z_norm(1,k)=sqrt(sum(z1(k,:).^2 + z2(k,:).^2));
end
error1 = z1 - v1;
error2 = z2 - v2;
error_norm1 = sqrt(sum(error1.^2, 2));
error_norm2 = sqrt(sum(error2.^2, 2));


%% === 图1 ===
figure;
surf(t, x, z1', 'EdgeColor', 'none'); 
xlabel('$$t$$', 'Interpreter', 'latex');
ylabel('$$r$$', 'Interpreter', 'latex');
zlabel('$$\vartheta_{1}(r,t)$$', 'Interpreter', 'latex');
set(gca, 'LineWidth', 1.5, 'FontSize', 12, ...
    'XGrid','on','YGrid','on','ZGrid','on', ...
    'GridLineStyle','--', 'GridColor',[0.75 0.75 0.75], 'GridAlpha',0.6);
colormap(brightBlueOrange(256));
cl = 0.6 * max(abs(caxis));
caxis([-cl cl]);
delete(findall(gcf,'Type','colorbar')); 



%% === 图2 ===
figure;
surf(t, x, z2', 'EdgeColor', 'none');
xlabel('$$t$$', 'Interpreter', 'latex');
ylabel('$$r$$', 'Interpreter', 'latex');
zlabel('$$\vartheta_{2}(r,t)$$', 'Interpreter', 'latex');
set(gca, 'LineWidth', 1.5, 'FontSize', 12, ...
    'XGrid','on','YGrid','on','ZGrid','on', ...
    'GridLineStyle','--', 'GridColor',[0.75 0.75 0.75], 'GridAlpha',0.6);
colormap(brightBlueOrange(256));
cl = 0.6 * max(abs(caxis));
caxis([-cl cl]);
delete(findall(gcf,'Type','colorbar'));



%% === 图3 ===
figure;
plot(t, een(3,:), 'b', 'LineWidth', 2.5, 'DisplayName', '$$\|e_1(r,t)\|$$');
hold on;
plot(t, een(1,:), 'Color', [1 0.5 0], ...   % 亮橙色
    'LineWidth', 2.5, ...
    'DisplayName', '$$\|e_2(r,t)\|$$');

xlabel('$$\mathrm{Time(s)}$$', 'Interpreter', 'latex');
ylabel('$$\|e(r,t)\|$$', 'Interpreter', 'latex');

lgd = legend('show');
set(lgd, 'Interpreter', 'latex', 'Location', 'northeast');

% 应用网格风格
apply_paper_grid(gca, [], []);  


%% === 图4：欺骗攻击 f1(r,t) ===

f1_values = (theta^2/12) * sin( t(:) + x(:).' );  

[TT, XX] = meshgrid(t, x);

figure;
surf(TT, XX, f1_values', 'EdgeColor', 'none');
xlabel('$$t$$', 'Interpreter', 'latex');
ylabel('$$r$$', 'Interpreter', 'latex');       
zlabel('$$f(r,t)$$', 'Interpreter', 'latex');

set(gca, 'LineWidth', 1.5, 'FontSize', 12, ...
    'XGrid','on','YGrid','on','ZGrid','on', ...
    'GridLineStyle','--', 'GridColor',[0.75 0.75 0.75], 'GridAlpha',0.6);

colormap(brightBlueOrange(256));
cl = 0.6 * max(abs(caxis));
caxis([-cl cl]);
delete(findall(gcf, 'Type', 'colorbar'));
