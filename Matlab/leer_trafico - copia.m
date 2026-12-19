function obs = leer_trafico(traci)
% LEER_TRAFICO  Lee el estado del tráfico de los 6 semáforos via TraCI
%
% Salida:
%   obs - Vector [282×1] normalizado:
%         1:69   → cola por carril (norm. /20)
%         70:138 → velocidad por carril (norm. /13.89)
%         139:207→ ocupación por carril (0-1)
%         208:276→ espera por carril (norm. /300)
%         277:282→ fase actual de cada semáforo (/5)

c1 = {'-8014111#9_0','-8014111#9_1','-8014111#9_2', ...
      '-E1_0','-E1_1','-E1_2', ...
      '311203091#1_0','311203091#1_1','311203091#1_2', ...
      '8014111#6_0','8014111#6_1','8014111#6_2', ...
      '8014111#8_0','8014111#8_1','8014111#8_2', ...
      ':3167891776_w1_0'};

c2 = {'1032962168#3_0','1032962168#3_1', ...
      '11340552_0','11340552_1', ...
      '44335671_0','44335671_1','44335671_2', ...
      ':100881579_w1_0'};

c3 = {'1052240656_0','1052240656_1','1052240656_2', ...
      '261560483_0','261560483_1', ...
      '43798338#2_0','43798338#2_1','43798338#2_2', ...
      ':98999836_w1_0'};

c4 = {'-E2_0','-E2_1','-E2_2', ...
      '-E3_0','-E3_1','-E3_2', ...
      '1052240655_0','1052240655_1','1052240655_2', ...
      'E1_0','E1_1','E1_2', ...
      'E2_0','E2_1','E2_2'};

c5 = {'-11105757#0_1','-11105757#0_2', ...
      '11105762_0','11105762_1', ...
      '11105765_0','11105765_1', ...
      '262144293_0','262144293_1','262144293_2', ...
      ':98999476_w1_0'};

c6 = {'1052240657_0','1052240657_1','1052240657_2', ...
      '11104389_0','11104389_1', ...
      '11104407_0','11104407_1', ...
      '311203089#2_0','311203089#2_1', ...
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
        ocup = double(traci.lane.getLastStepOccupancy(l));
        esp  = double(traci.lane.getWaitingTime(l));
    catch
        cola = 0; vel = 0; ocup = 0; esp = 0;
    end
    obs(i)                = min(cola / 20,  1);
    obs(i + n_carriles)   = min(vel  / 13.89, 1);
    obs(i + n_carriles*2) = min(ocup, 1);
    obs(i + n_carriles*3) = min(esp  / 300, 1);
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