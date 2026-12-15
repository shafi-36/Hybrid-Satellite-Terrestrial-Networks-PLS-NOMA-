clc; clear; close all;

%% 1. Load Generated CSV Datasets
T_PU = readtable('dataset_PU.csv');
T_SU = readtable('dataset_SU.csv');

%% 2. Plot Figure 4: SOP of Primary User (PU) vs Relay SNR (rho_c)
figure('Name', 'Fig. 4 Verification - SOP of PU', 'Color', 'w');
rho_a_PU_vals = unique(T_PU.rho_a_dB);
markers_PU = {'-o', '-s', '-^'};

for i = 1:length(rho_a_PU_vals)
    val = rho_a_PU_vals(i);
    idx = (T_PU.rho_a_dB == val);

    % Plot every 25th marker so the curve looks clean like Fig. 4
    semilogy(T_PU.rho_c_dB(idx), T_PU.SOP_PU(idx), markers_PU{i}, ...
        'LineWidth', 1.5, 'MarkerIndices', 1:25:sum(idx), ...
        'DisplayName', sprintf('Sim (adaptive relay) \\rho_a = %d dB', val));
    hold on;
end

grid on;
xlabel('Transmit SNR of ST (\rho_c dB)', 'FontSize', 11, 'FontWeight', 'bold');
ylabel('SOP of PU', 'FontSize', 11, 'FontWeight', 'bold');
title('Verification of Fig. 4: SOP of PU (Adaptive Relaying)', 'FontSize', 12);
legend('Location', 'southwest');
xlim(horzcat(-10, 40));
ylim(horzcat(1e-3, 1.2));

%% 3. Plot Figure 5: SOP of Secondary User (SU) vs Relay SNR (rho_c)
figure('Name', 'Fig. 5 Verification - SOP of SU', 'Color', 'w');
rho_a_SU_vals = unique(T_SU.rho_a_dB);
markers_SU = {'-o', '-s', '-^'};

for i = 1:length(rho_a_SU_vals)
    val = rho_a_SU_vals(i);
    idx = (T_SU.rho_a_dB == val);

    % Plot every 30th marker so the U-shaped curve is easy to read
    semilogy(T_SU.rho_c_dB(idx), T_SU.SOP_SU(idx), markers_SU{i}, ...
        'LineWidth', 1.5, 'MarkerIndices', 1:30:sum(idx), ...
        'DisplayName', sprintf('Sim \\rho_a = %d dB', val));
    hold on;
end

grid on;
xlabel('Transmit SNR of ST (\rho_c dB)', 'FontSize', 11, 'FontWeight', 'bold');
ylabel('SOP of SU', 'FontSize', 11, 'FontWeight', 'bold');
title('Verification of Fig. 5: SOP of SU (Adaptive Relaying)', 'FontSize', 12);
legend('Location', 'southwest');
xlim(horzcat(-24, 49));
ylim(horzcat(1e-3, 1.2));
