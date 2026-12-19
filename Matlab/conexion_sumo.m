% Autor: Alberto González Mazuecos 
% Proyecto: Optimización del tráfico urbano mediante aprendizaje por refuerzo y redes neuronales
% Fecha: Enero 2027

function traci = conexion_sumo(ruta_config, usar_gui, semilla)
% CONEXION_SUMO  Lanza SUMO y conecta MATLAB via TraCI
%
% Entradas:
%   ruta_config - Ruta completa al archivo .sumocfg
%   usar_gui    - true = SUMO-GUI visible | false = sin ventana (más rápido)
%
% Salida:
%   traci       - Objeto Python con la conexión TraCI activa

if nargin < 2, usar_gui = false; end
if nargin < 3, semilla = 39; end % Semilla de entrenamiento 38

puerto = 8813;

%% ── Paso 1: Matar procesos SUMO anteriores ───────────────────────────────
system('taskkill /F /IM sumo-gui.exe 2>nul');
system('taskkill /F /IM sumo.exe 2>nul');
pause(2);

%% ── Paso 2: Reiniciar Python 3.13 ───────────────────────────────────────
try
    terminate(pyenv);
    pause(2);
catch
end

pyenv('Version', ...
    'C:\Users\alberto.mazuecos\AppData\Local\Programs\Python\Python313\python.exe', ...
    'ExecutionMode', 'OutOfProcess');
pause(1);

%% ── Paso 3: Agregar SUMO tools al path de Python ─────────────────────────
sumo_tools = 'C:\Program Files (x86)\Eclipse\Sumo\tools';
if count(py.sys.path, sumo_tools) == 0
    py.sys.path().insert(int32(0), sumo_tools);
end

%% ── Paso 4: Lanzar SUMO ──────────────────────────────────────────────────
sumo_home = 'C:\Program Files (x86)\Eclipse\Sumo';
if usar_gui
    ejecutable = fullfile(sumo_home, 'bin', 'sumo-gui.exe');
else
    ejecutable = fullfile(sumo_home, 'bin', 'sumo.exe');
end

system(['start "" "' ejecutable '" -c "' ruta_config ...
    '" --remote-port ' num2str(puerto) ' --start --delay 100' ...
    ' --seed ' num2str(semilla)]);
fprintf('  Semilla SUMO: %d\n', semilla);

fprintf('Iniciando SUMO, espera 5 segundos...\n');
pause(5);

%% ── Paso 5: Conectar TraCI con reintentos ────────────────────────────────
traci = py.importlib.import_module('traci');
conectado = false;
for intento = 1:10
    try
        traci.init(int32(puerto));
        conectado = true;
        fprintf('✓ Conectado a SUMO en puerto %d\n', puerto);
        break;
    catch
        fprintf('  Reintentando conexión (%d/10)...\n', intento);
        pause(2);
    end
end

if ~conectado
    error('No se pudo conectar a SUMO tras 10 intentos.');
end

end