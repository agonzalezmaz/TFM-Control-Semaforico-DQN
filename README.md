# Optimización del tráfico urbano mediante aprendizaje por refuerzo y redes neuronales

**Trabajo Fin de Máster (TFM)**  
**Autor:** Alberto González Mazuecos  
**Universitat Oberta de Catalunya (UOC)**

## Descripción

Este repositorio reúne el código y los archivos de simulación desarrollados para un estudio de control semafórico adaptativo mediante aprendizaje profundo por refuerzo, aplicado a una intersección urbana real de Madrid.

El proyecto utiliza **SUMO** para la simulación microscópica del tráfico y **MATLAB** para el diseño, entrenamiento y evaluación de un agente **Deep Q-Network (DQN)**. La comunicación entre ambos entornos se realiza mediante **TraCI**.

## Objetivo

Evaluar si un controlador semafórico basado en DQN puede mejorar la movilidad urbana frente a dos estrategias de referencia:

- Control de **tiempo fijo**.
- Control **actuado**.

La evaluación considera la longitud de las colas, el tiempo de espera, la ocupación o número de vehículos, la velocidad media y las emisiones estimadas de CO₂.

## Componentes del proyecto

- **MATLAB:** definición del entorno de aprendizaje, agente DQN, entrenamiento, evaluación y análisis de resultados.
- **SUMO:** red vial, demanda de tráfico, configuración de semáforos y escenarios de simulación.
- **TraCI:** intercambio de observaciones y acciones entre el controlador y la simulación.

> La ubicación y los nombres concretos de los scripts deben consultarse en las carpetas del repositorio. Este README describe el funcionamiento general, no un inventario verificado de archivos.

## Requisitos

- MATLAB 2026a con **Reinforcement Learning Toolbox** y **Deep Learning Toolbox**.
- SUMO v.1.27, incluidas sus herramientas y la interfaz TraCI.
- TraCI
- Python 3.13

## Ejecución y reproducción

1. Descargar o clonar este repositorio.
2. Instalar y configurar MATLAB, SUMO y las dependencias necesarias.
3. Revisar las rutas de los archivos de red, demanda y configuración de SUMO en los scripts.
4. Configurar la conexión TraCI y verificar que SUMO puede iniciarse desde el entorno de ejecución.
5. Ejecutar el script de entrenamiento (entrenar_dqn.m )o cargar el agente entrenado, según los archivos disponibles.
6. Ejecutar los escenarios de evaluación para DQN, tiempo fijo y control actuado (evaluar_dqn.m).

**Nota de reproducibilidad:** los comandos de ejecución, las rutas relativas, los nombres de scripts y las semillas deben ajustarse a los archivos efectivamente publicados. No se garantiza una ejecución automática sin esa configuración.

## Alcance y limitaciones

Los resultados corresponden a un entorno de **simulación**, aunque el caso de estudio se construye a partir de información real de tráfico y fases semafóricas. Por tanto, no constituyen una validación del sistema en una instalación semafórica real. La representatividad de la demanda y las restricciones operativas pueden influir en la generalización de los resultados.

## Acceso y uso

Repositorio destinado inicialmente a la revisión académica del TFM. Su acceso se gestiona mediante los permisos de GitHub. **No se concede una licencia de reutilización del código mediante este README**; cualquier permiso de uso o distribución deberá establecerse expresamente.

Esta obra se encuentra sujeta a la licencia Creative Commons Reconocimiento - No Comercial - Sin Obra Derivada
Copyright ©2027 Alberto González Mazuecos
