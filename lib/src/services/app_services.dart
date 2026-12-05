import 'cita_service.dart';
import 'dataset_ml_service.dart';
import 'intervencion_cita_service.dart';
import 'modelo_ml_service.dart';
import 'motor_ml_service.dart';
import 'paciente_service.dart';
import 'prediccion_cita_service.dart';
import 'psicologo_service.dart';

final pacienteService = PacienteService();
final psicologoService = PsicologoService();
final citaService = CitaService();
final modeloMlService = ModeloMlService();
final prediccionCitaService = PrediccionCitaService();
final intervencionCitaService = IntervencionCitaService();
final datasetMlService = DatasetMlService();
final motorMlService = MotorMlService(datasetMlService, modeloMlService);
