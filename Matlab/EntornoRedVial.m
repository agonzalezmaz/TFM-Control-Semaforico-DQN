% Autor: Alberto González Mazuecos 
% Proyecto: Optimización del tráfico urbano mediante aprendizaje por refuerzo y redes neuronales
% Fecha: Enero 2027

classdef EntornoRedVial < rl.env.MATLABEnvironment
% ENTORNOREDVIAL  Entorno Reinforcement Learning para control de la simulación 

    properties
        traci
        ruta_config
        verde_minimo      = 20   % mínimo 20 segundos entre decisiones
        usar_amarillo     = false  % true: amarillo (3 s, del programa SUMO) al cambiar de fase
        % Pesos de la recompensa [w1 cola, w2 espera, w3 ocupación, w4 velocidad]
        pesos_recompensa  = [0.3 0.3 0.2 0.2]
        max_decisiones    = 60   
        decisiones_actual = 0
        paso_actual       = 0
        eps_inicial       = 1.0
        eps_decay         = 1.5e-3
        eps_min           = 0.05
        pasos_totales     = 0     % pasos del agente acumulados 
        t_verde2          = zeros(1, 6)   % segundos que lleva cada semáforo en verde de la fase 2 (paso peatonal)
    end

    methods
        function env = EntornoRedVial(traci, ruta_config)
            obs_info = rlNumericSpec([282 1], ...
                'LowerLimit', zeros(282,1), ...
                'UpperLimit',  ones(282,1));
            obs_info.Name = 'Estado red vial';

            act_info = rlFiniteSetSpec(0:63);
            act_info.Name = 'Fase semaforos';

            env = env@rl.env.MATLABEnvironment(obs_info, act_info);
            env.traci       = traci;
            env.ruta_config = ruta_config;
        end

        function [obs, recompensa, isDone, info] = step(env, accion)

            if iscell(accion)
                accion_val = accion{1};
            else
                accion_val = double(accion);
            end

            eps_aplicado = max(env.eps_min, ...
                env.eps_inicial * (1 - env.eps_decay)^env.pasos_totales);
            env.pasos_totales = env.pasos_totales + 1;

            [~, env.t_verde2] = controlar_semaforos(env.traci, accion_val, env.usar_amarillo, ...
                env.t_verde2, env.verde_minimo);

            for p = 1:env.verde_minimo
                env.traci.simulationStep();
            end

            obs = leer_trafico(env.traci);

            % Totales en unidades reales (se deshace la normalización de leer_trafico.m)
            cola_total      = sum(obs(1:69))    * 30;       % vehículos detenidos
            velocidad_total = sum(obs(70:138))  * 13.89;    % m/s (suma de la velocidad media de cada carril)
            ocupacion_total = sum(obs(139:207)) * 30;       % vehículos presentes en los 69 carriles
            espera_total    = sum(obs(208:276)) * 1000;      % segundos
            velocidad_media = mean(obs(70:138)) * 13.89 * 3.6;   % km/h 

            % Recompensa :
            w = env.pesos_recompensa;
            recompensa = -(w(1)*cola_total + w(2)*espera_total ...
                         + w(3)*ocupacion_total - w(4)*velocidad_total)/500;

            env.decisiones_actual = env.decisiones_actual + 1;
            env.paso_actual       = env.paso_actual + env.verde_minimo;

            % Log cada 10 decisiones
            if mod(env.decisiones_actual, 10) == 0 || env.decisiones_actual == 1
                autos = double(env.traci.vehicle.getIDCount());
                fprintf('    Paso %4d | Decisión %3d | Autos: %3d | Cola: %.1f | Vel: %.1f km/h | Espera: %.1f | Eps: %.3f | R: %.2f\n', ...
                    env.paso_actual, env.decisiones_actual, ...
                    autos, cola_total, velocidad_media, espera_total, eps_aplicado, recompensa);
            end

            isDone = env.decisiones_actual >= env.max_decisiones;
            info   = [];
        end

        function obs = reset(env)
            try
                env.traci.close();
            catch
            end
            pause(1);

            system('taskkill /F /IM sumo.exe 2>nul');
            system('taskkill /F /IM sumo-gui.exe 2>nul');
            pause(2);

            conectado = false;
            for intento = 1:5
                try
                    env.traci = conexion_sumo(env.ruta_config, false);
                    conectado = true;
                    break;
                catch
                    fprintf('  Reset reintento %d/5...\n', intento);
                    pause(3);
                end
            end

            if ~conectado
                error('No se pudo reiniciar SUMO en reset().');
            end

            env.traci.simulationStep();
            env.decisiones_actual = 0;
            env.paso_actual       = 0;
            env.t_verde2          = zeros(1, 6);   

            fprintf('  Reiniciando episodio...\n');
            obs = leer_trafico(env.traci);
            fprintf('  ✓ Episodio reiniciado.\n');
        end
    end
end