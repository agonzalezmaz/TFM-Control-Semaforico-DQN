% Autor: Alberto González Mazuecos 
% Proyecto: Optimización del tráfico urbano mediante aprendizaje por refuerzo y redes neuronales
% Fecha: Enero 2027

%% entrenar_dqn.m — Agente v10 
% Crea el agente RL, define sus hiperparámetros y la red neuronal.
% Ejecuta el entrenamiento a través de la simulación en SUMO via TRACI.
clear; clc;

cd 'C:\Users\alberto.mazuecos\OneDrive - Accenture\UOC\TFM\Code'
RUTA_CFG     = 'C:\Users\alberto.mazuecos\OneDrive - Accenture\UOC\TFM\Code\sumo_files\red_vial.sumocfg';
RUTA_MODELOS = 'C:\Users\alberto.mazuecos\OneDrive - Accenture\UOC\TFM\Code\modelos';

if ~exist(RUTA_MODELOS, 'dir'), mkdir(RUTA_MODELOS); end

%% ── 1. Conectar y crear entorno ──────────────────────────────────────────
traci = conexion_sumo(RUTA_CFG, false);
env   = EntornoRedVial(traci, RUTA_CFG);
env.usar_amarillo = true;   

%% ── 2. Red neuronal Q ────────────────────────────────────────────────────
red_q = [
    featureInputLayer(282, 'Name', 'estado')
    fullyConnectedLayer(256, 'Name', 'fc1')
    reluLayer('Name', 'relu1')
    fullyConnectedLayer(256, 'Name', 'fc2')
    reluLayer('Name', 'relu2')
    fullyConnectedLayer(128, 'Name', 'fc3')
    reluLayer('Name', 'relu3')
    fullyConnectedLayer(64,  'Name', 'q_values')
    ];

critico = rlVectorQValueFunction(red_q, ...
    env.getObservationInfo, env.getActionInfo);

%% ── 3. Opciones del agente ───────────────────────────────────────────────
opts_agente = rlDQNAgentOptions();
opts_agente.ExperienceBufferLength                   = 50000;
opts_agente.MiniBatchSize                            = 64; 
opts_agente.DiscountFactor                           = 0.97;
opts_agente.TargetUpdateFrequency                    = 100; 
opts_agente.TargetSmoothFactor                       = 1e-1;
opts_agente.EpsilonGreedyExploration.Epsilon         = 1.0;
opts_agente.EpsilonGreedyExploration.EpsilonDecay    = 1.5e-3;   % TASA por paso
opts_agente.EpsilonGreedyExploration.EpsilonMin      = 0.05;
opts_agente.CriticOptimizerOptions.LearnRate         = 1e-3; 
opts_agente.CriticOptimizerOptions.GradientThreshold = 1;

agente = rlDQNAgent(critico, opts_agente);

% Epsilon en el log del entorno: se toman los mismos valores que el agente
env.eps_inicial   = opts_agente.EpsilonGreedyExploration.Epsilon;
env.eps_decay     = opts_agente.EpsilonGreedyExploration.EpsilonDecay;
env.eps_min       = opts_agente.EpsilonGreedyExploration.EpsilonMin;
env.pasos_totales = 0;
fprintf('✓ Agente DQN v10 creado (282 obs, 64 acciones, verde_min=20s, amarillo=%d)\n', env.usar_amarillo);

%% ── 4. Opciones de entrenamiento ─────────────────────────────────────────
opts_train = rlTrainingOptions( ...
    'MaxEpisodes',                100, ...
    'MaxStepsPerEpisode',         60, ...
    'ScoreAveragingWindowLength', 10, ...
    'StopTrainingCriteria',      'EpisodeCount', ...
    'StopTrainingValue',          100, ...
    'Plots',                     'training-progress', ...
    'Verbose',                    true);

%% ── 5. Entrenar ──────────────────────────────────────────────────────────
fprintf('Iniciando entrenamiento v10 (100 ep × 60 dec × 20 pasos = 1200s/ep)...\n');
fprintf('Estimación: ~%.1f horas\n', (4.78*60 + 15)*100/3600);
resultado = train(agente, env, opts_train);

%% ── 6. Guardar ───────────────────────────────────────────────────────────
timestamp = datestr(now, 'yyyymmdd_HHMM');
ruta_guardado = fullfile(RUTA_MODELOS, ['agente_6tl_v10_' timestamp '.mat']);
save(ruta_guardado, 'agente', 'resultado', '-v7.3');
fprintf('✓ Agente v10 guardado en: %s\n', ruta_guardado);