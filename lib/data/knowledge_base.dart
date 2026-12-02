/// Base de conocimiento del asistente (nivel 1: reglas, sin internet).
/// Claves de tema: descripcion, alimentacion, peligro, habitat, ciclo,
/// importancia, curiosidad.
const Map<String, Map<String, String>> kKnowledgeBase = {
  'Lepidoptera': {
    'descripcion':
        'Son las mariposas y las polillas. Tienen alas cubiertas de escamas diminutas y una trompa enrollada (probóscide) para beber néctar.',
    'alimentacion':
        'Las orugas comen principalmente hojas, y muchas especies dependen de una planta hospedera concreta. Los adultos beben néctar y algunos también jugos de frutas fermentadas o minerales del suelo.',
    'peligro':
        'En general son inofensivas para las personas: no pican ni muerden. Algunas orugas tienen pelos urticantes que irritan la piel, así que conviene no tocarlas.',
    'habitat':
        'Jardines, selvas, bordes de caminos y zonas con flores. Cada especie necesita su planta hospedera para que sus orugas se desarrollen.',
    'ciclo':
        'Tienen metamorfosis completa: huevo, oruga (larva), crisálida (pupa) y adulto. Las hembras ponen los huevos sobre la planta que comerán sus orugas.',
    'importancia':
        'Son polinizadores, sirven de alimento a aves y otros animales, y su presencia suele indicar un ambiente sano.',
    'curiosidad':
        'Muchas mariposas detectan sabores con las patas: pueden probar una planta con solo posarse sobre ella.',
  },
  'Coleoptera': {
    'descripcion':
        'Son los escarabajos. Tienen un par de alas duras (élitros) que protegen las alas de vuelo, y es el grupo de animales con más especies conocidas.',
    'alimentacion':
        'Es muy variada según la especie: hojas, madera en descomposición, polen, hongos, estiércol, otros insectos o materia orgánica muerta. Muchas larvas viven dentro de la madera o bajo tierra.',
    'peligro':
        'La mayoría es inofensiva. Algunos pueden morder si se les molesta y ciertas especies liberan sustancias que irritan la piel, así que es mejor no manipularlos sin necesidad.',
    'habitat':
        'Casi cualquier ambiente: suelo, hojarasca, troncos, flores, excrementos e incluso agua dulce.',
    'ciclo':
        'Tienen metamorfosis completa: huevo, larva, pupa y adulto. La larva suele vivir más tiempo que el adulto; en algunas especies se le conoce como "gallina ciega" o gusano blanco.',
    'importancia':
        'Descomponen materia orgánica, reciclan nutrientes, polinizan algunas plantas y controlan plagas (como las catarinas). Otros, en cambio, son plagas agrícolas.',
    'curiosidad':
        'Algunos escarabajos pueden cargar muchas veces su propio peso. Los machos de varios escarabajos rinoceronte tienen un cuerno que usan para pelear.',
  },
  'Hymenoptera': {
    'descripcion':
        'Incluye abejas, avispas y hormigas. Suelen tener dos pares de alas membranosas y muchas especies viven en colonias organizadas.',
    'alimentacion':
        'Las abejas comen néctar y polen. Las avispas toman néctar y muchas cazan insectos y arañas para alimentar a sus crías. Las hormigas tienen una dieta variada: azúcares, semillas y otros insectos.',
    'peligro':
        'Algunas especies pican y la picadura puede ser dolorosa o causar una reacción alérgica grave en personas sensibles. Las abejas sin aguijón, como las meliponas, no pican (pueden morder levemente). Mantén distancia de los nidos y no los molestes.',
    'habitat':
        'Hacen nidos en huecos de árboles, en el suelo, en aleros y construcciones, o viven en colmenas. Se encuentran en casi cualquier ambiente con flores o presas.',
    'ciclo':
        'Tienen metamorfosis completa. En las especies sociales, la reina pone los huevos y las obreras cuidan a las larvas dentro del nido.',
    'importancia':
        'Las abejas son de los polinizadores más importantes para cultivos y plantas silvestres, y las avispas ayudan a controlar plagas al cazar otros insectos.',
    'curiosidad':
        'Las abejas sin aguijón, como la melipona, fueron criadas por los mayas durante siglos por su miel.',
  },
  'Diptera': {
    'descripcion':
        'Son las moscas, los mosquitos y los zancudos. Solo tienen un par de alas funcionales: el segundo par se redujo a unos pequeños balancines que les ayudan a mantener el equilibrio.',
    'alimentacion':
        'Los adultos toman néctar, materia en descomposición o jugos y, en el caso de algunas hembras de mosquito, sangre. Las larvas comen materia orgánica, otros insectos o tejido vegetal.',
    'peligro':
        'Depende de la especie. Algunos mosquitos pueden transmitir enfermedades como el dengue, y ciertas moscas llevan bacterias. Las moscas de las flores (sírfidos) no pican y son inofensivas.',
    'habitat':
        'Casi cualquier lugar: flores, agua estancada, materia orgánica en descomposición y zonas húmedas.',
    'ciclo':
        'Tienen metamorfosis completa: huevo, larva (gusano), pupa y adulto. Los mosquitos desarrollan sus larvas en el agua.',
    'importancia':
        'Muchas especies polinizan (como las moscas de las flores), descomponen materia orgánica y sirven de alimento a otros animales.',
    'curiosidad':
        'Las moscas de las flores imitan los colores de las avispas para evitar a los depredadores, aunque no tienen aguijón.',
  },
  'Hemiptera': {
    'descripcion':
        'Incluye chinches, cigarras y pulgones. Tienen un aparato bucal en forma de pico para perforar y succionar.',
    'alimentacion':
        'La mayoría chupa la savia de las plantas. Algunas chinches son depredadoras y se alimentan de otros insectos, y unas pocas se alimentan de sangre.',
    'peligro':
        'La mayoría no es peligrosa para las personas. Las chinches apestosas liberan un olor desagradable al sentirse amenazadas, y algunas chinches que se alimentan de sangre (las besuconas) pueden transmitir la enfermedad de Chagas. Varias especies son plagas agrícolas.',
    'habitat':
        'Plantas, árboles, cultivos y huertos. Las cigarras pasan años bajo tierra como ninfas y salen a los árboles ya adultas.',
    'ciclo':
        'Tienen metamorfosis incompleta: huevo, ninfa (parecida al adulto, pero sin alas desarrolladas) y adulto. Las cigarras pueden pasar varios años como ninfas bajo tierra.',
    'importancia':
        'Sirven de alimento a aves y otros animales, y algunos son indicadores del estado del ambiente. Otros dañan cultivos al chupar la savia de las plantas.',
    'curiosidad':
        'Los machos de las cigarras producen su canto con órganos especiales llamados timbales.',
  },
  'Otros': {
    'descripcion':
        'Agrupa otros órdenes de insectos, como libélulas, saltamontes, grillos, mantis y cucarachas.',
    'alimentacion':
        'Es muy variada: las libélulas y las mantis cazan otros insectos, mientras que saltamontes y grillos comen sobre todo plantas.',
    'peligro':
        'En general son inofensivos. Algunos pueden morder si se les sujeta, pero rara vez representan un riesgo.',
    'habitat':
        'Pastizales, vegetación, suelo y cuerpos de agua (en el caso de las libélulas), según el grupo.',
    'ciclo':
        'Varía según el grupo. Libélulas y saltamontes tienen metamorfosis incompleta: huevo, ninfa y adulto.',
    'importancia':
        'Controlan plagas, forman parte de las cadenas alimenticias y varios son indicadores de la calidad del agua o del hábitat.',
    'curiosidad':
        'Las libélulas son cazadoras muy eficaces y sus antepasados existen desde antes de los dinosaurios.',
  },
};

/// Nombres comunes que permiten reconocer el orden aunque la pregunta
/// no venga desde la ficha de un avistamiento.
const Map<String, List<String>> kOrderAliases = {
  'Lepidoptera': ['lepidoptera', 'mariposa', 'polilla', 'oruga'],
  'Coleoptera': [
    'coleoptera', 'escarabajo', 'catarina', 'mariquita', 'gorgojo', 'cucarron'
  ],
  'Hymenoptera': [
    'hymenoptera', 'abeja', 'avispa', 'hormiga', 'abejorro', 'melipona'
  ],
  'Diptera': ['diptera', 'mosca', 'mosquito', 'zancudo'],
  'Hemiptera': ['hemiptera', 'chinche', 'cigarra', 'chicharra', 'pulgon'],
  'Otros': [
    'libelula', 'saltamontes', 'grillo', 'mantis', 'cucaracha', 'chapulin'
  ],
};

/// Cómo se nombra cada orden en las respuestas.
const Map<String, String> kOrderLabels = {
  'Lepidoptera': 'Lepidoptera (mariposas y polillas)',
  'Coleoptera': 'Coleoptera (escarabajos)',
  'Hymenoptera': 'Hymenoptera (abejas, avispas y hormigas)',
  'Diptera': 'Diptera (moscas y mosquitos)',
  'Hemiptera': 'Hemiptera (chinches y cigarras)',
  'Otros': 'otros órdenes (libélulas, saltamontes, mantis...)',
};
