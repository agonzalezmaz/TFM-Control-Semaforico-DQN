% Autor: Alberto González Mazuecos 
% Proyecto: Optimización del tráfico urbano mediante aprendizaje por refuerzo y redes neuronales
% Fecha: Enero 2027

function obs = leer_trafico(traci)
% LEER_TRAFICO  Lee el estado del tráfico de los 6 semáforos via TraCI
%
% Salida:
%   obs - Vector [282×1] normalizado:
%         1:69   → cola por carril (norm. /30)
%         70:138 → velocidad por carril (norm. /13.89)
%         139:207→ vehículos por carril (norm. /30)
%         208:276→ espera por carril (norm. /1000)
%         277:282→ fase actual de cada semáforo (/5)

c1 = {'-1002_0','-1002_1','-1002_2', ...
      '-E1_0','-E1_1','-E1_2', ...
      '2011_0','2011_1','2011_2', ...
      '1001_0','1001_1','1001_2', ...
      '1002_0','1002_1','1002_2', ...
      ':3167891776_w1_0'};

c2 = {'1003_0','1003_1', ...
      '-1004_0','-1004_1', ...
      '2001_0','2001_1','2001_2', ...
      ':100881579_w1_0'};

c3 = {'2004_0','2004_1','2004_2', ...
      '1006_0','1006_1', ...
      '1005_0','1005_1','1005_2', ...
      ':98999836_w1_0'};

c4 = {'1008_0','1008_1','1008_2', ...
      '1007_0','1007_1','1007_2', ...
      '2005_0','2005_1','2005_2', ...
      'E1_0','E1_1','E1_2', ...
      '-1008_0','-1008_1','-1008_2'};

c5 = {'-11105757#0_1','-11105757#0_2', ...
      '1010_0','1010_1', ...
      '-1010_0','-1010_1', ...
      '2007_0','2007_1','2007_2', ...
      ':98999476_w1_0'};

c6 = {'2009_0','2009_1','2009_2', ...
      '1012_0','1012_1', ...
      '-1012_0','-1012_1', ...
      '1011_0','1011_1', ...
      '428266992_0', ...
      ':98984112_w0_0'};

carriles   = [c1, c2, c3, c4, c5, c6];
semaforos  = {'98989153','100881579','98999837','98989155','98999560','98988033'};

n_carriles  = length(carriles);
n_semaforos = length(semaforos);
obs = zeros(n_carriles * 4 + n_semaforos, 1);

for i = 1:n_carriles
    l = carriles{i};
    try
        cola = double(traci.lane.getLastStepHaltingNumber(l));
        vel  = double(traci.lane.getLastStepMeanSpeed(l));
        ocup = double(traci.lane.getLastStepVehicleNumber(l));
        esp  = double(traci.lane.getWaitingTime(l));
    catch
        cola = 0; vel = 0; ocup = 0; esp = 0;
    end
    obs(i)                = min(cola / 30,  1);
    obs(i + n_carriles)   = min(vel  / 13.89, 1);
    obs(i + n_carriles*2) = min(ocup / 30, 1);
    obs(i + n_carriles*3) = min(esp  / 1000, 1);
end

for j = 1:n_semaforos
    try
        fase = double(traci.trafficlight.getPhase(semaforos{j}));
    catch
        fase = 0;
    end
    obs(n_carriles * 4 + j) = fase / 5;
end

end