%% =========================================================================
%  LAB 2 – Ku-Band Link Budget Analysis
%  GEO / MEO / LEO Satellite Communication
%  =========================================================================
%  Covers:
%    Step 1  – Define link parameters (struct P)
%    Step 2/3 – Helpers (end of file): slant range, full link budget
%    Step 4  – Plot 1: Received power vs orbit altitude
%    Step 5  – Plot 2: Link margin vs elevation angle
%    Bonus   – Tabulated summary at 30° elevation for GEO / MEO / LEO
% =========================================================================

clear; clc; close all;

%% =========================================================================
%  STEP 1 – Link Parameters
%  =========================================================================

% --- Frequencies & bandwidth ---
P.f_DL = 12e9;       % Hz  – downlink frequency  (Ku-band)
P.f_UL = 14e9;       % Hz  – uplink frequency    (Ku-band)
P.B    = 36e6;       % Hz  – transponder bandwidth
P.modBits  = 2;      % bits/symbol – QPSK
P.codeRate = 2/3;    % FEC code rate
P.rolloff  = 0.20;   % pulse-shaping roll-off
P.R_b  = 40e6;       % bps – information rate (fills the 36 MHz transponder)
% QPSK carries at most 2 bits/s/Hz before coding, so the information rate must
% satisfy  R_b/(modBits*codeRate)*(1+rolloff) <= B.  This is checked below.

% --- Satellite (Tx on downlink, Rx on uplink) ---
P.P_sat_dBW  = 20;   % dBW  – satellite Tx power (100 W)
P.G_sat_dBi  = 35;   % dBi  – satellite antenna gain
P.GoverT_sat = 5;    % dB/K – satellite G/T (uplink receive figure)
P.L_sat_dB   = 1;    % dB   – satellite feeder / misc losses

% --- Ground station (Tx on uplink, Rx on downlink) ---
P.P_gs_dBW   = 26;   % dBW  – ground HPA power (400 W)
P.G_gs_dBi   = 45;   % dBi  – 1.8 m Ku-band dish
P.T_sys_K    = 150;  % K    – ground system noise temperature
P.L_gs_dB    = 1;    % dB   – ground feeder / misc losses

% --- Propagation & environmental losses ---
P.L_zenith_dB   = 0.5;   % dB – zenith clear-sky atmospheric attenuation
P.L_rain_dB     = 2;     % dB – rain-fade reserve (light rain; heavy tropical
                         %      rain at Ku-band can be far worse)
P.L_polariz_dB  = 0.5;   % dB – polarisation mismatch loss
P.L_pointing_dB = 0.5;   % dB – antenna pointing error loss

% --- Link quality targets ---
P.EbN0_req_dB   = 5;    % dB – required Eb/N0 (design assumption, QPSK rate 2/3)
P.margin_target = 3;    % dB – design margin target

P.B_occ = P.R_b/(P.modBits*P.codeRate)*(1 + P.rolloff);   % Hz, occupied BW
assert(P.B_occ <= P.B*(1 + 1e-9), ...
    'Carrier needs %.1f MHz but the transponder is only %.1f MHz.', ...
    P.B_occ/1e6, P.B/1e6);

fprintf('=== LAB 2: Ku-Band Link Budget ===\n');
fprintf('Downlink: %.0f GHz  |  Uplink: %.0f GHz\n', P.f_DL/1e9, P.f_UL/1e9);
fprintf('Data rate: %.0f Mbps (QPSK, rate 2/3)  |  Occupied BW: %.1f of %.0f MHz\n', ...
        P.R_b/1e6, P.B_occ/1e6, P.B/1e6);
fprintf('Same satellite payload assumed at all three altitudes, for comparison.\n\n');

%% =========================================================================
%  STEP 4 – Plot 1: Received Power vs Orbit Altitude
%  (zenith pass, elevation = 90°)
%  =========================================================================

altitudes = logspace(log10(200), log10(40000), 300);   % 200 km … 40 000 km

Pr_DL = zeros(size(altitudes));
Pr_UL = zeros(size(altitudes));

for i = 1:numel(altitudes)
    d          = slantRange(altitudes(i), 90);           % zenith slant range
    Pr_DL(i)   = computeLink(d, 'DL', 90, P).Pr_dBm;
    Pr_UL(i)   = computeLink(d, 'UL', 90, P).Pr_dBm;
end

figure('Name', 'Plot 1 – Received Power vs Altitude', 'NumberTitle', 'off', ...
       'Position', [100 100 800 500]);

semilogx(altitudes, Pr_DL, 'b-', 'LineWidth', 2); hold on;
semilogx(altitudes, Pr_UL, 'r-', 'LineWidth', 2);

% Orbit markers
xline(550,   'k--', 'LineWidth', 1.2, 'Label', 'LEO (550 km)',   ...
      'LabelVerticalAlignment', 'bottom');
xline(20200, 'k--', 'LineWidth', 1.2, 'Label', 'MEO (20 200 km)', ...
      'LabelVerticalAlignment', 'top', 'LabelHorizontalAlignment', 'left');
xline(35786, 'k--', 'LineWidth', 1.2, 'Label', 'GEO (35 786 km)', ...
      'LabelVerticalAlignment', 'top');

xlabel('Orbit Altitude (km)', 'FontSize', 12);
ylabel('Received Power (dBm)', 'FontSize', 12);
title('Ku-Band Link Budget – Received Power vs Orbit Altitude (Zenith Pass)', ...
      'FontSize', 13, 'FontWeight', 'bold');
legend('Downlink (12 GHz)', 'Uplink (14 GHz)', 'Location', 'south', 'FontSize', 11);
grid on;
ax = gca; ax.XMinorGrid = 'on';

%% =========================================================================
%  STEP 5 – Plot 2: Link Margin vs Elevation Angle (Downlink)
%  =========================================================================

elev = 5 : 1 : 90;   % elevation sweep 5° … 90°

M_GEO = arrayfun(@(e) computeLink(slantRange(35786, e), 'DL', e, P).margin, elev);
M_MEO = arrayfun(@(e) computeLink(slantRange(20200, e), 'DL', e, P).margin, elev);
M_LEO = arrayfun(@(e) computeLink(slantRange(  550, e), 'DL', e, P).margin, elev);

figure('Name', 'Plot 2 – Link Margin vs Elevation', 'NumberTitle', 'off', ...
       'Position', [150 150 800 500]);

plot(elev, M_GEO, 'Color', [0.85 0.10 0.10], 'LineWidth', 2); hold on;
plot(elev, M_MEO, 'Color', [0.00 0.55 0.20], 'LineWidth', 2);
plot(elev, M_LEO, 'Color', [0.10 0.30 0.85], 'LineWidth', 2);

yline(P.margin_target, 'k--', 'LineWidth', 1.5, ...
      'Label', sprintf('Target margin = %d dB', P.margin_target), ...
      'LabelVerticalAlignment', 'bottom');

xlabel('Elevation Angle (°)', 'FontSize', 12);
ylabel('Downlink Margin (dB)', 'FontSize', 12);
title('Ku-Band Link Budget – Downlink Margin vs Elevation Angle', ...
      'FontSize', 13, 'FontWeight', 'bold');
legend('GEO (35 786 km)', 'MEO (20 200 km)', 'LEO (550 km)', ...
       'Location', 'northwest', 'FontSize', 11);
grid on;

%% =========================================================================
%  BONUS – Tabulated Results at 30° Elevation (Downlink)
%  =========================================================================

orbits  = {'GEO', 'MEO', 'LEO'};
h_vec   = [35786, 20200, 550];
elev_30 = 30;

fprintf('\n=== Downlink Results at 30° Elevation ===\n');
fprintf('%-6s  %10s  %10s  %10s  %10s  %8s\n', ...
        'Orbit', 'FSPL(dB)', 'Pr(dBm)', 'Eb/N0(dB)', 'Margin(dB)', 'Verdict');
fprintf('%s\n', repmat('-', 1, 65));

for k = 1:3
    d   = slantRange(h_vec(k), elev_30);
    res = computeLink(d, 'DL', elev_30, P);
    if res.margin >= P.margin_target
        verdict = 'PASS';
    else
        verdict = 'FAIL';
    end
    fprintf('%-6s  %10.1f  %10.1f  %10.1f  %10.1f  %8s\n', ...
            orbits{k}, res.FSPL, res.Pr_dBm, res.EbN0, res.margin, verdict);
end

%% =========================================================================
%  BONUS – Uplink Results at 30° Elevation (for completeness)
%  =========================================================================

fprintf('\n=== Uplink Results at 30° Elevation ===\n');
fprintf('%-6s  %10s  %10s  %10s  %10s  %8s\n', ...
        'Orbit', 'FSPL(dB)', 'Pr(dBm)', 'Eb/N0(dB)', 'Margin(dB)', 'Verdict');
fprintf('%s\n', repmat('-', 1, 65));

for k = 1:3
    d   = slantRange(h_vec(k), elev_30);
    res = computeLink(d, 'UL', elev_30, P);
    if res.margin >= P.margin_target
        verdict = 'PASS';
    else
        verdict = 'FAIL';
    end
    fprintf('%-6s  %10.1f  %10.1f  %10.1f  %10.1f  %8s\n', ...
            orbits{k}, res.FSPL, res.Pr_dBm, res.EbN0, res.margin, verdict);
end

%% =========================================================================
%  BONUS – Minimum elevation for margin ≥ 3 dB (Downlink)
%  =========================================================================

fprintf('\n=== Minimum Elevation Angle for %.0f dB Margin (Downlink) ===\n', ...
        P.margin_target);

for k = 1:3
    elev_fine = 5:0.1:90;   % the 1/sin(elev) loss model is only valid above ~5 deg
    margins   = arrayfun(@(e) ...
        computeLink(slantRange(h_vec(k), e), 'DL', e, P).margin, elev_fine);
    idx = find(margins >= P.margin_target, 1, 'first');
    if ~isempty(idx)
        note = '';
        if idx == 1, note = '  (lowest angle tested)'; end
        fprintf('  %-6s: min elevation = %.1f°%s\n', orbits{k}, elev_fine(idx), note);
    else
        fprintf('  %-6s: margin target NEVER met\n', orbits{k});
    end
end

saveFigs(2);
fprintf('\n=== Script complete ===\n');

%% =========================================================================
%  LOCAL FUNCTIONS (kept at the end so the script runs on releases before
%  R2024a, which do not allow functions in the middle of a script)
%  =========================================================================

function d_km = slantRange(h_km, elev_deg)
% Slant range (km) from ground station to satellite:
%  d = sqrt((Re+h)^2 - (Re·cos(e))^2) - Re·sin(e)
    Re   = 6378.137;           % Earth mean radius (km)
    e    = deg2rad(elev_deg);  % elevation in radians
    d_km = sqrt((Re + h_km).^2 - (Re .* cos(e)).^2) - Re .* sin(e);
end

function res = computeLink(d_km, dir, elev, P)
% Link budget for one direction.
%   d_km – slant range (km) | dir – 'DL' or 'UL' | elev – elevation (deg)
% Returns res.FSPL (dB), res.Pr_dBm (dBm), res.EbN0 (dB), res.margin (dB)
    c   = physconst('LightSpeed');   % m/s
    k_B = physconst('Boltzmann');    % J/K

    % Direction-dependent parameters
    if strcmp(dir, 'DL')
        f      = P.f_DL;
        EIRP   = P.P_sat_dBW + P.G_sat_dBi - P.L_sat_dB;           % dBW
        GoverT = P.G_gs_dBi  - P.L_gs_dB   - 10*log10(P.T_sys_K);  % dB/K
        Gr     = P.G_gs_dBi  - P.L_gs_dB;                           % dBi net
    else
        f      = P.f_UL;
        EIRP   = P.P_gs_dBW + P.G_gs_dBi - P.L_gs_dB;              % dBW
        GoverT = P.GoverT_sat;                                        % dB/K
        Gr     = P.G_sat_dBi - P.L_sat_dB;                          % dBi net
    end

    % Free-space path loss (MATLAB built-in)
    lambda = c / f;                                  % wavelength (m)
    FSPL   = fspl(d_km * 1000, lambda);              % dB

    % Elevation-dependent atmospheric attenuation
    % (zenith loss scaled by 1/sin(elev); clip elev at 1° to avoid /0)
    L_atm = P.L_zenith_dB / sind(max(elev, 1));     % dB

    % Total path losses
    L_tot = FSPL + L_atm + P.L_rain_dB + P.L_polariz_dB + P.L_pointing_dB;

    % Received power
    Pr = EIRP + Gr - L_tot;                          % dBW

    % Carrier-to-noise density ratio
    CN0  = EIRP - L_tot + GoverT - 10*log10(k_B);   % dB-Hz

    % Energy per bit to noise density ratio
    EbN0 = CN0 - 10*log10(P.R_b);                   % dB

    % Link margin
    margin = EbN0 - P.EbN0_req_dB;                  % dB

    % Pack outputs
    res.FSPL   = FSPL;
    res.Pr_dBm = Pr + 30;   % convert dBW → dBm
    res.EbN0   = EbN0;
    res.margin = margin;
end

function saveFigs(lab)
% Save every "Plot N" figure as labX_plotN.png (200 dpi) in a
% "figures" folder inside the current folder.
    outDir = fullfile(pwd, 'figures');
    if ~isfolder(outDir), mkdir(outDir); end
    figs = findobj('Type','figure');
    for k = 1:numel(figs)
        n = regexp(figs(k).Name, 'plot (\d)', 'tokens', 'once', 'ignorecase');
        if ~isempty(n)
            exportgraphics(figs(k), fullfile(outDir, ...
                sprintf('lab%d_plot%s.png', lab, n{1})), 'Resolution', 200);
        end
    end
end
