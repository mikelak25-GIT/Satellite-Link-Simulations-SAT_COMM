%% =====================================================================
%  TE456 - LAB 1 : Orbit & Coverage Visualization  (CONSTELLATION VERSION)
%
%  Simulate 3 GEO, 12 MEO, 20 LEO satellites and compare coverage,
%  elevation angle, and up-and-down delay from the KNUST ground station.
%
%  Deliverables produced by this script:
%    Plot 1 : Static ground tracks (all 3 constellations)
%    Plot 2 : Best elevation angle vs. time
%    Plot 3 : Up-and-down (GS -> sat -> GS) delay vs. time (all 3 orbits)
%    Plot 4 : Number of satellites in view vs. time
%    Animation 1 : GEO constellation + access lines to GS
%    Animation 2 : MEO constellation + access lines to GS
%    Animation 3 : LEO constellation + access lines to GS
%    Animation 4 : Combined view + beam-coverage footprints of each sat
%    Summary table + theoretical footprint area + interpretation
%
%  Requires:  Satellite Communications Toolbox + Mapping Toolbox
%  Tested on MATLAB R2023a. The map background needs an internet connection.
%  DELAY DEFINITION: delay here is 2*range/c, i.e. one trip up and one trip
%  down through a single satellite. It equals the ONE-WAY user-to-user
%  propagation delay when both users see the satellite at a similar range.
%  A full user-to-user round trip (question + answer) is twice this value.
%  Processing delay is not included here; see LAB 4.
% =====================================================================
clear; clc; close all;

%% 1) COMMON PARAMETERS -------------------------------------------------
startTime  = datetime(2026,6,20,12,0,0,'TimeZone','UTC');
stopTime   = startTime + hours(6);     % 6 h: many LEO passes, half MEO orbit
sampleTime = 60;                        % seconds

Re_km   = 6378.137;
Re_m    = Re_km*1000;
c       = physconst('LightSpeed');     % m/s
minElev = 10;                           % deg elevation mask

% Ground station: KNUST, Kumasi, Ghana
gsLat = 6.6745;
gsLon = -1.5716;

% Orbital altitudes / inclinations
alt_GEO = 35786;   inc_GEO = 0;       % equatorial geostationary
alt_MEO = 20200;   inc_MEO = 55;      % GPS-like
alt_LEO = 550;     inc_LEO = 53;      % Starlink-like

sma_GEO = (Re_km + alt_GEO)*1000;     % m
sma_MEO = (Re_km + alt_MEO)*1000;
sma_LEO = (Re_km + alt_LEO)*1000;

% Beam half-cone angles (nadir cone reaching the minElev horizon)
halfAng_GEO = asind( Re_km/(Re_km+alt_GEO) * cosd(minElev) );
halfAng_MEO = asind( Re_km/(Re_km+alt_MEO) * cosd(minElev) );
halfAng_LEO = asind( Re_km/(Re_km+alt_LEO) * cosd(minElev) );

% Colours
clrGEO = [0.85 0.10 0.10];
clrMEO = [0.00 0.55 0.20];
clrLEO = [0.10 0.30 0.85];

%% 2) BUILD THE THREE ORBIT SCENARIOS (sats + GS + access) --------------
% Each scenario contains ONLY its constellation, the ground station,
% and access objects for the connection lines. No sensors here.

% ---- GEO scenario : 3 satellites, 120° apart in true anomaly ----
sc_GEO = satelliteScenario(startTime, stopTime, sampleTime);
for k = 0:2
    satellite(sc_GEO, sma_GEO, 0, inc_GEO, 0, 0, k*120, ...
        "Name", sprintf("GEO-%d", k+1), ...
        "OrbitPropagator", "two-body-keplerian");
end
sats_GEO = sc_GEO.Satellites;
gs_G = groundStation(sc_GEO, gsLat, gsLon, ...
    "Name","KNUST", "MinElevationAngle", minElev);
for s = sats_GEO
    s.MarkerColor = clrGEO;  s.Orbit.LineColor = clrGEO;
end
acGEO = access(sats_GEO, gs_G);                     % array of Access objects

% ---- MEO scenario : Walker Delta 12/3/1 at 55° ----
sc_MEO  = satelliteScenario(startTime, stopTime, sampleTime);
sats_MEO = walkerDelta(sc_MEO, sma_MEO, inc_MEO, 12, 3, 1, "Name","MEO");
gs_M = groundStation(sc_MEO, gsLat, gsLon, ...
    "Name","KNUST", "MinElevationAngle", minElev);
for s = sats_MEO
    s.MarkerColor = clrMEO;  s.Orbit.LineColor = clrMEO;
end
acMEO = access(sats_MEO, gs_M);

% ---- LEO scenario : Walker Delta 20/5/1 at 53° ----
sc_LEO  = satelliteScenario(startTime, stopTime, sampleTime);
sats_LEO = walkerDelta(sc_LEO, sma_LEO, inc_LEO, 20, 5, 1, "Name","LEO");
gs_L = groundStation(sc_LEO, gsLat, gsLon, ...
    "Name","KNUST", "MinElevationAngle", minElev);
for s = sats_LEO
    s.MarkerColor = clrLEO;  s.Orbit.LineColor = clrLEO;
end
acLEO = access(sats_LEO, gs_L);

%% 3) ACCESS INTERVALS (printed for the report) -------------------------
intGEO_all = accessIntervals(acGEO);
intMEO_all = accessIntervals(acMEO);
intLEO_all = accessIntervals(acLEO);
fprintf('\n--- ACCESS INTERVALS (GEO constellation) ---\n'); disp(intGEO_all);
fprintf('\n--- ACCESS INTERVALS (MEO constellation) ---\n'); disp(intMEO_all);
fprintf('\n--- ACCESS INTERVALS (LEO constellation) ---\n'); disp(intLEO_all);

%% 4) PER-SATELLITE ELEVATION & RANGE MATRICES --------------------------
% Build the time vector the EXACT same way the scenario samples internally,
% so it lines up with the AER output length.
tvec = startTime : seconds(sampleTime) : stopTime;
[elGEO, rGEO] = stackAER(sats_GEO, gs_G);   % rows = sats, cols = time
[elMEO, rMEO] = stackAER(sats_MEO, gs_M);
[elLEO, rLEO] = stackAER(sats_LEO, gs_L);

% Trim tvec if needed so it matches the actual AER output length
nT = size(elGEO, 2);
if numel(tvec) ~= nT
    tvec = tvec(1:nT);
end

% Per-time best (max-elevation) satellite per constellation
[bestElGEO, idxGEO] = max(elGEO,[],1);
[bestElMEO, idxMEO] = max(elMEO,[],1);
[bestElLEO, idxLEO] = max(elLEO,[],1);

% Range to that best satellite at each time -> latency to best sat
N = numel(tvec);
bestRgeo = arrayfun(@(j) rGEO(idxGEO(j),j), 1:N);
bestRmeo = arrayfun(@(j) rMEO(idxMEO(j),j), 1:N);
bestRleo = arrayfun(@(j) rLEO(idxLEO(j),j), 1:N);

% Visible-satellite count at each time step
visGEO = sum(elGEO >= minElev, 1);
visMEO = sum(elMEO >= minElev, 1);
visLEO = sum(elLEO >= minElev, 1);

% Up-and-down delay, masked by visibility (no link -> NaN)
udGEO_t = 2*bestRgeo/c*1000;  udGEO_t(bestElGEO<minElev) = NaN;
udMEO_t = 2*bestRmeo/c*1000;  udMEO_t(bestElMEO<minElev) = NaN;
udLEO_t = 2*bestRleo/c*1000;  udLEO_t(bestElLEO<minElev) = NaN;

%% 5) PLOT 1 - STATIC GROUND TRACKS -------------------------------------
figure('Name','PLOT 1: Static Ground Tracks','Color','w','Position',[60 60 1250 620]);
geoaxes; geobasemap colorterrain; hold on;
% Draw LEO and MEO first (small dots) so GEO markers sit on top
plotConstellationGroundTracks(sats_LEO, clrLEO, 3, '.');
plotConstellationGroundTracks(sats_MEO, clrMEO, 3, '.');
% GEO sats are nearly stationary - plot as big filled red circles so they
% are clearly visible against the dense LEO/MEO tracks.
hGEO = plotConstellationGroundTracks(sats_GEO, clrGEO, 14, 'o');
hGS = geoplot(gsLat, gsLon, 'k^','MarkerSize',12,'MarkerFaceColor','y');
title('Ground Tracks - 3 GEO  /  12 MEO  /  20 LEO   (6-hour window)', ...
      'FontWeight','bold');
% One handle per group, otherwise the legend labels the first four LEO tracks.
hLEO = geoplot(NaN,NaN,'.','Color',clrLEO,'MarkerSize',18);   % larger legend markers
hMEO = geoplot(NaN,NaN,'.','Color',clrMEO,'MarkerSize',18);
legend([hLEO hMEO hGEO hGS], {'LEO (20)','MEO (12)','GEO (3)','KNUST GS'}, ...
       'Location','southoutside','Orientation','horizontal');

%% 6) PLOT 2 - BEST ELEVATION ANGLE vs TIME -----------------------------
figure('Name','PLOT 2: Elevation Angle vs Time','Color','w','Position',[60 60 1100 500]);
plot(tvec, bestElGEO, 'Color',clrGEO,'LineWidth',1.6); hold on;
plot(tvec, bestElMEO, 'Color',clrMEO,'LineWidth',1.6);
plot(tvec, bestElLEO, 'Color',clrLEO,'LineWidth',1.6);
yline(minElev,'k--',sprintf('Min elev = %d°',minElev),'LabelHorizontalAlignment','left');
xlabel('Time (UTC)'); ylabel('Best elevation in constellation (°)');
title('Elevation Angle vs Time  (best satellite per constellation)','FontWeight','bold');
legend('GEO','MEO','LEO','Location','best'); grid on; ylim([-5 95]);

%% 7) PLOT 3 - UP-AND-DOWN DELAY vs TIME --------------------------------
figure('Name','PLOT 3: Delay Comparison','Color','w','Position',[60 60 1100 500]);
plot(tvec, udGEO_t, 'Color',clrGEO,'LineWidth',1.6); hold on;
plot(tvec, udMEO_t, 'Color',clrMEO,'LineWidth',1.6);
plot(tvec, udLEO_t, 'Color',clrLEO,'LineWidth',1.6);
set(gca,'YScale','log');
xlabel('Time (UTC)'); ylabel('Up-and-down delay  (ms, log scale)');
title('Up-and-Down Delay via Best-Visible Satellite','FontWeight','bold');
legend('GEO','MEO','LEO','Location','best'); grid on; ylim([3 400]);

%% 8) PLOT 4 - NUMBER OF SATELLITES IN VIEW vs TIME ---------------------
figure('Name','PLOT 4: Satellites in View','Color','w','Position',[60 60 1100 500]);
stairs(tvec, visGEO,'Color',clrGEO,'LineWidth',1.6); hold on;
stairs(tvec, visMEO,'Color',clrMEO,'LineWidth',1.6);
stairs(tvec, visLEO,'Color',clrLEO,'LineWidth',1.6);
xlabel('Time (UTC)'); ylabel(sprintf('# sats with elevation \\geq %d°',minElev));
title('Number of Satellites in View vs Time  (from KNUST)','FontWeight','bold');
legend({sprintf('GEO  (constellation = %d)',numel(sats_GEO)), ...
        sprintf('MEO  (constellation = %d)',numel(sats_MEO)), ...
        sprintf('LEO  (constellation = %d)',numel(sats_LEO))}, ...
       'Location','best'); grid on; ylim([0 6]); yticks(0:6);

%% 9) SUMMARY TABLE -----------------------------------------------------
windowMin = minutes(stopTime - startTime);                       % 360 min
covGEO = covTimeAtLeastOneVisible(elGEO,minElev,windowMin);      % min
covMEO = covTimeAtLeastOneVisible(elMEO,minElev,windowMin);
covLEO = covTimeAtLeastOneVisible(elLEO,minElev,windowMin);

minUDgeo = min(udGEO_t,[],'omitnan');
minUDmeo = min(udMEO_t,[],'omitnan');
minUDleo = min(udLEO_t,[],'omitnan');

T = table( ["GEO";"MEO";"LEO"], ...
           [numel(sats_GEO); numel(sats_MEO); numel(sats_LEO)], ...
           round([covGEO; covMEO; covLEO],1), ...
           round([max(bestElGEO); max(bestElMEO); max(bestElLEO)],1), ...
           round([minUDgeo; minUDmeo; minUDleo],2), ...
           'VariableNames', ...
           {'Orbit','N_sats','CoverageTime_min','MaxElev_deg','MinUpDownDelay_ms'});
fprintf('\n=================  SUMMARY TABLE  =================\n');
disp(T);

%% 10) THEORETICAL FOOTPRINT AREA --------------------------------------
A_GEO   = footprintArea_km2(alt_GEO, minElev);
A_MEO   = footprintArea_km2(alt_MEO, minElev);
A_LEO   = footprintArea_km2(alt_LEO, minElev);
A_Earth = 4*pi*Re_km^2;
fprintf('\n========  PER-SATELLITE FOOTPRINT  (min elev = %d°)  ========\n',minElev);
fprintf('  GEO : %.3e km^2  (%.2f%% of Earth)\n', A_GEO, 100*A_GEO/A_Earth);
fprintf('  MEO : %.3e km^2  (%.2f%% of Earth)\n', A_MEO, 100*A_MEO/A_Earth);
fprintf('  LEO : %.3e km^2  (%.2f%% of Earth)\n', A_LEO, 100*A_LEO/A_Earth);

%% 11) WRITTEN INTERPRETATION (numbers taken from this run) --------------
rangeTxt = @(x) sprintf('%.1f-%.1f ms', min(x,[],'omitnan'), max(x,[],'omitnan'));
fprintf('\n=================  INTERPRETATION  =================\n');
fprintf('GEO (%d sats): in view %.0f%% of the window. Up-and-down delay %s.\n', ...
        numel(sats_GEO), 100*covGEO/windowMin, rangeTxt(udGEO_t));
fprintf(['   Each footprint covers about a third of Earth, so three well-spaced GEOs\n' ...
         '   serve everywhere except the polar regions. A user-to-user round trip is\n' ...
         '   twice this delay (about 0.5 s), noticeable in voice calls. Best suited\n' ...
         '   to broadcast and delay-tolerant traffic.\n\n']);
fprintf('MEO (%d sats): in view %.0f%% of the window. Up-and-down delay %s.\n', ...
        numel(sats_MEO), 100*covMEO/windowMin, rangeTxt(udMEO_t));
fprintf(['   Roughly half the GEO delay at this altitude, with satellites that move\n' ...
         '   slowly across the sky, so handovers are infrequent.\n\n']);
fprintf('LEO (%d sats): in view %.0f%% of the window. Up-and-down delay %s.\n', ...
        numel(sats_LEO), 100*covLEO/windowMin, rangeTxt(udLEO_t));
fprintf(['   Lowest delay by far, but each footprint is small and passes last only\n' ...
         '   minutes. 20 satellites cannot give continuous coverage at 550 km;\n' ...
         '   broadband systems at this altitude use hundreds to thousands, with\n' ...
         '   frequent handovers.\n']);

%% 12) SAVE FIGURES ----------------------------------------------------
drawnow; pause(15);          % let the map background finish loading
saveFigs(1);

%% 13) ANIMATIONS -------------------------------------------------------
% --- 3 orbit-only animations (with access lines to GS) ---
satelliteScenarioViewer(sc_GEO,"ShowDetails",true);  play(sc_GEO);
satelliteScenarioViewer(sc_MEO,"ShowDetails",true);  play(sc_MEO);
satelliteScenarioViewer(sc_LEO,"ShowDetails",true);  play(sc_LEO);

% --- 4th animation : combined view with beam-coverage footprints ---
sc_COV = satelliteScenario(startTime, stopTime, sampleTime);
% GEO sats
for k = 0:2
    s = satellite(sc_COV, sma_GEO, 0, inc_GEO, 0, 0, k*120, ...
        "Name", sprintf("GEO-%d",k+1), "OrbitPropagator","two-body-keplerian");
    s.MarkerColor = clrGEO; s.Orbit.LineColor = clrGEO;
    attachNadirSensor(s, halfAng_GEO, clrGEO);     % beam footprint
end
% MEO sats
sm = walkerDelta(sc_COV, sma_MEO, inc_MEO, 12, 3, 1, "Name","MEO");
for s = sm
    s.MarkerColor = clrMEO; s.Orbit.LineColor = clrMEO;
    attachNadirSensor(s, halfAng_MEO, clrMEO);
end
% LEO sats
sl = walkerDelta(sc_COV, sma_LEO, inc_LEO, 20, 5, 1, "Name","LEO");
for s = sl
    s.MarkerColor = clrLEO; s.Orbit.LineColor = clrLEO;
    attachNadirSensor(s, halfAng_LEO, clrLEO);
end
gs_C = groundStation(sc_COV, gsLat, gsLon, ...
    "Name","KNUST", "MinElevationAngle", minElev);
% Optional: access lines in the coverage view too
access(sc_COV.Satellites, gs_C);
vCov = satelliteScenarioViewer(sc_COV,"ShowDetails",true);  play(sc_COV);
campos(vCov, 10, 15, 6e7);   % look down on Africa, with KNUST in view

%% =====================================================================
%  HELPER FUNCTIONS
%% =====================================================================
function [elMat, rMat] = stackAER(sats, gs, ~)
% Returns elevation [deg] and slant range [m] matrices :
% size = (numel(sats)) x (numel(tvec))
% Calls aer() without time argument so it returns values at all scenario
% sample times (compatible with all MATLAB R2021b+ versions).
    nS = numel(sats);
    [~, el0, r0] = aer(gs, sats(1));         % first sat sets the time dimension
    nT = numel(el0);
    elMat = zeros(nS, nT);  rMat = zeros(nS, nT);
    elMat(1,:) = el0(:).';
    rMat(1,:)  = r0(:).';
    for i = 2:nS
        [~, el, r] = aer(gs, sats(i));
        elMat(i,:) = el(:).';
        rMat(i,:)  = r(:).';
    end
end

function h = plotConstellationGroundTracks(sats, clr, msize, mstyle)
% Plot ground tracks of every satellite in the array on the current geoaxes.
% Returns the first line's handle, for use in the legend.
    if nargin < 3, msize  = 3;   end
    if nargin < 4, mstyle = '.'; end
    for i = 1:numel(sats)
        lla = states(sats(i), "CoordinateFrame","geographic");
        if mstyle == 'o'
            % filled marker, drawn larger
            hi = geoplot(lla(1,:), lla(2,:), mstyle, ...
                'MarkerEdgeColor','k','MarkerFaceColor',clr, ...
                'MarkerSize',msize);
        else
            hi = geoplot(lla(1,:), lla(2,:), mstyle, 'Color', clr, ...
                'MarkerSize', msize);
        end
        if i == 1, h = hi; end
    end
end

function covMin = covTimeAtLeastOneVisible(elMat, minElev, windowMin)
% Minutes during which at least one satellite is above minElev, taken as the
% visible fraction of samples times the window (never exceeds the window).
    anyVis = any(elMat >= minElev, 1);
    covMin = mean(anyVis) * windowMin;
end

function A = footprintArea_km2(h_km, minElev_deg)
% Spherical-cap area on Earth visible to a satellite at altitude h_km
% with user minimum elevation = minElev_deg.
    Re = 6378.137;
    e  = deg2rad(minElev_deg);
    beta   = asin( Re/(Re + h_km) * cos(e) );
    lambda = pi/2 - e - beta;
    A = 2*pi*Re^2*(1 - cos(lambda));
end

function attachNadirSensor(sat, halfAngle_deg, clr)
% Attach a conical sensor pointing at nadir. Satellites in satelliteScenario
% point at nadir by default and the sensor cone opens along the body +Z axis,
% so the default mounting angles [0 0 0] already aim it at Earth.
% (Mounting angles of [0 180 0] would flip the cone out into space.)
    sens = conicalSensor(sat, "MaxViewAngle", 2*halfAngle_deg);
    fieldOfView(sens, "LineColor", clr);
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
