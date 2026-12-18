clc; clear; close all;
rng(42); % Fixed seed for reproducible results

%% 1. Run Benchmark on Both PU and SU Datasets
datasets = {'dataset_PU.csv', 'dataset_SU.csv'};
targetCols = {'SOP_PU', 'SOP_SU'};
titles = {'Primary User (PU)', 'Secondary User (SU)'};

for d = 1:2
    fprintf('\n======================================================\n');
    fprintf('  TRAINING & EVALUATING MODELS FOR: %s\n', titles{d});
    fprintf('======================================================\n');
    
    % Load dataset
    T = readtable(datasets{d});
    X = horzcat(T.rho_a_dB, T.rho_c_dB);
    Y = T.(targetCols{d});
    
    % Split 80% Training / 20% Testing
    cv = cvpartition(height(T), 'HoldOut', 0.2);
    X_train = X(training(cv), :);
    Y_train = Y(training(cv));
    X_test  = X(test(cv), :);
    Y_test  = Y(test(cv));
    
    % Normalize inputs using training statistics (Section III-A)
    mu_X = mean(X_train, 1);
    sig_X = std(X_train, 0, 1);
    X_train_norm = (X_train - mu_X) ./ sig_X;
    X_test_norm  = (X_test  - mu_X) ./ sig_X;
    X_all_norm   = (X       - mu_X) ./ sig_X;
    
    % ---------------------------------------------------------------------
    % MODEL 1: Paper's Baseline DNN (4 Hidden Layers x 256 Neurons, ReLU)
    % ---------------------------------------------------------------------
    dnn_relu = fitrnet(X_train_norm, Y_train, ...
        'LayerSizes', horzcat(256, 256, 256, 256), ...
        'Activations', 'relu', ...
        'Standardize', false, ...
        'IterationLimit', 500);
    
    tic;
    Y_pred_relu = max(0, min(1, predict(dnn_relu, X_test_norm)));
    time_relu = toc;
    rmse_relu = sqrt(mean((Y_test - Y_pred_relu).^2));
    
    % ---------------------------------------------------------------------
    % MODEL 2: Alternative DL - Smooth Tanh Neural Network (3x128)
    % ---------------------------------------------------------------------
    dnn_tanh = fitrnet(X_train_norm, Y_train, ...
        'LayerSizes', horzcat(128, 128, 128), ...
        'Activations', 'tanh', ...
        'Standardize', false, ...
        'IterationLimit', 500);
    
    tic;
    Y_pred_tanh = max(0, min(1, predict(dnn_tanh, X_test_norm)));
    time_tanh = toc;
    rmse_tanh = sqrt(mean((Y_test - Y_pred_tanh).^2));
    
    % ---------------------------------------------------------------------
    % MODEL 3: Alternative ML - Gaussian Process Regression (GPR)
    % ---------------------------------------------------------------------
    gpr_model = fitrgp(X_train_norm, Y_train, ...
        'KernelFunction', 'ardsquaredexponential', ...
        'Standardize', false);
    
    tic;
    Y_pred_gpr = max(0, min(1, predict(gpr_model, X_test_norm)));
    time_gpr = toc;
    rmse_gpr = sqrt(mean((Y_test - Y_pred_gpr).^2));
    
    % ---------------------------------------------------------------------
    % Print Comparison Table (Matches Paper Tables III & IV)
    % ---------------------------------------------------------------------
    ModelNames = {'Paper Baseline DNN (ReLU 4x256)'; ...
                  'Alternative: Smooth Tanh NN (3x128)'; ...
                  'Alternative: Gaussian Process (GPR)'};
    Test_RMSE  = vertcat(rmse_relu, rmse_tanh, rmse_gpr);
    Inf_Time_s = vertcat(time_relu, time_tanh, time_gpr);
    disp(table(ModelNames, Test_RMSE, Inf_Time_s));
    
    % ---------------------------------------------------------------------
    % Plot Overlaid Predictions on Middle Satellite SNR Curve
    % ---------------------------------------------------------------------
    rho_a_vals = unique(T.rho_a_dB);
    target_rho_a = rho_a_vals(2); % Middle SNR (15 dB for PU, 10 dB for SU)
    idx = (T.rho_a_dB == target_rho_a);
    
    rho_c_plot  = T.rho_c_dB(idx);
    y_true_plot = Y(idx);
    y_relu_plot = max(1e-4, predict(dnn_relu, X_all_norm(idx, :)));
    y_tanh_plot = max(1e-4, predict(dnn_tanh, X_all_norm(idx, :)));
    y_gpr_plot  = max(1e-4, predict(gpr_model, X_all_norm(idx, :)));
    
    figure('Name', sprintf('%s - Model Comparison', titles{d}), 'Color', 'w');
    semilogy(rho_c_plot, y_true_plot, 'ko', 'MarkerIndices', 1:20:length(rho_c_plot), ...
        'LineWidth', 1.5, 'DisplayName', 'Monte Carlo (Ground Truth)'); hold on;
    semilogy(rho_c_plot, y_relu_plot, 'b-', 'LineWidth', 1.8, ...
        'DisplayName', sprintf('Paper ReLU DNN (RMSE: %.4f)', rmse_relu));
    semilogy(rho_c_plot, y_tanh_plot, 'r--', 'LineWidth', 1.8, ...
        'DisplayName', sprintf('Tanh DNN (RMSE: %.4f)', rmse_tanh));
    semilogy(rho_c_plot, y_gpr_plot, 'g-.', 'LineWidth', 1.8, ...
        'DisplayName', sprintf('GPR Model (RMSE: %.4f)', rmse_gpr));
    
    grid on;
    xlabel('Transmit SNR of ST (\rho_c dB)', 'FontSize', 11, 'FontWeight', 'bold');
    ylabel(sprintf('SOP of %s', titles{d}), 'FontSize', 11, 'FontWeight', 'bold');
    title(sprintf('%s: MC Ground Truth vs. AI Models (\\rho_a = %d dB)', titles{d}, target_rho_a));
    legend('Location', 'southwest');
    ylim(horzcat(1e-3, 1.2));
end
