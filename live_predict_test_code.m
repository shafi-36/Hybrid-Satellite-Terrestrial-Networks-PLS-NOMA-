clc; clear;

%% 1. Train Winning GPR Model on Primary User Dataset (dataset_PU.csv)
T_PU = readtable('dataset_PU.csv');
X_PU = horzcat(T_PU.rho_a_dB, T_PU.rho_c_dB);
Y_PU = T_PU.SOP_PU;

% Save normalization statistics from training data
mu_PU  = mean(X_PU, 1);
sig_PU = std(X_PU, 0, 1);
X_PU_norm = (X_PU - mu_PU) ./ sig_PU;

gpr_PU = fitrgp(X_PU_norm, Y_PU, ...
    'KernelFunction', 'ardsquaredexponential', ...
    'Standardize', false);

%% 2. Live Test on Brand-New PU Input Pair (NOT in CSV!)
new_rho_a_PU = 18.0;    % Unseen Satellite SNR (CSV only had 10, 15, 25)
new_rho_c_PU = 12.5;    % Unseen Relay SNR

new_input_PU = horzcat(new_rho_a_PU, new_rho_c_PU);
new_input_PU_norm = (new_input_PU - mu_PU) ./ sig_PU;

tic;
predicted_SOP_PU = predict(gpr_PU, new_input_PU_norm);
pred_time_PU = toc;

fprintf('--- LIVE PRIMARY USER (PU) PREDICTION ---\n');
fprintf('Input  : Satellite SNR = %.1f dB, Relay SNR = %.1f dB\n', new_rho_a_PU, new_rho_c_PU);
fprintf('Output : Predicted SOP = %.5f  (Computed in %.5f seconds)\n\n', predicted_SOP_PU, pred_time_PU);

%% 3. Train Winning GPR Model on Secondary User Dataset (dataset_SU.csv)
T_SU = readtable('dataset_SU.csv');
X_SU = horzcat(T_SU.rho_a_dB, T_SU.rho_c_dB);
Y_SU = T_SU.SOP_SU;

mu_SU  = mean(X_SU, 1);
sig_SU = std(X_SU, 0, 1);
X_SU_norm = (X_SU - mu_SU) ./ sig_SU;

gpr_SU = fitrgp(X_SU_norm, Y_SU, ...
    'KernelFunction', 'ardsquaredexponential', ...
    'Standardize', false);

%% 4. Live Test on Brand-New SU Input Pair (NOT in CSV!)
new_rho_a_SU = 7.0;     % Unseen Satellite SNR (CSV only had 5, 10, 20)
new_rho_c_SU = 22.4;    % Unseen Relay SNR

new_input_SU = horzcat(new_rho_a_SU, new_rho_c_SU);
new_input_SU_norm = (new_input_SU - mu_SU) ./ sig_SU;

tic;
predicted_SOP_SU = predict(gpr_SU, new_input_SU_norm);
pred_time_SU = toc;

fprintf('--- LIVE SECONDARY USER (SU) PREDICTION ---\n');
fprintf('Input  : Satellite SNR = %.1f dB, Relay SNR = %.1f dB\n', new_rho_a_SU, new_rho_c_SU);
fprintf('Output : Predicted SOP = %.5f  (Computed in %.5f seconds)\n', predicted_SOP_SU, pred_time_SU);
