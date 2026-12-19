% Autor: Alberto González Mazuecos 
% Proyecto: Optimización del tráfico urbano mediante aprendizaje por refuerzo y redes neuronales
% Fecha: Enero 2027

function [cambian, t_verde2] = controlar_semaforos(traci, accion, usar_amarillo, t_verde2, dt)
% CONTROLAR_SEMAFOROS  Aplica una acción a los 6 semáforos 
%
% Cada semáforo se controla con 1 bit de la acción (0-63):
%   Bit 0 → Semáforo 1: 98989153  (Av. Concha Espina O)
%   Bit 1 → Semáforo 2: 100881579 (P. de la Habana S)
%   Bit 2 → Semáforo 3: 98999837  (C. del Segre)
%   Bit 3 → Semáforo 4: 98989155  (Av. Concha Espina E)
%   Bit 4 → Semáforo 5: 98999560  (P. de la Habana N)
%   Bit 5 → Semáforo 6: 98988033  (C. Padre Damián)

% Verde mínimo (s) por semáforo, en el orden de la lista 'semaforos'
VERDE_MIN2 = [35 30 20 35 30 30];
T_AMARILLO = 3;   % duración de la fase amarilla en el programa de SUMO (s)

semaforos = {'98989153', '100881579', '98999837', '98989155', '98999560', '98988033'};
cambian = false(1, 6);
t_nuevo = t_verde2;

for s = 1:6
    bit  = double(bitand(bitshift(uint32(accion), -(s-1)), uint32(1)));
    fase = int32(bit * 2);  % 0 → fase 0, 1 → fase 2
    try
        actual = double(traci.trafficlight.getPhase(semaforos{s}));

        % No abandonar el verde secundario antes de su mínimo
        if actual == 2 && fase == 0 && t_verde2(s) < VERDE_MIN2(s)
            fase = int32(2);
        end

        % Tiempo en verde de la fase 2 en la próxima decisión
        if fase == 2 && actual == 2
            t_nuevo(s) = t_verde2(s) + dt;                         % sigue en verde 2
        elseif fase == 2 && actual == 0
            t_nuevo(s) = max(dt - T_AMARILLO * usar_amarillo, 0);  % entra en verde 2 (tras el amarillo)
        elseif fase == 0
            t_nuevo(s) = 0;
        end

        if usar_amarillo
            if actual == 0 && fase == 2
                fase = int32(1);  cambian(s) = true;   % amarillo antes del verde secundario
            elseif actual == 2 && fase == 0
                fase = int32(3);  cambian(s) = true;   % amarillo antes del verde principal
            elseif actual == 1 || actual == 3
                continue;   % ya está en amarillo: SUMO completa la transición
            end
        end
        traci.trafficlight.setPhase(semaforos{s}, fase);
    catch
    end
end

t_verde2 = t_nuevo;

end