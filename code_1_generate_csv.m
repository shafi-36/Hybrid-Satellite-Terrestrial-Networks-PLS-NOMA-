clc; clear;
rng(42); % Fixed seed for reproducible results

%% 1. System & Topology Parameters (From Section IV, Page 4)
N_MC = 1e5;                 % 10^5 Monte Carlo trials per sample (Tables I & II)
L = 1;                      % Number of eavesdroppers (worst-case cluster at (10,0) km)

% Distances in km (PT=(0,3600), ST=(0,0), PD=(0,1.5), SD=(0,1), E=(10,0))
d_ab = sqrt((0-0)^2 + (3600-1.5)^2);   % PT to PD (~3598.5 km)
d_ac = 3600;                           % PT to ST (3600 km)
d_ae = sqrt((0-10)^2 + (3600-0)^2);    % PT to E (~3600.01 km)
d_cb = 1.5;                            % ST to PD (1.5 km)
d_cd = 1.0;                            % ST to SD (1.0 km)
d_ce = 10.0;                           % ST to E (10.0 km)

% Mean terrestrial Rayleigh channel power gains: lambda_ij = (d_ij / d0)^(-alpha)
alpha_pl = 3; d0 = 1;
lambda_cb = (d_cb / d0)^(-alpha_pl);
lambda_cd = (d_cd / d0)^(-alpha_pl);
lambda_ce = (d_ce / d0)^(-alpha_pl);

% Satellite Shadowed-Rician parameters (Frequent Heavy Shadowing, Page 4)
m_s = 1; b_s = 0.063; Omega_s = 0.0007;

% NOMA, Relaying, and Secrecy Rate Parameters (Sections II & IV)
alpha_b = 0.8;              % NOMA power allocation for PD (alpha_b > alpha_d)
alpha_d = 0.2;              % NOMA power allocation for SD (alpha_b + alpha_d = 1)
mu = 1.0;                   % ST power factor when acting alone (0 < mu <= 1)
beta_sic = 0.01;            % Imperfect SIC factor at SD (Fig. 7d baseline)

R_th = 0.5;                 % Target data rate (bps/Hz)
gamma_th = 2^(2*R_th) - 1;  % Decoding SNR threshold: 2^(2*R_th) - 1
R_sec_th = 0.5;             % Target secrecy rate threshold (bps/Hz, Page 4)

%% 2. Generate Table I Dataset: Primary User (PU)
fprintf('Generating Table I Dataset (PU)...\n');
rho_a_PU =horzcat(10, 15, 25);            % Satellite SNR in dB
rho_c_PU = -10:0.1:40;              % Relay SNR in dB (step 0.1)
data_PU = zeros(length(rho_a_PU) * length(rho_c_PU), 3);
row = 1;

for ia = 1:length(rho_a_PU)
    rho_a = 10^(rho_a_PU(ia)/10);
    for ic = 1:length(rho_c_PU)
        rho_c = 10^(rho_c_PU(ic)/10);
        
        % Generate N_MC random channels
        norm_sr = (Omega_s + 2*b_s);
        h2_ab = sample_shadowed_rician(m_s, b_s, Omega_s, N_MC)/norm_sr;
        h2_ac = sample_shadowed_rician(m_s, b_s, Omega_s, N_MC)/norm_sr;
        h2_ae = max(sample_shadowed_rician(m_s, b_s, Omega_s, N_MC, L), [], 1);
        
        h2_cb = exprnd(lambda_cb, 1, N_MC);
        h2_ce = max(exprnd(lambda_ce, L, N_MC), [], 1);
        
        % Slot 1 SNRs
        Gamma_b_xb = rho_a .* h2_ab;
        Gamma_c_xb = rho_a .* h2_ac;
        Gamma_ae_xb = rho_a .* h2_ae;
        R_sec_dir = max(0, 0.5 * log2((1 + Gamma_b_xb) ./ (1 + Gamma_ae_xb)));
        
        % Slot 2 Relaying SINRs (Eq. 7 & Eq. 10)
        Gamma_2_b_xb = (h2_cb .* alpha_b .* rho_c) ./ (1 + h2_cb .* alpha_d .* rho_c);
        Gamma_2_e_xb = alpha_b .* rho_c .* h2_ce;
        R_sec_rel = max(0, 0.5 * log2((1 + Gamma_2_b_xb) ./ (1 + Gamma_2_e_xb)));
        
        % Adaptive Relaying PU Outage Events (Eq. 19)
        event1 = (Gamma_b_xb >= gamma_th) & (R_sec_dir < R_sec_th);
        event2 = (Gamma_b_xb < gamma_th) & (Gamma_c_xb >= gamma_th) & (R_sec_rel < R_sec_th);
        event3 = (Gamma_b_xb < gamma_th) & (Gamma_c_xb < gamma_th);
        
        sop_pu = mean(event1 | event2 | event3);
        data_PU(row, :) = [rho_a_PU(ia), round(rho_c_PU(ic), 1), sop_pu];
        row = row + 1;
    end
end

T_PU = array2table(data_PU, 'VariableNames', {'rho_a_dB', 'rho_c_dB', 'SOP_PU'});
writetable(T_PU, 'dataset_PU.csv');
fprintf('Saved dataset_PU.csv (%d rows)\n', height(T_PU));

%% 3. Generate Table II Dataset: Secondary User (SU)
fprintf('Generating Table II Dataset (SU)...\n');
rho_a_SU =horzcat(5, 10, 20);             % Satellite SNR in dB
rho_c_SU = -24:0.1:49;              % Relay SNR in dB (step 0.1)
data_SU = zeros(length(rho_a_SU) * length(rho_c_SU), 3);
row = 1;

for ia = 1:length(rho_a_SU)
    rho_a = 10^(rho_a_SU(ia)/10);
    for ic = 1:length(rho_c_SU)
        rho_c = 10^(rho_c_SU(ic)/10);
        
        % Generate N_MC random channels
        
        h2_ac = sample_shadowed_rician(m_s, b_s, Omega_s, N_MC)/norm_sr;
        h2_cd = exprnd(lambda_cd, 1, N_MC)/norm_sr;
        h2_ce = max(exprnd(lambda_ce, L, N_MC), [], 1);
        
        Gamma_c_xb = rho_a .* h2_ac;
        
        % Slot 2 SINRs at SD and Eavesdropper (Eq. 8, 9, 11)
        Gamma_d_xb = (h2_cd .* alpha_b .* rho_c) ./ (1 + h2_cd .* alpha_d .* rho_c);
        Gamma_d_xd_noma  = (h2_cd .* alpha_d .* rho_c) ./ (1 + beta_sic .* h2_cd .* alpha_b .* rho_c);
        Gamma_d_xd_alone = h2_cd .* mu .* rho_c;
        
        Gamma_e_xd_noma  = alpha_d .* rho_c .* h2_ce;
        Gamma_e_xd_alone = mu .* rho_c .* h2_ce;
        
        R_sec_rel   = max(0, 0.5 * log2((1 + Gamma_d_xd_noma) ./ (1 + Gamma_e_xd_noma)));
        R_sec_alone = max(0, 0.5 * log2((1 + Gamma_d_xd_alone) ./ (1 + Gamma_e_xd_alone)));
        
        % Adaptive Relaying SU Outage Events (Eq. 20)
        event1 = (Gamma_c_xb >= gamma_th) & (Gamma_d_xb < gamma_th);
        event2 = (Gamma_c_xb >= gamma_th) & (Gamma_d_xb >= gamma_th) & (R_sec_rel < R_sec_th);
        event3 = (Gamma_c_xb < gamma_th) & (R_sec_alone < R_sec_th);
        
        sop_su = mean(event1 | event2 | event3);
        data_SU(row, :) = [rho_a_SU(ia), round(rho_c_SU(ic), 1), sop_su];
        row = row + 1;
    end
end

T_SU = array2table(data_SU, 'VariableNames', {'rho_a_dB', 'rho_c_dB', 'SOP_SU'});
writetable(T_SU, 'dataset_SU.csv');
fprintf('Saved dataset_SU.csv (%d rows)\n', height(T_SU));

%% Helper Function: Shadowed-Rician Channel Power Gain |h|^2 Generator
function h2 = sample_shadowed_rician(m, b, Omega, N, L)
    if nargin < 5, L = 1; end
    % Gamma-distributed shadowing amplitude squared (mean = Omega, shape = m)
    Z = gamrnd(m, Omega / m, L, N);
    % Complex Gaussian multipath + Line-of-Sight component
    multipath = sqrt(b) .* (randn(L, N) + 1i * randn(L, N));
    h = sqrt(Z) + multipath;
    h2 = abs(h).^2;
end
