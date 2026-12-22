%% =========================================================================
%  LAB 4 – Propagation Delay Comparison
%  Terrestrial (Fibre) vs LEO / MEO / GEO Satellite Links
%  =========================================================================
%  Covers:
%    Step 1  – Define geometry, medium, and network parameters (struct P)
%    Step 2/3 – Helpers (end of file): slant range, reach, delay models
%    Step 4  – Plot 1: One-way satellite delay vs elevation angle
%    Step 5  – Plot 2: One-way delay vs distance, fibre and LEO, with
%               MEO/GEO best/worst-case reference lines
%    Step 6  – Plot 3: RTT bar chart on the same routes
%    Step 7  – Plot 4: Delay-budget breakdown (propagation vs processing)
%    Bonus   – Table 1: Single-satellite delay and reach @ 30 deg elevation
%    Bonus   – Table 2: Fibre vs satellite on city pairs from KNUST, Kumasi
%    Bonus   – Table 3: One-way delay check vs ITU-T G.114 (150 ms)
%    Bonus   – Written interpretation (numbers taken from this run)
%
%  DEFINITIONS
%    One-way = user -> satellite -> user (or city -> city over fibre),
%              including processing.
%    RTT     = 2 x one-way (question and answer).
%
%  MODELLING NOTES
%    - One LEO satellite only connects users who can both see it (about
%      1600 km apart at 30 deg elevation). Longer LEO routes are therefore
%      modelled with inter-satellite links (ISLs).
%    - Fibre routes use great-circle distance. Real cables are longer, so
%      the fibre delays here are lower bounds.
%    - Processing delays are typical assumed values, not measurements.
%
%  Requires: physconst (Phased Array System / Satellite Communications
%  Toolbox), as in LAB 2.
% =========================================================================

clear; clc; close all;

%% =========================================================================
%  STEP 1 – Parameters
%  =========================================================================

P.Re_km   = 6378.137;                 % Earth equatorial radius (km)
P.c       = physconst('LightSpeed');  % m/s, speed of light in vacuum
P.c_km_s  = P.c/1000;                 % km/s

% --- Orbital altitudes (match LAB1 / LAB2 constellations) ---
P.alt_LEO = 550;      % km, Starlink-like
P.alt_MEO = 20200;    % km, GPS-like
P.alt_GEO = 35786;    % km, geostationary
P.minElev = 10;       % deg, elevation mask (matches LAB1/LAB3)
P.refElev = 30;       % deg, elevation used for the comparisons

% --- Terrestrial fibre-optic medium ---
P.n_fibre      = 1.5;                      % refractive index of fibre core
P.v_fibre_km_s = P.c_km_s / P.n_fibre;     % ~200,000 km/s in fibre

% --- Processing / switching / queuing overhead (assumed typical figures) ---
P.proc_sat_bentpipe_ms = 0.5;   % ms, bent-pipe transponder
P.proc_sat_regen_ms    = 5;     % ms, per regenerative satellite (ISL routes)
P.islHop_km            = 3000;  % km, assumed maximum length of one ISL
P.hopDelay_ms    = 1;           % ms/hop, router processing + queuing
P.hops_shortHaul = 6;           % hops, routes up to 2000 km
P.hops_longHaul  = 18;          % hops, longer routes
P.longHaul_km    = 2000;        % km, short/long-haul boundary
P.proc_modem_ms  = 1;           % ms, modem/coding at each end

% --- ITU-T G.114 one-way delay guideline for interactive voice ---
P.G114_limit_ms = 150;          % ms, preferred one-way limit

% --- Routes from KNUST, Kumasi (great-circle distance from coordinates) ---
gs = [6.6745, -1.5716];
routeNames = {'Kumasi-Accra','Kumasi-Lagos','Kumasi-London', ...
              'Kumasi-New York','Kumasi-Sydney'};
routeLatLon = [  5.6037,  -0.1870; ...
                 6.5244,   3.3792; ...
                51.5074,  -0.1278; ...
                40.7128, -74.0060; ...
               -33.8688, 151.2093];
routeDist_km = zeros(1, numel(routeNames));
for k = 1:numel(routeNames)
    routeDist_km(k) = greatCircle_km(gs, routeLatLon(k,:));
end
dShort = routeDist_km(1);     % Kumasi-Accra, short-haul reference
dLong  = routeDist_km(4);     % Kumasi-New York, long-haul reference

% Colours (kept consistent with LAB1-3 palette)
clrGEO  = [0.85 0.10 0.10];
clrMEO  = [0.00 0.55 0.20];
clrLEO  = [0.10 0.30 0.85];
clrTerr = [0.60 0.40 0.05];

fprintf('=== LAB 4: Propagation Delay Comparison ===\n');
fprintf('Terrestrial fibre index n = %.2f  ->  v_fibre = %.0f km/s\n', ...
        P.n_fibre, P.v_fibre_km_s);
fprintf('Orbits: LEO %d km | MEO %d km | GEO %d km | min elev = %d deg\n', ...
        P.alt_LEO, P.alt_MEO, P.alt_GEO, P.minElev);

%% =========================================================================
%  STEP 4 – Plot 1: One-Way Satellite Delay vs Elevation (one satellite)
%  =========================================================================

elev = P.minElev:1:90;

d_GEO = arrayfun(@(e) satDelay(P.alt_GEO, e, P).oneWay_ms, elev);
d_MEO = arrayfun(@(e) satDelay(P.alt_MEO, e, P).oneWay_ms, elev);
d_LEO = arrayfun(@(e) satDelay(P.alt_LEO, e, P).oneWay_ms, elev);

figure('Name','Plot 1: Satellite Delay vs Elevation','Color','w', ...
       'Position',[60 60 900 550]);
plot(elev, d_GEO, 'Color', clrGEO, 'LineWidth', 2); hold on;
plot(elev, d_MEO, 'Color', clrMEO, 'LineWidth', 2);
plot(elev, d_LEO, 'Color', clrLEO, 'LineWidth', 2);
yline(P.G114_limit_ms, 'k--', 'ITU-T G.114 preferred one-way limit (150 ms)', ...
      'LabelHorizontalAlignment','right');
xlabel('Elevation angle at both users (deg)'); ylabel('One-way delay (ms)');
title('One-Way Delay Through One Satellite vs Elevation Angle', ...
      'FontWeight','bold');
legend('GEO (35 786 km)','MEO (20 200 km)','LEO (550 km)','Location','best');
grid on;

%% =========================================================================
%  STEP 5 – Plot 2: One-Way Delay vs Distance
%  =========================================================================

dist_vec = linspace(10, 20000, 400);   % km
terrVec  = arrayfun(@(d) terrDelay(d, P).oneWay_ms, dist_vec);
leoVec   = arrayfun(@(d) leoRouteDelay(d, P.refElev, P).oneWay_ms, dist_vec);

figure('Name','Plot 2: Delay vs Distance','Color','w', ...
       'Position',[60 60 950 580]);
plot(dist_vec, terrVec, 'Color', clrTerr, 'LineWidth', 2); hold on;
plot(dist_vec, leoVec,  'Color', clrLEO,  'LineWidth', 2);
yline(d_MEO(end), '--', 'MEO best (zenith)',  'Color', clrMEO, 'LineWidth', 1.2);
yline(d_MEO(1),   ':',  'MEO worst (10 deg)', 'Color', clrMEO, 'LineWidth', 1.2);
yline(d_GEO(end), '--', 'GEO best (zenith)',  'Color', clrGEO, 'LineWidth', 1.2);
yline(d_GEO(1),   ':',  'GEO worst (10 deg)', 'Color', clrGEO, 'LineWidth', 1.2);
xlabel('Distance between users (km)');
ylabel('One-way delay (ms)');
title('One-Way Delay vs Distance: Fibre and LEO, with MEO/GEO Reference', ...
      'FontWeight','bold');
legend('Fibre (6 hops to 2000 km, 18 beyond)', ...
       'LEO (one satellite, then ISLs)','Location','northwest');
ylim([0 300]); grid on;
ax = gca; ax.XAxis.Exponent = 0;     % show 5000, 10000, ... on the axis

%% =========================================================================
%  STEP 6 – Plot 3: RTT on the Same Routes
%  =========================================================================

shortTxt = sprintf('%.0f km', dShort);
longTxt  = sprintf('%.0f km', dLong);
barLabels = {['Fibre ' shortTxt], ['LEO ' shortTxt], ...
             ['Fibre ' longTxt],  ['LEO+ISL ' longTxt], ...
             ['MEO ' longTxt],    ['GEO ' longTxt]};

t_terr = terrDelay(dLong, P);
t_leo  = leoRouteDelay(dLong, P.refElev, P);
t_meo  = satDelay(P.alt_MEO, P.refElev, P);
t_geo  = satDelay(P.alt_GEO, P.refElev, P);

rttVals = 2*[terrDelay(dShort, P).oneWay_ms, ...
             leoRouteDelay(dShort, P.refElev, P).oneWay_ms, ...
             t_terr.oneWay_ms, t_leo.oneWay_ms, t_meo.oneWay_ms, t_geo.oneWay_ms];

figure('Name','Plot 3: RTT Comparison','Color','w','Position',[60 60 900 550]);
b = bar(rttVals, 'FaceColor','flat');
b.CData = [clrTerr; clrLEO; clrTerr; clrLEO; clrMEO; clrGEO];
set(gca,'XTick',1:numel(rttVals),'XTickLabel',barLabels,'XTickLabelRotation',20);
ylabel('Round-trip time (ms)');
title('Round-Trip Delay: Kumasi-Accra and Kumasi-New York', 'FontWeight','bold');
grid on; ylim([0 1.12*max(rttVals)]);
for i = 1:numel(rttVals)
    text(i, rttVals(i)+15, sprintf('%.0f ms', rttVals(i)), ...
        'HorizontalAlignment','center','FontWeight','bold');
end

%% =========================================================================
%  STEP 7 – Plot 4: Delay-Budget Breakdown (Kumasi-New York)
%  =========================================================================

cats  = {'Fibre','LEO + ISL','MEO (30 deg)','GEO (30 deg)'};
all4  = [t_terr, t_leo, t_meo, t_geo];
stack = [[all4.prop_ms].', [all4.proc_ms].'];

figure('Name','Plot 4: Delay Budget Breakdown','Color','w','Position',[60 60 900 550]);
bh = bar(stack, 'stacked');
bh(1).FaceColor = [0.25 0.45 0.75];   % propagation
bh(2).FaceColor = [0.85 0.65 0.20];   % processing/switching
set(gca,'XTick',1:4,'XTickLabel',cats);
ylabel('One-way delay (ms)');
title('Delay Budget, Kumasi-New York: Propagation vs Processing', ...
      'FontWeight','bold');
legend('Propagation','Processing / switching / queuing','Location','northwest');
grid on;

%% =========================================================================
%  BONUS – Table 1: Single-Satellite Delay and Reach @ 30 deg Elevation
%  =========================================================================

orbits = {'LEO','MEO','GEO'};
alts   = [P.alt_LEO, P.alt_MEO, P.alt_GEO];

fprintf('\n=== One Satellite @ %d deg Elevation ===\n', P.refElev);
fprintf('%-6s %12s %12s %10s %16s\n', ...
        'Orbit','Range(km)','OneWay(ms)','RTT(ms)','Max reach(km)');
fprintf('%s\n', repmat('-',1,60));
for k = 1:3
    r = satDelay(alts(k), P.refElev, P);
    fprintf('%-6s %12.1f %12.2f %10.2f %16.0f\n', orbits{k}, r.range_km, ...
            r.oneWay_ms, 2*r.oneWay_ms, 2*groundReach_km(alts(k), P.refElev, P));
end

%% =========================================================================
%  BONUS – Table 2: Fibre vs Satellite on Routes from KNUST (one-way, ms)
%  =========================================================================
%  '-' = users too far apart to share one satellite at the reference elevation

fprintf('\n=== One-Way Delay on Routes from KNUST (ms) ===\n');
fprintf('%-18s %9s %8s %8s %6s %8s %8s\n', ...
        'Route','Dist(km)','Fibre','LEO','ISLs','MEO','GEO');
fprintf('%s\n', repmat('-',1,72));
fibreRoute = zeros(size(routeDist_km));
leoRoute   = zeros(size(routeDist_km));
for k = 1:numel(routeDist_km)
    dk  = routeDist_km(k);
    leo = leoRouteDelay(dk, P.refElev, P);
    fibreRoute(k) = terrDelay(dk, P).oneWay_ms;
    leoRoute(k)   = leo.oneWay_ms;
    cellTxt = {'-','-'};
    for m = 2:3
        if dk <= 2*groundReach_km(alts(m), P.refElev, P)
            cellTxt{m-1} = sprintf('%.1f', satDelay(alts(m), P.refElev, P).oneWay_ms);
        end
    end
    fprintf('%-18s %9.0f %8.1f %8.1f %6d %8s %8s\n', routeNames{k}, dk, ...
            fibreRoute(k), leoRoute(k), leo.nISL, cellTxt{1}, cellTxt{2});
end

%% =========================================================================
%  BONUS – Table 3: One-Way Delay vs ITU-T G.114 (Kumasi-New York)
%  =========================================================================

fprintf('\n=== One-Way Delay vs ITU-T G.114 Preferred Limit (%.0f ms) ===\n', ...
        P.G114_limit_ms);
fprintf('%-16s %12s %10s\n', 'Link','OneWay(ms)','Verdict');
fprintf('%s\n', repmat('-',1,40));
for k = 1:4
    if all4(k).oneWay_ms <= P.G114_limit_ms, verdict = 'WITHIN';
    else, verdict = 'EXCEEDS'; end
    fprintf('%-16s %12.1f %10s\n', cats{k}, all4(k).oneWay_ms, verdict);
end

%% =========================================================================
%  BONUS – Written Interpretation (numbers taken from this run)
%  =========================================================================
fprintf('\n=================  INTERPRETATION  =================\n');
fprintf('GEO: %.0f-%.0f ms one way. The height alone puts it over the G.114 limit,\n', ...
        d_GEO(end), d_GEO(1));
fprintf(['   so calls have a noticeable pause. Suited to broadcast and\n' ...
         '   delay-tolerant traffic.\n\n']);
fprintf('MEO: %.0f-%.0f ms one way, on either side of the G.114 limit depending on\n', ...
        d_MEO(end), d_MEO(1));
fprintf('   elevation.\n\n');
fprintf('LEO: %.0f-%.0f ms one way through one satellite, but only for users within\n', ...
        d_LEO(end), d_LEO(1));
fprintf('   about %.0f km of each other at %d deg elevation.\n\n', ...
        2*groundReach_km(P.alt_LEO, P.refElev, P), P.refElev);
fprintf('Fibre vs LEO: on Kumasi-Accra, fibre takes %.1f ms and LEO %.1f ms.\n', ...
        fibreRoute(1), leoRoute(1));
fprintf('   On Kumasi-New York, fibre takes %.1f ms and LEO with ISLs %.1f ms.\n', ...
        fibreRoute(4), leoRoute(4));
fprintf(['   Light travels about 1.5 times faster in space than in fibre, which\n' ...
         '   offsets the climb to orbit on long routes. The gap is small enough\n' ...
         '   that it depends on the hop and processing assumptions.\n\n']);
[~, order] = sort([all4.oneWay_ms]);
fprintf('Kumasi-New York, lowest to highest delay: %s < %s < %s < %s\n', cats{order});

saveFigs(4);
fprintf('\n=== Script complete ===\n');

%% =========================================================================
%  LOCAL FUNCTIONS (kept at the end so the script runs on releases before
%  R2024a, which do not allow functions in the middle of a script)
%  =========================================================================

function d_km = slantRange(h_km, elev_deg)
% Slant range (km), same geometry as LAB2:
%   d = sqrt((Re+h)^2 - (Re*cos(e))^2) - Re*sin(e)
    Re   = 6378.137;
    e    = deg2rad(elev_deg);
    d_km = sqrt((Re + h_km).^2 - (Re .* cos(e)).^2) - Re .* sin(e);
end

function g_km = groundReach_km(h_km, elev_deg, P)
% Ground distance from the sub-satellite point to a user at this elevation.
% Two users sharing one satellite can be at most twice this far apart.
    e    = deg2rad(elev_deg);
    beta = asin(P.Re_km/(P.Re_km + h_km) * cos(e));
    g_km = P.Re_km * (pi/2 - e - beta);
end

function res = satDelay(h_km, elev_deg, P)
% One-way user -> satellite -> user delay through one bent-pipe satellite,
% with both users at the same elevation angle.
    d_km = slantRange(h_km, elev_deg);
    res.range_km  = d_km;
    res.prop_ms   = 2*d_km / P.c_km_s * 1000;
    res.proc_ms   = P.proc_sat_bentpipe_ms + 2*P.proc_modem_ms;
    res.oneWay_ms = res.prop_ms + res.proc_ms;
    res.nISL      = 0;
end

function res = leoRouteDelay(dist_km, elev_deg, P)
% One-way LEO delay between users dist_km apart. One satellite if both can
% see it, otherwise regenerative satellites joined by ISLs along the route.
    reach = 2*groundReach_km(P.alt_LEO, elev_deg, P);
    if dist_km <= reach
        res = satDelay(P.alt_LEO, elev_deg, P);
        return
    end
    d_km   = slantRange(P.alt_LEO, elev_deg);
    isl_km = (dist_km - reach) * (P.Re_km + P.alt_LEO)/P.Re_km;  % arc at orbit height
    nISL   = ceil(isl_km / P.islHop_km);
    res.range_km  = d_km;
    res.prop_ms   = (2*d_km + isl_km) / P.c_km_s * 1000;
    res.proc_ms   = (nISL + 1)*P.proc_sat_regen_ms + 2*P.proc_modem_ms;
    res.oneWay_ms = res.prop_ms + res.proc_ms;
    res.nISL      = nISL;
end

function res = terrDelay(dist_km, P)
% One-way fibre delay; hop count depends on whether the route is long-haul.
    hops = P.hops_shortHaul;
    if dist_km > P.longHaul_km, hops = P.hops_longHaul; end
    res.range_km  = dist_km;
    res.prop_ms   = dist_km / P.v_fibre_km_s * 1000;
    res.proc_ms   = hops*P.hopDelay_ms + 2*P.proc_modem_ms;
    res.oneWay_ms = res.prop_ms + res.proc_ms;
    res.nISL      = 0;
end

function d_km = greatCircle_km(a, b)
% Great-circle distance between [lat lon] points in degrees (haversine).
    R  = 6371;                       % km, mean Earth radius
    a  = deg2rad(a);  b = deg2rad(b);
    h  = sin((b(1)-a(1))/2)^2 + cos(a(1))*cos(b(1))*sin((b(2)-a(2))/2)^2;
    d_km = 2*R*asin(sqrt(h));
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
