# Physical Layer Security Prediction in NOMA-Enabled Hybrid Satellite-Terrestrial Networks

This repository contains MATLAB scripts to simulate, visualize, and predict the **Secrecy Outage Probability (SOP)** of a **NOMA-Enabled Overlay Cognitive Hybrid Satellite-Terrestrial Network (NOMA-OCHSTN) with Adaptive Relaying**, based on the IEEE I5CPS-2026 paper by **Abdul Hadi K. K. and A. V. Babu**.

Instead of waiting several minutes for heavy Monte Carlo math simulations to check wireless security risks, this project trains Machine Learning and Deep Learning models to predict the exact same security curves in **under 0.05 seconds**.

---

## 📖 Quick Glossary: What Is This Project About?

* **Hybrid Satellite-Terrestrial Network:** A satellite in space sends a signal to a **Primary User (PU)**. When clouds or distance block the direct signal, a ground relay tower helps forward it.
* **Overlay Cognitive + NOMA:** In return for helping the Primary User, the ground tower is allowed to send its own message to a nearby **Secondary User (SU)** at the exact same time and frequency by splitting signal power (80% to PU, 20% to SU).
* **Adaptive Relaying:** The ground tower checks first if the Primary User already heard the satellite clearly. If yes, the tower stays quiet to save power and prevent hackers from overhearing.
* **Secrecy Outage Probability (SOP):** The percentage chance (from `0` to `1`) that a passive hacker (**Eavesdropper**) gets a strong enough signal to break security. **Lower SOP = Safer connection.**

---

## 📂 Project Files & Workflow

This project is organized into **3 sequential MATLAB scripts**:

### 1. `code_1_generate_csv.m` — Data Generation (Virtual Laboratory)
* **What it does:** Simulates the wireless network equations from the research paper to build ground-truth datasets.
* **How it works:** 
  * Sweeps across different **Satellite SNRs ($\rho_a$)** and **Ground Relay SNRs ($\rho_c$)**.
  * For every single $(\rho_a, \rho_c)$ pair, it runs **1,00,000 ($10^5$) Monte Carlo trials** with random satellite fading (Shadowed-Rician) and ground fading (Rayleigh) to calculate the average Secrecy Outage Probability.
* **Output Produced:**
  * `dataset_PU.csv` (1,503 rows for Primary User: $\rho_a \in \{10, 15, 25\}\text{ dB}$, $\rho_c \in [-10, 40]\text{ dB}$)
  * `dataset_SU.csv` (2,193 rows for Secondary User: $\rho_a \in \{5, 10, 20\}\text{ dB}$, $\rho_c \in [-24, 49]\text{ dB}$)

---

### 2. `code_2_verify_plots.m` — Graph Verification
* **What it does:** Reads the two generated CSV files and plots the security curves on a logarithmic scale (`semilogy`) to verify that our simulation matches the physics in the research paper.
* **How it works:** Plots Ground Relay SNR ($\rho_c$) on the horizontal X-axis against Secrecy Outage Probability (`SOP`) on the vertical Y-axis for each Satellite SNR ($\rho_a$).
* **Output Produced:**
  * **Primary User (PU) Plot:** Shows the failure rate dropping as the ground relay boosts weak satellite signals, then flattening safely due to adaptive relaying.
  * **Secondary User (SU) Plot:** Shows a distinct **"U-shaped" curve**—high failure on the left (relay too quiet), dropping to `~0.002` in the middle sweet spot (relay loud enough for SU at 1 km, too weak for hacker at 10 km), and rising on the right (relay too loud, leaking data to the hacker).

---

### 3. `code_3_compare_models.m` (or `test_code_file.m`) — AI Training & Benchmarking
* **What it does:** Trains three different AI/ML models on 80% of the CSV data and tests them on the remaining 20% unseen data to compare accuracy and prediction speed.
* **How it works:** Normalizes the input SNRs, trains each model to map $(\rho_a, \rho_c) \rightarrow \text{SOP}$, measures prediction error (**Test RMSE**) and inference speed (**seconds**), and overlays the AI predictions directly onto the Monte Carlo dots.
* **Output Produced:**
  * **Comparison Tables** in the MATLAB Command Window showing RMSE and inference times.
  * **Overlaid Prediction Graphs** proving the AI curves match the Monte Carlo ground truth.

---

## 🧠 Simple Definitions of the Models Used

1. **Paper Baseline DNN (`ReLU 4×256` Deep Neural Network)**
   * **What it is:** A neural network with 4 hidden layers of 256 artificial neurons each, using **ReLU** (Rectified Linear Unit) activation functions.
   * **How it works:** ReLU acts like a simple switch (outputting `0` for negative numbers and passing positive numbers straight through). Stacking hundreds of these switches lets the network approximate complex curves using tiny straight-line segments.

2. **Smooth Tanh Neural Network (`Tanh 3×128`)**
   * **What it is:** A 3-layer neural network that uses the **Hyperbolic Tangent (`tanh`)** activation function instead of ReLU.
   * **How it works:** `tanh` squashes all numbers smoothly into an S-shaped curve between `-1` and `+1`. While great for gentle waves, it struggled slightly in the deep logarithmic valley (`10^-3`) of the Secondary User curve compared to ReLU and GPR.

3. **Gaussian Process Regression (`GPR`)**
   * **What it is:** A non-parametric, probability-based Machine Learning model (`fitrgp` with an ARD Squared Exponential kernel).
   * **How it works:** Instead of fitting fixed weights like a neural network, GPR looks at how close new test points are to known training points and draws the smoothest possible curve connecting them. It achieved the **lowest prediction error** across both datasets.

---

## 📊 Experimental Results Summary

| Model | PU Test RMSE *(Lower = Better)* | SU Test RMSE *(Lower = Better)* | Inference Time |
| :--- | :---: | :---: | :---: |
| **Paper Baseline DNN (`ReLU 4×256`)** | `0.00139` | `0.00103` | `~0.019 s` |
| **Smooth Tanh NN (`3×128`)** | `0.00228` | `0.01759` | `~0.010 s` |
| **Gaussian Process Regression (`GPR`)** | **`0.00137` (Best)** | **`0.00086` (Best)** | `~0.032 s` |

### Key Takeaways
* **Highest Accuracy:** **GPR** outperformed the research paper's baseline DNN on both Primary User (`0.00137`) and Secondary User (`0.00086`) test sets.
* **Massive Speedup:** All trained models predicted the test curves in **under 0.05 seconds**, compared to the **several minutes** required by full Monte Carlo simulations.

---

## 🚀 How to Run
1. Open MATLAB (requires *Statistics and Machine Learning Toolbox*).
2. Run `code_1_generate_csv.m` to create `dataset_PU.csv` and `dataset_SU.csv`.
3. Run `code_2_verify_plots.m` to inspect the raw simulation curves.
4. Run `code_3_compare_models.m` to train the models, view the benchmark tables, and plot the overlaid AI predictions.
