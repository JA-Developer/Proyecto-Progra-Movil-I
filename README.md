# 🧠 PsicoMetrics
### Inteligencia móvil para una gestión psicológica más eficiente

<p align="center">
  <strong>Aplicación móvil desarrollada con Flutter y Dart</strong>
  <br>
  Predicción de asistencia a sesiones psicológicas mediante Machine Learning y almacenamiento local con SQLite.
</p>

<p align="center">
  ![Flutter](https://img.shields.io/badge/Flutter-Framework-02569B?style=for-the-badge&logo=flutter&logoColor=white)
  ![Dart](https://img.shields.io/badge/Dart-Language-0175C2?style=for-the-badge&logo=dart&logoColor=white)
  ![SQLite](https://img.shields.io/badge/SQLite-Database-003B57?style=for-the-badge&logo=sqlite&logoColor=white)
  ![Machine Learning](https://img.shields.io/badge/Machine_Learning-Predictions-0D9488?style=for-the-badge)
</p>

---

## 📌 Sobre el proyecto

**PsicoMetrics** es una aplicación móvil diseñada para facilitar la administración de una clínica psicológica mediante herramientas de gestión y análisis predictivo.

Su principal objetivo es ayudar a identificar posibles inasistencias a sesiones psicológicas, permitiendo anticipar situaciones de riesgo y facilitar la implementación de acciones preventivas.

La aplicación integra tecnologías de desarrollo móvil, almacenamiento local y aprendizaje automático para ofrecer una solución funcional, organizada y accesible.

## 🎯 Objetivo principal

Desarrollar una aplicación móvil utilizando Flutter y Dart que permita administrar pacientes, psicólogos y citas, incorporando modelos de Machine Learning para estimar la probabilidad de asistencia y calcular posibles pérdidas económicas.

## ✨ Funcionalidades principales

| Funcionalidad | Descripción |
|---|---|
| 📊 Inicio | Tablero con indicadores generales de la clínica. |
| 📅 Gestión de citas | Registro, consulta y seguimiento de sesiones. |
| 🤖 Predicción ML | Estimación de probabilidades de asistencia. |
| 🚦 Clasificación de riesgos | Identificación de niveles bajo, moderado, alto y crítico. |
| 🔔 Intervenciones | Registro de recordatorios, confirmaciones y reprogramaciones. |
| 👥 Gestión clínica | Administración de pacientes y psicólogos. |
| 🧠 Modelos ML | Administración, evaluación y entrenamiento de modelos. |
| 💾 SQLite | Almacenamiento local y funcionamiento sin conexión a internet. |

## 🏗️ Módulos del sistema

La aplicación está organizada en cinco módulos principales:

**1. Inicio**
- Indicadores generales.
- Resumen de citas programadas.
- Pacientes registrados.
- Alertas y pérdidas esperadas.

**2. Citas**
- Registro de nuevas sesiones.
- Consulta de citas.
- Gestión de estados.
- Control de tarifas y asistencia.

**3. Riesgo ML**
- Generación de predicciones.
- Cálculo de probabilidades.
- Estimación de pérdidas económicas.
- Clasificación automática de riesgos.

**4. Clínica**
- Administración de pacientes.
- Gestión de psicólogos.
- Códigos pseudonimizados.
- Control de consentimiento.

**5. Modelos**
- Administración de algoritmos.
- Evaluación de métricas.
- Consulta del conjunto de datos.
- Reentrenamiento de modelos.

## 🚦 Clasificación de riesgos

PsicoMetrics utiliza cuatro niveles para organizar las prioridades de seguimiento:

| Nivel | Probabilidad de inasistencia | Acción |
|---|---:|---|
| 🟢 Bajo | Menor al 15 % | Recordatorio estándar |
| 🟡 Moderado | 15 % – 29.9 % | Mensaje personalizado |
| 🟠 Alto | 30 % – 49.9 % | Confirmación interactiva |
| 🔴 Crítico | 50 % o superior | Llamada telefónica directa |

## 🧮 Cálculo de pérdida esperada

El sistema incorpora una fórmula para estimar la posible pérdida económica de una sesión:

**Pérdida esperada = (1 − P) × Costo base**

Donde:

- **P:** Probabilidad estimada de asistencia.
- **Costo base:** Valor económico de la sesión.

## 🛠️ Tecnologías utilizadas

| Tecnología | Aplicación |
|---|---|
| Flutter | Desarrollo de la interfaz móvil. |
| Dart | Lenguaje de programación principal. |
| SQLite | Base de datos local. |
| Machine Learning | Predicción de asistencia. |
| XGBoost | Modelo predictivo destacado en la evaluación. |

## 🔬 Modelos de Machine Learning

El proyecto contempla la evaluación y comparación de cuatro algoritmos:

- XGBoost.
- Bosques Aleatorios.
- Modelo Bayesiano.
- Regresión Logística.

La evaluación presentada en el proyecto utiliza métricas como ROC-AUC, PR-AUC, Brier y ECE para analizar el rendimiento de los modelos.

## 🔐 Seguridad y almacenamiento

- Persistencia de información mediante SQLite.
- Funcionamiento local sin depender de servidores externos.
- Identificación pseudonimizada de pacientes.
- Control de consentimiento.
- Integridad referencial de los registros.
- Confirmaciones antes de ejecutar acciones sensibles sobre los datos.

## 🚀 Instalación y ejecución

Para ejecutar el proyecto localmente, sigue estos pasos:

**1. Clonar el repositorio**

```bash
git clone https://github.com/JA-Developer/Proyecto-Progra-Movil-I.git
```

**2. Ingresar al directorio**

```bash
cd Proyecto-Progra-Movil-I
```

**3. Instalar las dependencias**

```bash
flutter pub get
```

**4. Verificar la configuración de Flutter**

```bash
flutter doctor
```

**5. Ejecutar la aplicación**

```bash
flutter run
```

> Es necesario tener Flutter y Dart instalados y un dispositivo o emulador configurado.

## 📸 Capturas de pantalla

A continuación se pueden incorporar imágenes de las principales funcionalidades de PsicoMetrics.

| Inicio | Citas |
|---|---|
| *Agregar captura aquí* | *Agregar captura aquí* |

| Riesgo ML | Gestión clínica |
|---|---|
| *Agregar captura aquí* | *Agregar captura aquí* |

| Modelos ML | Base de datos |
|---|---|
| *Agregar captura aquí* | *Agregar captura aquí* |

## 👨‍💻 Equipo de desarrollo

Proyecto desarrollado en equipo como parte de la asignatura **Programación Móvil I**.

| Integrante | Participación |
|---|---|
| Meilyn Lisbet Castillo Juanez | Desarrollo del proyecto |
| Truman Hernán Castañeda Barahona | Desarrollo del proyecto |
| Jesús Armando Sánchez Palma Barahona | Desarrollo del proyecto |

**Universidad:** Universidad Tecnológica de Honduras (UTH).

**Catedrático:** Ing. Kevin Alexander Maradiaga Sarmiento.

## 🎓 Propósito académico

Este proyecto tiene como finalidad poner en práctica los conocimientos adquiridos durante la asignatura Programación Móvil I, aplicando conceptos de:

- Desarrollo de interfaces móviles.
- Programación orientada a objetos con Dart.
- Navegación entre pantallas.
- Gestión de estado.
- Formularios y validaciones.
- Operaciones CRUD.
- Persistencia de datos.
- Integración de modelos de aprendizaje automático.

## 📚 Recursos de aprendizaje

- [Documentación oficial de Flutter](https://docs.flutter.dev/)
- [Documentación oficial de Dart](https://dart.dev/guides)
- [Documentación de SQLite](https://www.sqlite.org/docs.html)

---

<p align="center">
  <strong>🧠 PSICOMETRICS</strong>
  <br>
  <em>Tecnología, inteligencia y prevención al servicio de la salud psicológica.</em>
  <br><br>
  Desarrollado con ❤️ utilizando Flutter y Dart.
  <br>
  © 2026 - Proyecto de Programación Móvil I | UTH
</p>