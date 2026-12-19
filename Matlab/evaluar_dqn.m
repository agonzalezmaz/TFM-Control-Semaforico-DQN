% Autor: Alberto González Mazuecos 
% Proyecto: Optimización del tráfico urbano mediante aprendizaje por refuerzo y redes neuronales
% Fecha: Enero 2027

%% evaluar_dqn.m
% Evalúa el agente DQN
% comparado con control de tiempo fijo y control actuado
% Guarda los resultados y muestra las gráficas comparativas

clear; clc;

cd 'C:\Users\alberto.mazuecos\OneDrive - Accenture\UOC\TFM\Code'
RUTA_CFG        = 'C:\Users\alberto.mazuecos\OneDrive - Accenture\UOC\TFM\Code\sumo_files\red_vial.sumocfg';
RUTA_CFG_ACT    = 'C:\Users\alberto.mazuecos\OneDrive - Accenture\UOC\TFM\Code\sumo_files\red_vial_actuated.sumocfg';
RUTA_MODELOS    = 'C:\Users\alberto.mazuecos\OneDrive - Accenture\UOC\TFM\Code\modelos';
RUTA_RESULTADOS = 'C:\Users\alberto.mazuecos\OneDrive - Accenture\UOC\TFM\Code\resultados';

if ~exist(RUTA_RESULTADOS, 'dir'), mkdir(RUTA_RESULTADOS); end

%% ── Cargar agente ────────────────────────────────────────────────────────
load(fullfile(RUTA_MODELOS, 'agente_6tl_v10_2026_.mat'), 'agente');
fprintf('Cargando agente: agente_6tl_v10_2026_\n');

%% ── Parámetros ───────────────────────────────────────────────────────────
N_PASOS      = 1200;
VERDE_MINIMO = 20;   
USAR_AMARILLO = true;  
sufijo = ''; if USAR_AMARILLO, sufijo = '_amarillo'; end
fprintf('Amarillo del DQN: %d\n', USAR_AMARILLO);

% Gráficas 
SUAVIZADO      = 60;      
MARCAR_FRANJAS = true;    % línea discontinua en el paso 600 (cambio de valle a punta)
CO2_UNIDAD     = 'mg/s';  % 'mg/s' (unidad del fichero) o 'g/s'
SEPARADAS      = true;    
GUARDAR_PNG    = true;    % guarda los PNG en la carpeta de resultados

%% ── Carriles para lectura de CO2 ─────────────────────────────────────────
carriles = { ...
    '-1002_0','-1002_1','-1002_2', ...
    '-E1_0','-E1_1','-E1_2', ...
    '2011_0','2011_1','2011_2', ...
    '1001_0','1001_1','1001_2', ...
    '1002_0','1002_1','1002_2', ...
    ':3167891776_w1_0', ...
    '1003_0','1003_1', ...
    '-1004_0','-1004_1', ...
    '2001_0','2001_1','2001_2', ...
    ':100881579_w1_0', ...
    '2004_0','2004_1','2004_2', ...
    '1006_0','1006_1', ...
    '1005_0','1005_1','1005_2', ...
    ':98999836_w1_0', ...
    '1008_0','1008_1','1008_2', ...
    '1007_0','1007_1','1007_2', ...
    '2005_0','2005_1','2005_2', ...
    'E1_0','E1_1','E1_2', ...
    '-1008_0','-1008_1','-1008_2', ...
    '-11105757#0_1','-11105757#0_2', ...
    '1010_0','1010_1', ...
    '-1010_0','-1010_1', ...
    '2007_0','2007_1','2007_2', ...
    ':98999476_w1_0', ...
    '2009_0','2009_1','2009_2', ...
    '1012_0','1012_1', ...
    '-1012_0','-1012_1', ...
    '1011_0','1011_1', ...
    '428266992_0', ...
    ':98984112_w0_0'};

%% ═══════════════════════════════════════════════════════════════════════
%  SIMULACIÓN 1 — Control DQN
%% ═══════════════════════════════════════════════════════════════════════
fprintf('\n[1/3] Simulando con control DQN...\n');
traci = conexion_sumo(RUTA_CFG, false);

cola_dqn   = zeros(1, N_PASOS);
espera_dqn = zeros(1, N_PASOS);
vel_dqn    = zeros(1, N_PASOS);
autos_dqn  = zeros(1, N_PASOS);
co2_dqn    = zeros(1, N_PASOS);  

tiempo_en_fase = 0;
t_verde2 = zeros(1, 6);   % segundos de cada semáforo en verde de la fase 2 (paso peatonal)

for paso = 1:N_PASOS
    traci.simulationStep();
    tiempo_en_fase = tiempo_en_fase + 1;

    if tiempo_en_fase >= VERDE_MINIMO
        obs    = leer_trafico(traci);
        accion = getAction(agente, obs);
        if iscell(accion), accion_val = accion{1};
        else, accion_val = double(accion); end
        [~, t_verde2] = controlar_semaforos(traci, accion_val, USAR_AMARILLO, t_verde2, VERDE_MINIMO);
        tiempo_en_fase = 0;
    end

    obs_paso = leer_trafico(traci);
    cola_dqn(paso)   = sum(obs_paso(1:69))    * 20;
    espera_dqn(paso) = sum(obs_paso(208:276)) * 300;
    vel_dqn(paso)    = mean(obs_paso(70:138)) * 13.89 * 3.6;
    autos_dqn(paso)  = double(traci.vehicle.getIDCount());

    % ── CO2: suma de todos los carriles (mg/s) ──────────────────────────
    co2_paso = 0;
    for i = 1:length(carriles)
        co2_paso = co2_paso + ...
            double(traci.lane.getCO2Emission(carriles{i}));
    end
    co2_dqn(paso) = co2_paso;
    % ────────────────────────────────────────────────────────────────────

    if mod(paso, 100) == 0
        franja = 'Valle'; if paso > 600, franja = 'Punta'; end
        fprintf(' DQN — Paso %d/%d | Cola: %.1f | Espera: %.1f s | CO2: %.0f mg/s [%s]\n', ...
            paso, N_PASOS, cola_dqn(paso), espera_dqn(paso), co2_dqn(paso), franja);
    end
end
traci.close();

%% ═══════════════════════════════════════════════════════════════════════
%  SIMULACIÓN 2 — Tiempo fijo (ciclos originales SUMO)
%% ═══════════════════════════════════════════════════════════════════════
fprintf('\n[2/3] Simulando con ciclos fijos originales de SUMO...\n');
traci = conexion_sumo(RUTA_CFG, false);

cola_fijo   = zeros(1, N_PASOS);
espera_fijo = zeros(1, N_PASOS);
vel_fijo    = zeros(1, N_PASOS);
autos_fijo  = zeros(1, N_PASOS);
co2_fijo    = zeros(1, N_PASOS);  

for paso = 1:N_PASOS
    traci.simulationStep();

    obs_paso = leer_trafico(traci);
    cola_fijo(paso)   = sum(obs_paso(1:69))    * 20;
    espera_fijo(paso) = sum(obs_paso(208:276)) * 300;
    vel_fijo(paso)    = mean(obs_paso(70:138)) * 13.89 * 3.6;
    autos_fijo(paso)  = double(traci.vehicle.getIDCount());

    % ── CO2: suma de todos los carriles (mg/s) ──────────────────────────
    co2_paso = 0;
    for i = 1:length(carriles)
        co2_paso = co2_paso + ...
            double(traci.lane.getCO2Emission(carriles{i}));
    end
    co2_fijo(paso) = co2_paso;
    % ────────────────────────────────────────────────────────────────────

    if mod(paso, 100) == 0
        franja = 'Valle'; if paso > 600, franja = 'Punta'; end
        fprintf(' Fijo — Paso %d/%d | Cola: %.1f | Espera: %.1f s | CO2: %.0f mg/s [%s]\n', ...
            paso, N_PASOS, cola_fijo(paso), espera_fijo(paso), co2_fijo(paso), franja);
    end
end
traci.close();

%% ═══════════════════════════════════════════════════════════════════════
%  SIMULACIÓN 3 — Control actuado (tlLogic type="actuated" de SUMO)
%% ═══════════════════════════════════════════════════════════════════════
fprintf('\n[3/3] Simulando con control actuado de SUMO...\n');
traci = conexion_sumo(RUTA_CFG_ACT, false);

% Comprobación: el programa activo de cada semáforo debe ser "actuated"
ids_tl = {'98989153','100881579','98999837','98989155','98999560','98988033'};
for s = 1:6
    prog = char(traci.trafficlight.getProgram(ids_tl{s}));
    if ~strcmp(prog, 'actuated')
        warning('Semáforo %s: programa activo "%s" (se esperaba "actuated")', ids_tl{s}, prog);
    end
end

cola_act   = zeros(1, N_PASOS);
espera_act = zeros(1, N_PASOS);
vel_act    = zeros(1, N_PASOS);
autos_act  = zeros(1, N_PASOS);
co2_act    = zeros(1, N_PASOS);  

for paso = 1:N_PASOS
    traci.simulationStep();

    obs_paso = leer_trafico(traci);
    cola_act(paso)   = sum(obs_paso(1:69))    * 20;
    espera_act(paso) = sum(obs_paso(208:276)) * 300;
    vel_act(paso)    = mean(obs_paso(70:138)) * 13.89 * 3.6;
    autos_act(paso)  = double(traci.vehicle.getIDCount());

    % ── CO2: suma de todos los carriles (mg/s) ──────────────────────────
    co2_paso = 0;
    for i = 1:length(carriles)
        co2_paso = co2_paso + ...
            double(traci.lane.getCO2Emission(carriles{i}));
    end
    co2_act(paso) = co2_paso;
    % ────────────────────────────────────────────────────────────────────

    if mod(paso, 100) == 0
        franja = 'Valle'; if paso > 600, franja = 'Punta'; end
        fprintf(' Actuado — Paso %d/%d | Cola: %.1f | Espera: %.1f s | CO2: %.0f mg/s [%s]\n', ...
            paso, N_PASOS, cola_act(paso), espera_act(paso), co2_act(paso), franja);
    end
end
traci.close();

%% ═══════════════════════════════════════════════════════════════════════
%  RESULTADOS
%% ═══════════════════════════════════════════════════════════════════════

%% ── Métricas de tráfico ──────────────────────────────────────────────────
cola_media_dqn  = mean(cola_dqn);
cola_media_fijo = mean(cola_fijo);
esp_media_dqn   = mean(espera_dqn);
esp_media_fijo  = mean(espera_fijo);
vel_media_dqn   = mean(vel_dqn);
vel_media_fijo  = mean(vel_fijo);

red_cola   = (cola_media_fijo - cola_media_dqn)  / cola_media_fijo  * 100;
red_espera = (esp_media_fijo  - esp_media_dqn)   / esp_media_fijo   * 100;
mej_vel    = (vel_media_dqn   - vel_media_fijo)   / vel_media_fijo   * 100;

% ── Control actuado (segunda línea base) ──
cola_media_act = mean(cola_act);
esp_media_act  = mean(espera_act);
vel_media_act  = mean(vel_act);
% DQN frente al actuado
red_cola_act   = (cola_media_act - cola_media_dqn) / cola_media_act * 100;
red_espera_act = (esp_media_act  - esp_media_dqn)  / esp_media_act  * 100;
mej_vel_act    = (vel_media_dqn  - vel_media_act)  / vel_media_act  * 100;
% Actuado frente al tiempo fijo
red_cola_af    = (cola_media_fijo - cola_media_act) / cola_media_fijo * 100;
red_espera_af  = (esp_media_fijo  - esp_media_act)  / esp_media_fijo  * 100;
mej_vel_af     = (vel_media_act   - vel_media_fijo) / vel_media_fijo  * 100;

%% ── Métricas de CO2 (mg/s → gramos totales emitidos) ────────────────────
% g = suma(mg/s × 1s) / 1000
co2_valle_dqn  = sum(co2_dqn(1:600))    / 1000;  
co2_valle_fijo = sum(co2_fijo(1:600))   / 1000;
co2_punta_dqn  = sum(co2_dqn(601:1200)) / 1000;
co2_punta_fijo = sum(co2_fijo(601:1200))/ 1000;
co2_total_dqn  = sum(co2_dqn)           / 1000;
co2_total_fijo = sum(co2_fijo)          / 1000;

red_co2_valle = (co2_valle_fijo - co2_valle_dqn) / co2_valle_fijo * 100;
red_co2_punta = (co2_punta_fijo - co2_punta_dqn) / co2_punta_fijo * 100;
red_co2_total = (co2_total_fijo - co2_total_dqn) / co2_total_fijo * 100;

% ── CO2 del control actuado ──
co2_valle_act = sum(co2_act(1:600))    / 1000;
co2_punta_act = sum(co2_act(601:1200)) / 1000;
co2_total_act = sum(co2_act)           / 1000;
red_co2_valle_act = (co2_valle_act - co2_valle_dqn) / co2_valle_act * 100;  % DQN vs actuado
red_co2_punta_act = (co2_punta_act - co2_punta_dqn) / co2_punta_act * 100;
red_co2_total_act = (co2_total_act - co2_total_dqn) / co2_total_act * 100;
red_co2_valle_af  = (co2_valle_fijo - co2_valle_act) / co2_valle_fijo * 100; % actuado vs fijo
red_co2_punta_af  = (co2_punta_fijo - co2_punta_act) / co2_punta_fijo * 100;
red_co2_total_af  = (co2_total_fijo - co2_total_act) / co2_total_fijo * 100;

%% ── Imprimir resumen ─────────────────────────────────────────────────────
fprintf('\n══════════════════════════════════════════════════════════════\n');
fprintf('RESULTADOS — Red de 6 semáforos (agente v10)\n');
fprintf('══════════════════════════════════════════════════════════════\n');
fprintf('Cola media (veh)  DQN: %.2f | Fijo: %.2f | Reducción: %.1f%%\n', ...
    cola_media_dqn, cola_media_fijo, red_cola);
fprintf('Espera media (s)  DQN: %.2f | Fijo: %.2f | Reducción: %.1f%%\n', ...
    esp_media_dqn, esp_media_fijo, red_espera);
fprintf('Vel. media (km/h) DQN: %.2f | Fijo: %.2f | Mejora: +%.1f%%\n', ...
    vel_media_dqn, vel_media_fijo, mej_vel);
fprintf('──────────────────────────────────────────────────────────────\n');
fprintf('CO2 valle (g)     DQN: %.1f | Fijo: %.1f | Reducción: %.1f%%\n', ...
    co2_valle_dqn, co2_valle_fijo, red_co2_valle);
fprintf('CO2 punta (g)     DQN: %.1f | Fijo: %.1f | Reducción: %.1f%%\n', ...
    co2_punta_dqn, co2_punta_fijo, red_co2_punta);
fprintf('CO2 total (g)     DQN: %.1f | Fijo: %.1f | Reducción: %.1f%%\n', ...
    co2_total_dqn, co2_total_fijo, red_co2_total);
fprintf('══════════════════════════════════════════════════════════════\n');
fprintf('CONTROL ACTUADO (segunda línea base)\n');
fprintf('══════════════════════════════════════════════════════════════\n');
fprintf('                  Actuado | DQN vs actuado | Actuado vs fijo\n');
fprintf('Cola media (veh)  %7.2f | %9.1f%%     | %9.1f%%\n', cola_media_act, red_cola_act, red_cola_af);
fprintf('Espera media (s)  %7.2f | %9.1f%%     | %9.1f%%\n', esp_media_act,  red_espera_act, red_espera_af);
fprintf('Vel. media (km/h) %7.2f | %+9.1f%%     | %+9.1f%%\n', vel_media_act, mej_vel_act, mej_vel_af);
fprintf('CO2 valle (g)     %7.1f | %9.1f%%     | %9.1f%%\n', co2_valle_act, red_co2_valle_act, red_co2_valle_af);
fprintf('CO2 punta (g)     %7.1f | %9.1f%%     | %9.1f%%\n', co2_punta_act, red_co2_punta_act, red_co2_punta_af);
fprintf('CO2 total (g)     %7.1f | %9.1f%%     | %9.1f%%\n', co2_total_act, red_co2_total_act, red_co2_total_af);
fprintf('(reducción positiva = mejor el primero; DQN vs actuado: positivo = DQN mejor)\n');
fprintf('══════════════════════════════════════════════════════════════\n');

%% ── Guardar resultados ───────────────────────────────────────────────────
T = table((1:N_PASOS)', ...
    cola_dqn', espera_dqn', vel_dqn', autos_dqn', co2_dqn', ...
    cola_fijo', espera_fijo', vel_fijo', autos_fijo', co2_fijo', ...
    cola_act', espera_act', vel_act', autos_act', co2_act', ...
    'VariableNames', {'Paso', ...
    'Cola_DQN','Espera_DQN','Vel_DQN','Autos_DQN','CO2_DQN_mgs', ...
    'Cola_Fijo','Espera_Fijo','Vel_Fijo','Autos_Fijo','CO2_Fijo_mgs', ...
    'Cola_Act','Espera_Act','Vel_Act','Autos_Act','CO2_Act_mgs'});

T_resumen = table( ...
    {'Cola media (veh)';'Espera media (s)';'Vel. media (km/h)'; ...
     'CO2 valle (g)';'CO2 punta (g)';'CO2 total (g)'}, ...
    [cola_media_dqn; esp_media_dqn; vel_media_dqn; ...
     co2_valle_dqn;  co2_punta_dqn; co2_total_dqn], ...
    [cola_media_fijo; esp_media_fijo; vel_media_fijo; ...
     co2_valle_fijo;  co2_punta_fijo; co2_total_fijo], ...
    [red_cola; red_espera; mej_vel; ...
     red_co2_valle; red_co2_punta; red_co2_total], ...
    [cola_media_act; esp_media_act; vel_media_act; ...
     co2_valle_act;  co2_punta_act; co2_total_act], ...
    [red_cola_act; red_espera_act; mej_vel_act; ...
     red_co2_valle_act; red_co2_punta_act; red_co2_total_act], ...
    [red_cola_af; red_espera_af; mej_vel_af; ...
     red_co2_valle_af; red_co2_punta_af; red_co2_total_af], ...
    'VariableNames', {'Metrica','DQN_v10','Tiempo_Fijo','Variacion_pct', ...
                      'Actuado','DQN_vs_Actuado_pct','Actuado_vs_Fijo_pct'});

timestamp = datestr(now, 'yyyymmdd_HHMM');
ruta_mat  = fullfile(RUTA_RESULTADOS, ['resultados_v10_' timestamp sufijo '.mat']);
ruta_xlsx = fullfile(RUTA_RESULTADOS, ['resultados_v10_' timestamp sufijo '.xlsx']);

save(ruta_mat, 'T', 'T_resumen', ...
     'cola_dqn',  'espera_dqn',  'vel_dqn',  'co2_dqn', ...
     'cola_fijo', 'espera_fijo', 'vel_fijo', 'co2_fijo', ...
     'cola_act',  'espera_act',  'vel_act',  'co2_act', '-v7.3');
writetable(T,         ruta_xlsx, 'Sheet', 'Datos_por_paso');
writetable(T_resumen, ruta_xlsx, 'Sheet', 'Resumen');

fprintf('\n✓ Resultados guardados en:\n  %s\n  %s\n', ruta_mat, ruta_xlsx);

%% ── Gráficas ─────────────────────────────────────────────────────────────
% Cola, tiempo de espera, velocidad media, vehículos en la red y emisiones de CO2.
% Colores: RL-DQN azul | Tiempo fijo rojo | Actuado naranja.
AZUL    = [0 0.447 0.741];
ROJO    = [0.85 0.10 0.10];
NARANJA = [1.00 0.55 0.00];
controles = {'DQN',    'Fijo',        'Act'};
colores   = {AZUL,     ROJO,          NARANJA};
etiquetas = {'RL-DQN', 'Tiempo fijo', 'Actuado'};

magnitudes = {'Cola', 'Espera', 'Vel', 'Autos', 'CO2'};
titulos    = {'Cola total', 'Tiempo de espera total', 'Velocidad media', 'Vehículos en la red', 'Emisiones de CO_2'};
ejes_y     = {'Vehículos detenidos', 'Segundos', 'km/h', 'Vehículos', ['CO_2 (' CO2_UNIDAD ')']};
x_paso     = T.Paso;

if ~SEPARADAS
    fig = figure('Color', 'w', 'Position', [80 60 1250 850]);
    tl  = tiledlayout(fig, 3, 2, 'TileSpacing', 'compact', 'Padding', 'compact');
    title(tl, 'Comparativa de control: RL-DQN, tiempo fijo y actuado', 'FontWeight', 'bold');
end

for k = 1:numel(magnitudes)
    if SEPARADAS
        fig = figure('Color', 'w', 'Position', [100 100 900 450]);
        ax  = axes(fig);
    else
        ax = nexttile(tl);
    end
    [h, ymax, ymin] = dibujar(ax, x_paso, T, magnitudes{k}, controles, colores, SUAVIZADO, CO2_UNIDAD);

    title(ax, titulos{k});
    xlabel(ax, 'Paso de simulación (s)');
    ylabel(ax, ejes_y{k});
    xlim(ax, [0 N_PASOS]);  xticks(ax, 0:200:N_PASOS);
    if strcmp(magnitudes{k}, 'Vel')
        ylim(ax, [floor(ymin) - 1, ceil(ymax) + 1]);
    else
        ylim(ax, [0, ymax * 1.05]);
    end
    ax.YAxis.Exponent = 0;                      % números completos, sin ×10^5
    grid(ax, 'on'); box(ax, 'on'); ax.FontSize = 10;
    if MARCAR_FRANJAS
        xline(ax, 600, '--', 'Color', [0.4 0.4 0.4], 'HandleVisibility', 'off');   % valle | punta
    end

    if SEPARADAS
        legend(ax, h, etiquetas, 'Location', 'northwest');
        if GUARDAR_PNG
            exportgraphics(fig, fullfile(RUTA_RESULTADOS, ['comparativa_' magnitudes{k} '_' timestamp sufijo '.png']), 'Resolution', 300);
        end
    elseif k == 1
        h1 = h;  ax1 = ax;
    end
end

if ~SEPARADAS
    lgd = legend(ax1, h1, etiquetas, 'FontSize', 12, 'Box', 'on');
    lgd.Layout.Tile = 6;                         % la leyenda ocupa la sexta casilla libre
    if GUARDAR_PNG
        exportgraphics(fig, fullfile(RUTA_RESULTADOS, ['comparativa_5_graficas_' timestamp sufijo '.png']), 'Resolution', 300);
    end
end
if GUARDAR_PNG
    fprintf('✓ Gráficas guardadas en: %s\n', RUTA_RESULTADOS);
end

%% ── Funciones locales ────────────────────────────────────────────────────
function c = nombre_columna(mag, ctrl)
% Nombres de columna de la tabla T: Cola_DQN, Espera_Fijo, Vel_Act, Autos_DQN, CO2_DQN_mgs ...
    c = [mag '_' ctrl];
    if strcmp(mag, 'CO2'), c = [c '_mgs']; end
end

function [h, ymax, ymin] = dibujar(ax, paso, T, mag, controles, colores, suavizado, co2_unidad)
% Dibuja los tres controles de una magnitud. Devuelve los manejadores en el orden de 'controles'.
    hold(ax, 'on');
    h = gobjects(1, numel(controles));
    ymax = -inf;  ymin = inf;
    for i = numel(controles):-1:1                
        y = double(T.(nombre_columna(mag, controles{i})));
        if strcmp(mag, 'CO2') && strcmp(co2_unidad, 'g/s'), y = y / 1000; end
        if suavizado > 1, y = movmean(y, suavizado); end
        h(i) = plot(ax, paso, y, 'Color', colores{i}, 'LineWidth', 1.3);
        ymax = max(ymax, max(y));  ymin = min(ymin, min(y));
    end
    hold(ax, 'off');
end