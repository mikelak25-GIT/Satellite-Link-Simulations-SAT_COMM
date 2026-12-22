%% =========================================================================
%  LAB 3 – Doppler Shift Analysis in LEO NTN (Non-Terrestrial Networks)
%  =========================================================================
%  Covers:
%    Step 1  – Define geometry/link parameters (struct P) + carrier bands
%    Step 2/3 – Helpers (end of file): elevation geometry, Doppler pass
%    Step 4  – Plot 1: Doppler shift & elevation vs time (single LEO pass)
%    Step 5  – Plot 2: Doppler shift vs time across carrier bands (L/S/C/Ku/Ka)
%    Step 6  – Plot 3: Doppler RATE vs time (single pass)
%    Step 7  – Plot 4: Max Doppler shift & rate vs satellite altitude/speed
%    Bonus   – Table 1: Doppler across carrier bands @ fixed altitude
%    Bonus   – Table 2: Doppler across altitudes (i.e. satellite speeds)
%    Bonus   – Written interpretation (NTN Doppler compensation challenges)
%
%  MODELING NOTE (read this before changing altitude ranges):
%  This script uses an idealized "zenith pass" geometry: a circular orbit
%  whose ground track passes directly over the ground station (GS), with
%  the GS treated as FIXED (i.e. Earth's own rotation is neglected). This
%  is a good approximation for LEO, because orbital speed (~7-8 km/s) is
%  far larger than Earth's surface rotation speed (~0.46 km/s at the
%  equator) - the resulting error is at most about 7 percent. It is NOT valid
%  for MEO/GEO, where Earth's rotation is comparable to (GEO: equal to)
%  the orbital motion - which is exactly why a real GEO satellite shows
%  ~zero Doppler. For that reason this lab is deliberately scoped to LEO
%  altitudes only, as its title states.
%
%  Requires: base MATLAB only (fzero, gradient - no toolbox dependency).
% =========================================================================

clear; clc; close all;

%% =========================================================================
%  STEP 1 – Parameters
%  =========================================================================

P.Re_km    = 6378.137;         % Earth mean radius (km)
P.mu       = 398600.4418;      % Earth gravitational parameter (km^3/s^2)
P.c        = 299792458;        % speed of light (m/s)
P.minElev  = 10;                % deg - minimum elevation mask (matches LAB1)
P.N        = 4000;              % samples per simulated pass (time resolution)

% Carrier bands to compare (Hz) - typical NTN candidate bands
bandNames  = {'L','S','C','Ku','Ka'};
bandFreqs  = [1.6e9, 2.2e9, 6e9, 12e9, 20e9];
bandColors = {[0.20 0.55 0.20], [0.55 0.20 0.60], [0.85 0.55 0.10], ...
              [0.10 0.30 0.85], [0.80 0.10 0.10]};

% Default single-pass case used for Plots 1-3
h_default  = 550;      % km, LEO altitude (Starlink-like, matches LAB1)
fc_default = 12e9;     % Hz, Ku-band downlink (matches LAB2)

fprintf('=== LAB 3: Doppler Shift in LEO NTN ===\n');
fprintf('Default case: altitude = %d km, carrier = %.0f GHz, min elev = %d deg\n\n', ...
        h_default, fc_default/1e9, P.minElev);

%% =========================================================================
%  Precompute the default single-pass case (used by Plots 1 and 3)
%  =========================================================================
pass0 = dopplerPass(h_default, fc_default, P.minElev, P.N, P);

fprintf('Orbital speed at %d km: %.3f km/s\n', h_default, pass0.vsat);
fprintf('Pass duration (rise to set, %d deg mask): %.1f s (%.2f min)\n\n', ...
        P.minElev, pass0.passDuration, pass0.passDuration/60);

%% =========================================================================
%  STEP 4 – Plot 1: Doppler Shift & Elevation vs Time (single pass)
%  =========================================================================
figure('Name','Plot 1: Doppler Shift vs Time','Color','w', ...
       'Position',[60 60 900 650]);

subplot(2,1,1);
plot(pass0.t, pass0.fd/1e3, 'b-', 'LineWidth', 2); hold on;
yline(0, 'k--');
xlabel('Time from closest approach (s)'); ylabel('Doppler shift (kHz)');
title(sprintf('Doppler Shift vs Time - %d km LEO, %.0f GHz carrier', ...
      h_default, fc_default/1e9), 'FontWeight','bold');
grid on;

subplot(2,1,2);
plot(pass0.t, pass0.elev, 'Color',[0.1 0.5 0.2], 'LineWidth', 2); hold on;
yline(P.minElev, 'k--', sprintf('Min elev = %d deg', P.minElev), ...
      'LabelHorizontalAlignment','center','LabelVerticalAlignment','bottom');
xlabel('Time from closest approach (s)'); ylabel('Elevation angle (deg)');
title('Elevation Angle Over the Same Pass', 'FontWeight','bold');
grid on;

%% =========================================================================
%  STEP 5 – Plot 2: Doppler Shift Across Carrier Bands (same altitude/pass)
%  =========================================================================
figure('Name','Plot 2: Doppler vs Carrier Band','Color','w', ...
       'Position',[60 60 900 550]);
hold on;
maxFd_band = zeros(size(bandFreqs));
for k = 1:numel(bandFreqs)
    pk = dopplerPass(h_default, bandFreqs(k), P.minElev, P.N, P);
    plot(pk.t, pk.fd/1e3, 'Color', bandColors{k}, 'LineWidth', 1.8);
    maxFd_band(k) = max(abs(pk.fd));
end
yline(0,'k--');
xlabel('Time from closest approach (s)'); ylabel('Doppler shift (kHz)');
title(sprintf('Doppler Shift vs Time by Carrier Band (%d km LEO pass)', h_default), ...
      'FontWeight','bold');
legend(bandNames, 'Location','best'); grid on;

%% =========================================================================
%  STEP 6 – Plot 3: Doppler RATE vs Time (single pass, default carrier)
%  =========================================================================
figure('Name','Plot 3: Doppler Rate vs Time','Color','w', ...
       'Position',[60 60 900 500]);
plot(pass0.t, pass0.fdrate, 'r-', 'LineWidth', 2); hold on;
yline(0,'k--');
xlabel('Time from closest approach (s)'); ylabel('Doppler rate df/dt (Hz/s)');
title(sprintf('Doppler Rate vs Time - %d km LEO, %.0f GHz carrier', ...
      h_default, fc_default/1e9), 'FontWeight','bold');
grid on;
[~, idxPeak] = max(abs(pass0.fdrate));
text(pass0.t(idxPeak), pass0.fdrate(idxPeak), ...
    '  \leftarrow peak rate near closest approach', 'FontSize', 9);

%% =========================================================================
%  STEP 7 – Plot 4: Max Doppler Shift & Rate vs Altitude (satellite speed)
%  =========================================================================
altitudes = [300 400 550 800 1200 2000];   % km, LEO regime
maxFd_alt   = zeros(size(altitudes));
maxRate_alt = zeros(size(altitudes));
vsat_alt    = zeros(size(altitudes));
passDur_alt = zeros(size(altitudes));

for k = 1:numel(altitudes)
    pk = dopplerPass(altitudes(k), fc_default, P.minElev, P.N, P);
    maxFd_alt(k)   = max(abs(pk.fd));
    maxRate_alt(k) = max(abs(pk.fdrate));
    vsat_alt(k)    = pk.vsat;
    passDur_alt(k) = pk.passDuration;
end

figure('Name','Plot 4: Doppler vs Altitude','Color','w', ...
       'Position',[60 60 900 550]);
yyaxis left;
plot(altitudes, maxFd_alt/1e3, 'bo-', 'LineWidth', 1.8, 'MarkerFaceColor','b');
ylabel('Max Doppler shift (kHz)');
yyaxis right;
plot(altitudes, maxRate_alt, 'rs-', 'LineWidth', 1.8, 'MarkerFaceColor','r');
ylabel('Max Doppler rate (Hz/s)');
xlabel('Orbital altitude (km)');
ax = gca; ax.YAxis(1).Color = 'b'; ax.YAxis(2).Color = 'r';   % axes match lines
title(sprintf('Max Doppler Shift & Rate vs Altitude (%.0f GHz carrier)', ...
      fc_default/1e9), 'FontWeight','bold');
grid on;

%% =========================================================================
%  BONUS – Table 1: Doppler Across Carrier Bands @ Fixed Altitude
%  =========================================================================
fprintf('\n=== Doppler Across Carrier Bands (%d km LEO, %d deg min elev) ===\n', ...
        h_default, P.minElev);
fprintf('%-6s %10s %14s %16s %14s\n', ...
        'Band','fc (GHz)','MaxDopp (kHz)','MaxRate (Hz/s)','PassDur (min)');
fprintf('%s\n', repmat('-',1,64));
for k = 1:numel(bandFreqs)
    pk = dopplerPass(h_default, bandFreqs(k), P.minElev, P.N, P);
    fprintf('%-6s %10.1f %14.2f %16.1f %14.2f\n', ...
        bandNames{k}, bandFreqs(k)/1e9, max(abs(pk.fd))/1e3, ...
        max(abs(pk.fdrate)), pk.passDuration/60);
end

%% =========================================================================
%  BONUS – Table 2: Doppler Across Altitudes / Satellite Speeds (Ku band)
%  =========================================================================
fprintf('\n=== Doppler Across Altitudes / Satellite Speeds (%.0f GHz carrier) ===\n', ...
        fc_default/1e9);
fprintf('%-10s %10s %14s %16s %14s\n', ...
        'Alt (km)','Vsat(km/s)','MaxDopp(kHz)','MaxRate(Hz/s)','PassDur(min)');
fprintf('%s\n', repmat('-',1,68));
for k = 1:numel(altitudes)
    fprintf('%-10d %10.3f %14.2f %16.1f %14.2f\n', ...
        altitudes(k), vsat_alt(k), maxFd_alt(k)/1e3, maxRate_alt(k), ...
        passDur_alt(k)/60);
end

%% =========================================================================
%  BONUS – Written Interpretation
%  =========================================================================
fprintf('\n=================  INTERPRETATION  =================\n');
fprintf([ ...
'Doppler scales linearly with carrier frequency: at a fixed 550 km LEO\n' ...
'altitude, Ka-band (20 GHz) Doppler is roughly 12.5x larger than L-band\n' ...
'(1.6 GHz), since f_d = -fc*(v_radial/c). This is why higher-frequency\n' ...
'NTN links (Ku/Ka feeder links) need tighter frequency tracking than\n' ...
'lower-band access links (L/S-band, used for handheld direct-to-device).\n\n' ...
'Doppler also scales with satellite speed, which falls with altitude\n' ...
'(v = sqrt(mu/r)): lower LEO shells (300-400 km) show both larger peak\n' ...
'Doppler shift AND much shorter, faster passes than higher shells\n' ...
'(1200-2000 km) - meaning low-altitude constellations need faster\n' ...
'frequency-tracking loops and more frequent handovers.\n\n' ...
'Peak Doppler RATE occurs near closest approach (overhead), not at the\n' ...
'horizon - counter-intuitive, since the Doppler shift itself is largest\n' ...
'near the horizon and crosses zero overhead. This matters for NTN because\n' ...
'a receiver''s AFC/PLL must track the fastest frequency sweep, which\n' ...
'happens mid-pass, not at rise/set.\n\n' ...
'3GPP studied NTN in TR 38.821 (Release 16) and added it to the 5G\n' ...
'specifications in Release 17. Doppler is treated as a first-order LEO\n' ...
'design challenge: satellites broadcast ephemeris data so UEs/gateways\n' ...
'can apply open-loop Doppler pre-compensation ahead of acquiring the\n' ...
'signal, leaving only a small residual to track. By contrast, GEO\n' ...
'needs almost no compensation (the satellite is Earth-synchronous, so\n' ...
'relative velocity - and Doppler - is close to zero), and MEO falls\n' ...
'in between, which is why Doppler compensation is emphasized specifically\n' ...
'for LEO NTN and largely absent from GEO system design.\n']);

saveFigs(3);
fprintf('\n=== Script complete ===\n');

%% =========================================================================
%  LOCAL FUNCTIONS (kept at the end so the script runs on releases before
%  R2024a, which do not allow functions in the middle of a script)
%  =========================================================================

% theta = central angle (rad) between the sub-satellite point and the GS,
% as seen from Earth's centre. Standard slant-range/elevation geometry:
%   d(theta)    = sqrt(r^2 + Re^2 - 2*r*Re*cos(theta))
%   sin(elev)   = (r*cos(theta) - Re) / d
% Verified at theta=0 (satellite directly overhead): d = r-Re, elev = 90 deg.
function elev_deg = elevFromTheta(theta, r_km, Re_km)
    d = sqrt(r_km.^2 + Re_km.^2 - 2.*r_km.*Re_km.*cos(theta));
    elev_deg = asind( (r_km.*cos(theta) - Re_km) ./ d );
end

% Inputs:
%   h_km        - orbital altitude (km), circular orbit
%   fc_Hz       - carrier frequency (Hz)
%   minElev_deg - minimum elevation mask defining rise/set (deg)
%   N           - number of time samples across the pass
%
% Output (struct out): t, theta, elev, range, vrad (range-rate, km/s),
%   fd (Doppler shift, Hz), fdrate (Doppler rate, Hz/s), vsat (km/s),
%   thetaMax, omega, passDuration (s)
function out = dopplerPass(h_km, fc_Hz, minElev_deg, N, P)
    Re_km = P.Re_km;  mu = P.mu;  c = P.c;

    r_km  = Re_km + h_km;
    omega = sqrt(mu / r_km^3);     % rad/s, circular-orbit angular rate
    vsat  = omega * r_km;          % km/s, circular-orbit speed

    % Geometric horizon (elev = 0): cos(theta_horizon) = Re/r
    theta_horizon = acos(Re_km / r_km);

    % Solve for theta where elevation == minElev_deg (rise/set boundary)
    f = @(th) elevFromTheta(th, r_km, Re_km) - minElev_deg;
    theta_max = fzero(f, [1e-6, theta_horizon - 1e-6]);

    % Time vector spanning the full pass, t=0 at closest approach (TCA)
    t     = linspace(-theta_max/omega, theta_max/omega, N);
    theta = omega .* t;

    d    = sqrt(r_km^2 + Re_km^2 - 2*r_km*Re_km*cos(theta));   % slant range, km
    elev = elevFromTheta(theta, r_km, Re_km);                   % deg

    % Range-rate (km/s): derivative of d(theta) w.r.t. time.
    % Positive = receding (post-TCA), negative = approaching (pre-TCA).
    vrad_km_s = omega .* r_km .* Re_km .* sin(theta) ./ d;
    vrad_m_s  = vrad_km_s * 1000;

    % Doppler shift (Hz): approaching -> blueshift (+), receding -> redshift (-)
    fd     = -fc_Hz .* (vrad_m_s / c);
    fdrate = gradient(fd, t);              % Hz/s

    out.t = t;  out.theta = theta;  out.elev = elev;  out.range = d;
    out.vrad = vrad_km_s;  out.fd = fd;  out.fdrate = fdrate;
    out.vsat = vsat;  out.thetaMax = theta_max;  out.omega = omega;
    out.passDuration = 2*theta_max/omega;   % s, rise-to-set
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
