/// Etiquetas en español claro para perfiles, equipamiento, molestias, agenda y seguridad.
abstract final class OnboardingLabels {
  static const Map<String, ({String title, String subtitle})> goals = {
    'hybrid_performance': (
      title: 'Fuerza + Running (Híbrido)',
      subtitle: 'Construir fuerza muscular y resistencia cardiovascular a la par.',
    ),
    'race_prep': (
      title: 'Preparar una carrera',
      subtitle: 'Llegar fuerte, con mejor ritmo y cuidando tus articulaciones.',
    ),
    'rehab_return': (
      title: 'Volver a entrenar sin dolor',
      subtitle: 'Recuperar confianza, movilidad y tolerancia de carga paso a paso.',
    ),
    'muscle_gain': (
      title: 'Ganar fuerza y músculo',
      subtitle: 'Priorizar desarrollo muscular con base aeróbica saludable.',
    ),
    'fat_loss': (
      title: 'Bajar grasa y recomponer',
      subtitle: 'Mejorar composición corporal de forma sostenible.',
    ),
    'general_fitness': (
      title: 'Salud y energía diaria',
      subtitle: 'Mantenerte activo toda la semana sin agotarte.',
    ),
  };

  static const Map<String, String> biologicalSex = {
    'male': 'Hombre',
    'female': 'Mujer',
    'other': 'Otro',
    'prefer_not_to_say': 'Prefiero no decir',
  };

  static const Map<String, ({String title, String subtitle})> coachingTones = {
    'motivational': (
      title: 'Cercano y motivador',
      subtitle: 'Refuerzo positivo y foco en constancia sin presión.',
    ),
    'technical': (
      title: 'Técnico y detallado',
      subtitle: 'Explicaciones claras del porqué de cada carga y ritmo.',
    ),
    'direct': (
      title: 'Directo y al grano',
      subtitle: 'Instrucciones concretas, sin rodeos.',
    ),
  };

  static const Map<String, ({String title, String subtitle})> intensityPreferences = {
    'conservative': (
      title: 'Conservador · Progreso suave',
      subtitle: 'Prioriza técnica y asimilación sin fatiga alta.',
    ),
    'balanced': (
      title: 'Equilibrado · Progresivo',
      subtitle: 'Sube carga de forma gradual y sostenible cada semana.',
    ),
    'challenging': (
      title: 'Exigente · Alto empuje',
      subtitle: 'Más volumen e intensidad cuando tus sensaciones y PAR-Q lo permitan.',
    ),
  };

  static const Map<String, String> weekdayFocusOptions = {
    'auto': 'Lo decide la IA',
    'lower_body': 'Piernas / Cadera',
    'upper_body': 'Brazos y Torso',
    'full_body': 'Cuerpo completo',
    'core_rehab': 'Core y Estabilidad',
    'run_easy': 'Running Base',
    'run_long': 'Tirada Larga (km)',
    'hybrid': 'Híbrido (Fuerza + Run)',
  };

  static const Map<String, String> customRunTypes = {
    'auto': 'IA decide',
    'none': 'Sin running',
    'caco': 'CACO (Caminar / Correr)',
    'easy_run': 'Easy Run (Z2)',
    'intervals': 'Intervalos / Series',
    'tempo': 'Tempo controlado',
    'long_run': 'Tirada Larga (km)',
  };

  static const Map<String, String> customMuscleGroups = {
    'full_body': 'Full Body',
    'legs': 'Piernas',
    'glutes': 'Glúteo',
    'arms': 'Brazos',
    'chest': 'Pecho',
    'back': 'Espalda',
    'shoulders': 'Hombros',
    'core': 'Core',
    'rehab': 'Rehab / Rodilla',
  };

  static const Map<String, ({String title, String subtitle})> dailyAddons = {
    'legs_rehab': (
      title: 'Pierna y glúteo diario (rehab)',
      subtitle: 'Añade 1–2 ejercicios suaves de rodilla/cadera en cada día de entreno.',
    ),
    'core': (
      title: 'Core breve diario',
      subtitle: 'Incluye un bloque corto de estabilidad lumbar/abdominal cada sesión.',
    ),
    'mobility': (
      title: 'Movilidad RAMP pre-sesión',
      subtitle: 'Calentamiento articular guiado antes de empezar.',
    ),
  };

  static const List<String> motivationPresets = [
    'Tener más energía en el día',
    'Correr sin dolor de rodilla',
    'Superar mi primera carrera',
    'Ganar fuerza y músculo',
  ];

  static const Map<String, String> raceDistances = {
    'none': 'Sin carrera por ahora',
    '5k': '5K',
    '10k': '10K',
    '21k': '21K (Media)',
    '42k': '42K (Maratón)',
    'hyrox': 'HYROX',
    'other': 'Otra',
  };

  static const Map<String, String> racePriorities = {
    'A': 'A · Meta principal',
    'B': 'B · Preparatoria',
    'C': 'C · Entrenamiento',
  };

  static const List<({String code, String shortLabel, String fullLabel})> weekdays = [
    (code: 'mon', shortLabel: 'L', fullLabel: 'Lun'),
    (code: 'tue', shortLabel: 'M', fullLabel: 'Mar'),
    (code: 'wed', shortLabel: 'X', fullLabel: 'Mié'),
    (code: 'thu', shortLabel: 'J', fullLabel: 'Jue'),
    (code: 'fri', shortLabel: 'V', fullLabel: 'Vie'),
    (code: 'sat', shortLabel: 'S', fullLabel: 'Sáb'),
    (code: 'sun', shortLabel: 'D', fullLabel: 'Dom'),
  ];

  static const Map<String, String> trainingWindows = {
    'morning': 'Mañana (6–10h)',
    'midday': 'Mediodía (11–14h)',
    'afternoon': 'Tarde (15–18h)',
    'evening': 'Noche (19–22h)',
    'flexible': 'Horario flexible',
  };

  static const Map<String, ({String title, String subtitle})> occupationLevels = {
    'sedentary': (
      title: 'Mayormente sentado / oficina',
      subtitle: 'Pocas horas de pie o esfuerzo físico laboral.',
    ),
    'mixed_standing': (
      title: 'Mixto / bastante de pie',
      subtitle: 'Alterno escritorio con caminatas o turnos activos.',
    ),
    'physical': (
      title: 'Trabajo físico exigente',
      subtitle: 'Cargas, movimiento constante o jornadas muy activas.',
    ),
  };

  static const Map<String, String> nutritionFocuses = {
    'balanced': 'Equilibrada / mantenimiento',
    'muscle_gain': 'Superávit para ganar músculo',
    'fat_loss': 'Déficit ligero para bajar grasa',
    'performance': 'Energía para rendimiento',
    'unspecified': 'Sin definir por ahora',
  };

  static const Map<String, ({String title, String subtitle})> experiences = {
    'beginner': (
      title: 'Principiante',
      subtitle: 'Empiezo desde cero o retomando',
    ),
    'intermediate': (
      title: 'Intermedio',
      subtitle: 'Entreno 2 a 4 veces/semana hace meses',
    ),
    'advanced': (
      title: 'Avanzado',
      subtitle: '+2 años constantes con buena técnica',
    ),
  };

  static const Map<String, ({String title, String subtitle})> locations = {
    'home': (
      title: 'En casa',
      subtitle: 'Espacio reducido, mancuernas, bandas o peso corporal.',
    ),
    'gym': (
      title: 'Gimnasio',
      subtitle: 'Acceso completo a barras, máquinas y racks.',
    ),
    'outdoors': (
      title: 'Al aire libre / Parque',
      subtitle: 'Pista, parque, barras y rutas para correr.',
    ),
    'mixed': (
      title: 'Mixto',
      subtitle: 'Combino casa, gimnasio y salidas a correr.',
    ),
  };

  static const Map<String, String> equipmentCategories = {
    'strength': 'Fuerza',
    'cardio': 'Cardio',
    'rehab': 'Movilidad y cuidado',
    'wearable': 'Reloj y seguimiento',
  };

  static const Map<String, String> severities = {
    'mild': 'Leve',
    'moderate': 'Moderada',
    'severe': 'Fuerte',
  };

  static const List<({String key, String question})> parqQuestions = [
    (
      key: 'chest_pain',
      question: '¿Sientes dolor o presión en el pecho al hacer esfuerzo físico?',
    ),
    (
      key: 'dizziness',
      question: '¿Sufres mareos frecuentes o pérdida de equilibrio al entrenar?',
    ),
    (
      key: 'heart_condition',
      question: '¿Te han diagnosticado alguna condición cardíaca o presión alta sin control?',
    ),
    (
      key: 'bone_joint_issue',
      question: '¿Tienes una lesión ósea o articular con restricción médica actual?',
    ),
    (
      key: 'medical_advice',
      question: '¿Un médico te indicó entrenar solo bajo supervisión?',
    ),
  ];

  static const Map<String, ({String label, String unit, bool lowerIsBetter})> metrics = {
    'weight_kg': (label: 'Peso corporal', unit: 'kg', lowerIsBetter: false),
    'weekly_run_km': (label: 'Distancia semanal corriendo', unit: 'km/sem', lowerIsBetter: false),
    'best_5k_seconds': (label: 'Mejor tiempo en 5K', unit: 'min', lowerIsBetter: true),
    'best_10k_seconds': (label: 'Mejor tiempo en 10K', unit: 'min', lowerIsBetter: true),
    'easy_pace_sec_km': (label: 'Ritmo cómodo al trotar', unit: 'min/km', lowerIsBetter: true),
    'resting_hr': (label: 'Pulso en reposo', unit: 'ppm', lowerIsBetter: true),
    'max_hr': (label: 'Pulso máximo', unit: 'ppm', lowerIsBetter: false),
    'squat_1rm_kg': (label: 'Sentadilla (marca máx.)', unit: 'kg', lowerIsBetter: false),
    'deadlift_1rm_kg': (label: 'Peso muerto (marca máx.)', unit: 'kg', lowerIsBetter: false),
    'bench_1rm_kg': (label: 'Press banca (marca máx.)', unit: 'kg', lowerIsBetter: false),
    'body_fat_pct': (label: 'Grasa corporal est.', unit: '%', lowerIsBetter: true),
    'vo2_max': (label: 'VO2 max estimado', unit: 'ml/kg/min', lowerIsBetter: false),
  };

  static String goalTitle(String? key) => goals[key]?.title ?? 'Por definir';
  static String experienceTitle(String? key) => experiences[key]?.title ?? 'Por definir';
  static String locationTitle(String? key) => locations[key]?.title ?? 'Por definir';
  static String raceTitle(String? key) => raceDistances[key] ?? 'Sin carrera';
  static String toneTitle(String? key) => coachingTones[key]?.title ?? 'Cercano';
  static String intensityTitle(String? key) =>
      intensityPreferences[key]?.title ?? 'Equilibrado · Progresivo';
  static String weekdayFocusLabel(String? key) =>
      weekdayFocusOptions[key] ?? 'Lo decide la IA';
  static String severityLabel(String key) => severities[key] ?? key;
  static String metricLabel(String key) => metrics[key]?.label ?? key;

  static String formatWeekdays(List<String> codes) {
    if (codes.isEmpty) return 'Sin días definidos';
    final map = {for (final w in weekdays) w.code: w.fullLabel};
    return codes.map((c) => map[c] ?? c).join(' · ');
  }

  static String formatMetricValue(String metricType, double value, String rawUnit) {
    if (metricType == 'best_5k_seconds' ||
        metricType == 'best_10k_seconds' ||
        metricType == 'easy_pace_sec_km') {
      final totalSeconds = value.round();
      final minutes = totalSeconds ~/ 60;
      final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
      final suffix = metricType == 'easy_pace_sec_km' ? '/km' : ' min';
      return '$minutes:$seconds$suffix';
    }
    final formatted = value % 1 == 0 ? value.toInt().toString() : value.toStringAsFixed(1);
    return '$formatted $rawUnit';
  }

  static String formatDateShort(DateTime date) {
    const months = [
      'ene',
      'feb',
      'mar',
      'abr',
      'may',
      'jun',
      'jul',
      'ago',
      'sep',
      'oct',
      'nov',
      'dic',
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }
}
