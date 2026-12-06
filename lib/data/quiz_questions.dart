import 'dart:math';
import '../models/quiz_question.dart';

class QuizQuestionBank {
  static const List<QuizQuestion> calculusQuestions = [
    QuizQuestion(
      id: 'calc_1',
      subject: 'Calculus',
      topic: 'Derivatives',
      questionText: 'What is the derivative of x²?',
      options: [
        '2x',
        'x',
        'x³ / 3',
        '2',
      ],
      correctOptionIndex: 0,
      explanation: 'Using the power rule: d/dx [xⁿ] = n · xⁿ⁻¹, so d/dx [x²] = 2x.',
      difficulty: 1,
    ),
    QuizQuestion(
      id: 'calc_2',
      subject: 'Calculus',
      topic: 'Limits',
      questionText: 'What is the limit of (sin x) / x as x approaches 0?',
      options: [
        '0',
        '1',
        'Infinity',
        'Undefined',
      ],
      correctOptionIndex: 1,
      explanation: 'The fundamental trigonometric limit establishes that lim(x→0) sin(x)/x = 1.',
      difficulty: 2,
    ),
    QuizQuestion(
      id: 'calc_3',
      subject: 'Calculus',
      topic: 'Derivatives',
      questionText: 'What is the derivative of sin(x) with respect to x?',
      options: [
        '-cos(x)',
        'tan(x)',
        'cos(x)',
        'sec²(x)',
      ],
      correctOptionIndex: 2,
      explanation: 'The standard derivative of sine is cos(x).',
      difficulty: 1,
    ),
    QuizQuestion(
      id: 'calc_4',
      subject: 'Calculus',
      topic: 'Integrals',
      questionText: 'What is the indefinite integral of 1/x dx (for x > 0)?',
      options: [
        'eˣ + C',
        '-1/x² + C',
        'x + C',
        'ln|x| + C',
      ],
      correctOptionIndex: 3,
      explanation: 'The antiderivative of 1/x is the natural logarithm ln|x| + C.',
      difficulty: 2,
    ),
    QuizQuestion(
      id: 'calc_5',
      subject: 'Calculus',
      topic: 'Derivatives',
      questionText: 'What is the derivative of e^(2x)?',
      options: [
        '2e^(2x)',
        'e^(2x)',
        'e^x',
        '2e^x',
      ],
      correctOptionIndex: 0,
      explanation: 'By the chain rule: d/dx [e^(2x)] = e^(2x) · d/dx[2x] = 2e^(2x).',
      difficulty: 2,
    ),
    QuizQuestion(
      id: 'calc_6',
      subject: 'Calculus',
      topic: 'Derivatives',
      questionText: 'What is the derivative of ln(x)?',
      options: [
        'x',
        '1/x',
        'eˣ',
        '1/x²',
      ],
      correctOptionIndex: 1,
      explanation: 'The derivative of natural logarithm ln(x) for x > 0 is 1/x.',
      difficulty: 1,
    ),
    QuizQuestion(
      id: 'calc_7',
      subject: 'Calculus',
      topic: 'Integrals',
      questionText: 'What is the antiderivative of cos(x) dx?',
      options: [
        '-sin(x) + C',
        'cos(x) + C',
        'sin(x) + C',
        '-cos(x) + C',
      ],
      correctOptionIndex: 2,
      explanation: 'The antiderivative of cos(x) is sin(x) + C because d/dx[sin(x)] = cos(x).',
      difficulty: 2,
    ),
    QuizQuestion(
      id: 'calc_8',
      subject: 'Calculus',
      topic: 'Limits',
      questionText: 'What is lim(x→∞) of (3x² + 2) / (x² - 5)?',
      options: [
        '0',
        'Infinity',
        '2',
        '3',
      ],
      correctOptionIndex: 3,
      explanation: 'Divide the numerator and denominator by highest power x²: limit is 3/1 = 3.',
      difficulty: 3,
    ),
    QuizQuestion(
      id: 'calc_9',
      subject: 'Calculus',
      topic: 'Derivatives',
      questionText: 'What is the second derivative of x³?',
      options: [
        '6x',
        '3x²',
        '6',
        'x²',
      ],
      correctOptionIndex: 0,
      explanation: 'The first derivative is 3x². The second derivative is d/dx [3x²] = 6x.',
      difficulty: 3,
    ),
    QuizQuestion(
      id: 'calc_10',
      subject: 'Calculus',
      topic: 'Derivatives',
      questionText: 'If f(x) = 4x - 7, what is f\'(3)?',
      options: [
        '5',
        '4',
        '12',
        '-7',
      ],
      correctOptionIndex: 1,
      explanation: 'The derivative of any linear function mx + b is constant slope m, which is 4.',
      difficulty: 2,
    ),
    QuizQuestion(
      id: 'calc_11',
      subject: 'Calculus',
      topic: 'Derivatives',
      questionText: 'What is the derivative of a constant value \$c\$ with respect to \$x\$ (for example, \$\\frac{d}{dx}[5]\$)?',
      options: [
        '1',
        '\$c\$',
        '0',
        'Undefined',
      ],
      correctOptionIndex: 2,
      explanation: 'The derivative represents the instantaneous rate of change. A constant value never changes, so its slope and derivative are always 0.',
      difficulty: 1,
    ),
    QuizQuestion(
      id: 'calc_12',
      subject: 'Calculus',
      topic: 'Derivatives',
      questionText: 'What is the derivative of \$5x^3\$?',
      options: [
        '\$5x^2\$',
        '\$15x^3\$',
        '\$8x^2\$',
        '\$15x^2\$',
      ],
      correctOptionIndex: 3,
      explanation: 'Using the constant multiple and power rules: \$\\frac{d}{dx}[5x^3] = 5 \\cdot 3x^{3-1} = 15x^2\$.',
      difficulty: 1,
    ),
    QuizQuestion(
      id: 'calc_13',
      subject: 'Calculus',
      topic: 'Limits',
      questionText: 'What is the limit of \$f(x) = 2x + 3\$ as \$x\$ approaches 4?',
      options: [
        '11',
        '8',
        '14',
        '7',
      ],
      correctOptionIndex: 0,
      explanation: 'Polynomial functions are continuous everywhere, so the limit is evaluated by direct substitution: \$2(4) + 3 = 11\$.',
      difficulty: 1,
    ),
    QuizQuestion(
      id: 'calc_14',
      subject: 'Calculus',
      topic: 'Integrals',
      questionText: 'What is the definite integral \$\\int_0^2 2x \\, dx\$?',
      options: [
        '2',
        '4',
        '8',
        '1',
      ],
      correctOptionIndex: 1,
      explanation: 'The antiderivative of \$2x\$ is \$x^2\$. Evaluating from 0 to 2 gives \$[x^2]_0^2 = 2^2 - 0^2 = 4\$.',
      difficulty: 1,
    ),
    QuizQuestion(
      id: 'calc_15',
      subject: 'Calculus',
      topic: 'Derivatives',
      questionText: 'What is the derivative of \$\\cos(x)\$ with respect to \$x\$?',
      options: [
        '\$\\sin(x)\$',
        '\$-\\cos(x)\$',
        '\$-\\sin(x)\$',
        '\$\\tan(x)\$',
      ],
      correctOptionIndex: 2,
      explanation: 'The derivative of cosine is negative sine: \$\\frac{d}{dx}[\\cos(x)] = -\\sin(x)\$.',
      difficulty: 1,
    ),
    QuizQuestion(
      id: 'calc_16',
      subject: 'Calculus',
      topic: 'Integrals',
      questionText: 'What is the indefinite integral \$\\int x^3 \\, dx\$?',
      options: [
        '\$3x^2 + C\$',
        '\$\\frac{x^3}{3} + C\$',
        '\$4x^4 + C\$',
        '\$\\frac{x^4}{4} + C\$',
      ],
      correctOptionIndex: 3,
      explanation: 'By the reverse power rule: \$\\int x^n \\, dx = \\frac{x^{n+1}}{n+1} + C\$. For \$n=3\$, this gives \$\\frac{x^4}{4} + C\$.',
      difficulty: 1,
    ),
    QuizQuestion(
      id: 'calc_17',
      subject: 'Calculus',
      topic: 'Derivatives',
      questionText: 'According to the product rule, what is \$\\frac{d}{dx}[u(x) \\cdot v(x)]\$?',
      options: [
        '\$u\'(x)v(x) + u(x)v\'(x)\$',
        '\$u\'(x)v\'(x)\$',
        '\$u\'(x)v(x) - u(x)v\'(x)\$',
        '\$\\frac{u\'(x)}{v\'(x)}\$',
      ],
      correctOptionIndex: 0,
      explanation: 'The product rule states that the derivative of a product is the derivative of the first times the second plus the first times the derivative of the second.',
      difficulty: 2,
    ),
    QuizQuestion(
      id: 'calc_18',
      subject: 'Calculus',
      topic: 'Derivatives',
      questionText: 'What is the derivative of \$\\tan(x)\$ with respect to \$x\$?',
      options: [
        '\$\\csc^2(x)\$',
        '\$\\sec^2(x)\$',
        '\$\\sec(x)\\tan(x)\$',
        '\$\\cot(x)\$',
      ],
      correctOptionIndex: 1,
      explanation: '\$\\frac{d}{dx}[\\tan(x)] = \\frac{d}{dx}\\left[\\frac{\\sin(x)}{\\cos(x)}\\right] = \\frac{\\cos^2(x) + \\sin^2(x)}{\\cos^2(x)} = \\frac{1}{\\cos^2(x)} = \\sec^2(x)\$.',
      difficulty: 2,
    ),
    QuizQuestion(
      id: 'calc_19',
      subject: 'Calculus',
      topic: 'Limits',
      questionText: 'What is \$\\lim_{x \\to 2} \\frac{x^2 - 4}{x - 2}\$?',
      options: [
        '0',
        '2',
        '4',
        'Undefined',
      ],
      correctOptionIndex: 2,
      explanation: 'Factoring the numerator gives \$(x - 2)(x + 2)\$. Canceling \$(x - 2)\$ for \$x \\neq 2\$ leaves \$\\lim_{x \\to 2} (x + 2) = 4\$.',
      difficulty: 2,
    ),
    QuizQuestion(
      id: 'calc_20',
      subject: 'Calculus',
      topic: 'Integrals',
      questionText: 'What is the indefinite integral \$\\int e^{3x} \\, dx\$?',
      options: [
        '\$3e^{3x} + C\$',
        '\$e^{3x} + C\$',
        '\$\\frac{1}{3}e^x + C\$',
        '\$\\frac{1}{3}e^{3x} + C\$',
      ],
      correctOptionIndex: 3,
      explanation: 'Using substitution with \$u = 3x\$ and \$du = 3\\,dx\$, \$\\int e^{3x} \\, dx = \\frac{1}{3}\\int e^u \\, du = \\frac{1}{3}e^{3x} + C\$.',
      difficulty: 2,
    ),
    QuizQuestion(
      id: 'calc_21',
      subject: 'Calculus',
      topic: 'Derivatives',
      questionText: 'What is the slope of the tangent line to \$y = x^2 - 3x\$ at the point where \$x = 4\$?',
      options: [
        '5',
        '4',
        '8',
        '1',
      ],
      correctOptionIndex: 0,
      explanation: 'The slope is given by the derivative \$y\' = 2x - 3\$. At \$x = 4\$, \$y\'(4) = 2(4) - 3 = 5\$.',
      difficulty: 2,
    ),
    QuizQuestion(
      id: 'calc_22',
      subject: 'Calculus',
      topic: 'Optimization',
      questionText: 'At what value of \$x\$ does the curve \$f(x) = x^2 - 6x + 5\$ reach its local minimum?',
      options: [
        '\$x = 6\$',
        '\$x = 3\$',
        '\$x = 0\$',
        '\$x = -3\$',
      ],
      correctOptionIndex: 1,
      explanation: 'Critical points occur where \$f\'(x) = 0\$. \$f\'(x) = 2x - 6 = 0 \\implies x = 3\$. Since \$f\'\'(3) = 2 > 0\$, this is a local minimum.',
      difficulty: 2,
    ),
    QuizQuestion(
      id: 'calc_23',
      subject: 'Calculus',
      topic: 'Integrals',
      questionText: 'What technique is typically used to integrate \$\\int x \\cos(x) \\, dx\$?',
      options: [
        'Partial fraction decomposition',
        'Trigonometric substitution with \$x = \\tan(\\theta)\$',
        'Integration by parts (\$\\int u\\,dv = uv - \\int v\\,du\$)',
        'Direct power rule',
      ],
      correctOptionIndex: 2,
      explanation: 'Integration by parts applies to products of algebraic and trigonometric functions. Setting \$u = x\$ and \$dv = \\cos(x)\\,dx\$ yields \$x\\sin(x) + \\cos(x) + C\$.',
      difficulty: 3,
    ),
    QuizQuestion(
      id: 'calc_24',
      subject: 'Calculus',
      topic: 'Limits',
      questionText: 'When applying L\'Hôpital\'s Rule to an indeterminate limit of form \$\\frac{0}{0}\$ or \$\\frac{\\infty}{\\infty}\$, what does \$\\lim_{x \\to c} \\frac{f(x)}{g(x)}\$ equal?',
      options: [
        '\$\\lim_{x \\to c} \\frac{f\'(x)g(x) - f(x)g\'(x)}{g(x)^2}\$',
        '\$\\frac{\\lim f\'(x)}{\\lim g(x)}\$',
        '\$\\lim_{x \\to c} (f\'(x) - g\'(x))\$',
        '\$\\lim_{x \\to c} \\frac{f\'(x)}{g\'(x)}\$',
      ],
      correctOptionIndex: 3,
      explanation: 'L\'Hôpital\'s Rule states that under suitable differentiability conditions, \$\\lim \\frac{f(x)}{g(x)} = \\lim \\frac{f\'(x)}{g\'(x)}\$.',
      difficulty: 3,
    ),
    QuizQuestion(
      id: 'calc_25',
      subject: 'Calculus',
      topic: 'Series',
      questionText: 'What is the Maclaurin series expansion for \$e^x\$?',
      options: [
        '\$\\sum_{n=0}^{\\infty} \\frac{x^n}{n!} = 1 + x + \\frac{x^2}{2!} + \\frac{x^3}{3!} + \\dots\$',
        '\$\\sum_{n=1}^{\\infty} \\frac{(-1)^n x^n}{n}\$',
        '\$\\sum_{n=0}^{\\infty} x^n = 1 + x + x^2 + x^3 + \\dots\$',
        '\$\\sum_{n=0}^{\\infty} \\frac{(-1)^n x^{2n+1}}{(2n+1)!}\$',
      ],
      correctOptionIndex: 0,
      explanation: 'Since all derivatives of \$e^x\$ evaluated at 0 are 1, Taylor\'s formula yields \$\\sum_{n=0}^{\\infty} \\frac{f^{(n)}(0)}{n!}x^n = \\sum_{n=0}^{\\infty} \\frac{x^n}{n!}\$.',
      difficulty: 3,
    ),
  ];

  static const List<QuizQuestion> biologyQuestions = [
    QuizQuestion(
      id: 'bio_1',
      subject: 'Biology',
      topic: 'Cell Structure',
      questionText: 'Which organelle is known as the powerhouse of the cell?',
      options: [
        'Mitochondria',
        'Nucleus',
        'Ribosome',
        'Golgi apparatus',
      ],
      correctOptionIndex: 0,
      explanation: 'Mitochondria generate most of the chemical energy (ATP) needed by the cell.',
      difficulty: 1,
    ),
    QuizQuestion(
      id: 'bio_2',
      subject: 'Biology',
      topic: 'Genetics',
      questionText: 'What molecule carries genetic instructions in all living organisms?',
      options: [
        'RNA',
        'DNA',
        'Hemoglobin',
        'Lipid',
      ],
      correctOptionIndex: 1,
      explanation: 'Deoxyribonucleic acid (DNA) stores hereditary blueprints across generations.',
      difficulty: 1,
    ),
    QuizQuestion(
      id: 'bio_3',
      subject: 'Biology',
      topic: 'Photosynthesis',
      questionText: 'Which process do plants use to convert sunlight into chemical energy?',
      options: [
        'Fermentation',
        'Cellular respiration',
        'Photosynthesis',
        'Transpiration',
      ],
      correctOptionIndex: 2,
      explanation: 'Photosynthesis converts sunlight, water, and CO₂ into glucose and oxygen.',
      difficulty: 1,
    ),
    QuizQuestion(
      id: 'bio_4',
      subject: 'Biology',
      topic: 'Physiology',
      questionText: 'What is the primary function of red blood cells in humans?',
      options: [
        'Fight infections',
        'Clot blood',
        'Digest nutrients',
        'Transport oxygen',
      ],
      correctOptionIndex: 3,
      explanation: 'Red blood cells contain hemoglobin that binds and transports oxygen.',
      difficulty: 1,
    ),
    QuizQuestion(
      id: 'bio_5',
      subject: 'Biology',
      topic: 'Genetics',
      questionText: 'What type of cell division produces four non-identical gametes?',
      options: [
        'Meiosis',
        'Mitosis',
        'Binary fission',
        'Budding',
      ],
      correctOptionIndex: 0,
      explanation: 'Meiosis halves the chromosome count to yield four genetically unique haploid cells.',
      difficulty: 2,
    ),
    QuizQuestion(
      id: 'bio_6',
      subject: 'Biology',
      topic: 'Cell Structure',
      questionText: 'Which structure selectively regulates what enters and exits animal cells?',
      options: [
        'Cell wall',
        'Cell membrane',
        'Vacuole',
        'Chloroplast',
      ],
      correctOptionIndex: 1,
      explanation: 'The phospholipid bilayer of the cell membrane controls cellular permeability.',
      difficulty: 2,
    ),
    QuizQuestion(
      id: 'bio_7',
      subject: 'Biology',
      topic: 'Physiology',
      questionText: 'What is the basic functional unit of the human nervous system?',
      options: [
        'Nephron',
        'Synapse',
        'Neuron',
        'Axon',
      ],
      correctOptionIndex: 2,
      explanation: 'Neurons conduct electrical impulses to coordinate sensory and motor activities.',
      difficulty: 2,
    ),
    QuizQuestion(
      id: 'bio_8',
      subject: 'Biology',
      topic: 'Photosynthesis',
      questionText: 'What green pigment absorbs light during photosynthesis?',
      options: [
        'Carotenoid',
        'Anthocyanin',
        'Melanin',
        'Chlorophyll',
      ],
      correctOptionIndex: 3,
      explanation: 'Chlorophyll inside thylakoid membranes absorbs blue and red light energy.',
      difficulty: 1,
    ),
    QuizQuestion(
      id: 'bio_9',
      subject: 'Biology',
      topic: 'Physiology',
      questionText: 'Which blood type is considered the universal red blood cell donor?',
      options: [
        'O negative',
        'AB positive',
        'A positive',
        'O positive',
      ],
      correctOptionIndex: 0,
      explanation: 'O negative blood lacks A, B, and Rh antigens, minimizing transfusion reactions.',
      difficulty: 3,
    ),
    QuizQuestion(
      id: 'bio_10',
      subject: 'Biology',
      topic: 'Physiology',
      questionText: 'What term describes the maintenance of a stable internal environment?',
      options: [
        'Metabolism',
        'Homeostasis',
        'Osmosis',
        'Symbiosis',
      ],
      correctOptionIndex: 1,
      explanation: 'Homeostasis regulates biological conditions like temperature and glucose balance.',
      difficulty: 3,
    ),
    QuizQuestion(
      id: 'bio_11',
      subject: 'Biology',
      topic: 'Ecology',
      questionText: 'What term describes organisms that produce their own food from sunlight or inorganic substances?',
      options: [
        'Heterotrophs',
        'Decomposers',
        'Autotrophs',
        'Herbivores',
      ],
      correctOptionIndex: 2,
      explanation: 'Autotrophs (such as green plants and algae) synthesize organic compounds from simple inorganic raw materials.',
      difficulty: 1,
    ),
    QuizQuestion(
      id: 'bio_12',
      subject: 'Biology',
      topic: 'Cell Structure',
      questionText: 'Which cellular structure is responsible for protein synthesis?',
      options: [
        'Lysosome',
        'Centrosome',
        'Vacuole',
        'Ribosome',
      ],
      correctOptionIndex: 3,
      explanation: 'Ribosomes translate messenger RNA (mRNA) sequences into amino acid chains to form proteins.',
      difficulty: 1,
    ),
    QuizQuestion(
      id: 'bio_13',
      subject: 'Biology',
      topic: 'Genetics',
      questionText: 'In DNA base pairing, which nitrogenous base always pairs with Adenine (A)?',
      options: [
        'Thymine (T)',
        'Cytosine (C)',
        'Guanine (G)',
        'Uracil (U)',
      ],
      correctOptionIndex: 0,
      explanation: 'According to Chargaff\'s rules of DNA base pairing, Adenine pairs with Thymine (via two hydrogen bonds), and Guanine pairs with Cytosine.',
      difficulty: 1,
    ),
    QuizQuestion(
      id: 'bio_14',
      subject: 'Biology',
      topic: 'Physiology',
      questionText: 'Which human organ produces insulin to regulate blood sugar levels?',
      options: [
        'Liver',
        'Pancreas',
        'Kidney',
        'Gallbladder',
      ],
      correctOptionIndex: 1,
      explanation: 'The beta cells of the islets of Langerhans in the pancreas secrete insulin in response to elevated blood glucose.',
      difficulty: 1,
    ),
    QuizQuestion(
      id: 'bio_15',
      subject: 'Biology',
      topic: 'Cell Structure',
      questionText: 'Which organelle contains digestive enzymes that break down cellular waste and foreign invaders?',
      options: [
        'Endoplasmic reticulum',
        'Nucleolus',
        'Lysosome',
        'Peroxisome',
      ],
      correctOptionIndex: 2,
      explanation: 'Lysosomes act as the digestive/waste-disposal system of the cell using hydrolytic enzymes.',
      difficulty: 1,
    ),
    QuizQuestion(
      id: 'bio_16',
      subject: 'Biology',
      topic: 'Photosynthesis',
      questionText: 'What gas do plants absorb from the atmosphere for use in photosynthesis?',
      options: [
        'Oxygen (\$O_2\$)',
        'Nitrogen (\$N_2\$)',
        'Methane (\$CH_4\$)',
        'Carbon dioxide (\$CO_2\$)',
      ],
      correctOptionIndex: 3,
      explanation: 'Plants take in carbon dioxide through their stomata to provide the carbon backbone for glucose synthesis in the Calvin cycle.',
      difficulty: 1,
    ),
    QuizQuestion(
      id: 'bio_17',
      subject: 'Biology',
      topic: 'Genetics',
      questionText: 'If two heterozygous pea plants (\$Bb\$) are crossed, what is the expected phenotypic ratio of dominant to recessive traits?',
      options: [
        '3:1',
        '1:2:1',
        '1:1',
        '9:3:3:1',
      ],
      correctOptionIndex: 0,
      explanation: 'A monohybrid cross (\$Bb \\times Bb\$) produces genotypes \$1\\,BB : 2\\,Bb : 1\\,bb\$. Since \$BB\$ and \$Bb\$ exhibit the dominant phenotype, the phenotypic ratio is 3 dominant : 1 recessive.',
      difficulty: 2,
    ),
    QuizQuestion(
      id: 'bio_18',
      subject: 'Biology',
      topic: 'Cell Respiration',
      questionText: 'Where does glycolysis take place within a eukaryotic cell?',
      options: [
        'Mitochondrial matrix',
        'Cytoplasm (Cytosol)',
        'Inner mitochondrial membrane',
        'Nucleus',
      ],
      correctOptionIndex: 1,
      explanation: 'Glycolysis occurs in the cytosol/cytoplasm without requiring oxygen, splitting glucose into two pyruvate molecules.',
      difficulty: 2,
    ),
    QuizQuestion(
      id: 'bio_19',
      subject: 'Biology',
      topic: 'Physiology',
      questionText: 'In the human circulatory system, which blood vessels carry oxygenated blood from the lungs back to the left atrium of the heart?',
      options: [
        'Pulmonary arteries',
        'Superior vena cava',
        'Pulmonary veins',
        'Aorta',
      ],
      correctOptionIndex: 2,
      explanation: 'Although most veins carry deoxygenated blood, the pulmonary veins carry freshly oxygenated blood from the pulmonary capillaries to the left atrium.',
      difficulty: 2,
    ),
    QuizQuestion(
      id: 'bio_20',
      subject: 'Biology',
      topic: 'Ecology',
      questionText: 'In an ecological energy pyramid, approximately what percentage of energy is transferred from one trophic level to the next?',
      options: [
        '50%',
        '1%',
        '25%',
        '10%',
      ],
      correctOptionIndex: 3,
      explanation: 'Lindeman\'s 10% law states that only about 10% of chemical energy is transferred up each trophic level; the rest is lost primarily as heat and metabolic work.',
      difficulty: 2,
    ),
    QuizQuestion(
      id: 'bio_21',
      subject: 'Biology',
      topic: 'Evolution',
      questionText: 'What evolutionary term describes anatomical structures that share a common ancestral origin but have different functions (e.g. human arm and bat wing)?',
      options: [
        'Homologous structures',
        'Analogous structures',
        'Vestigial structures',
        'Convergent structures',
      ],
      correctOptionIndex: 0,
      explanation: 'Homologous structures reflect divergent evolution from a common ancestor, while analogous structures perform similar functions without shared ancestry.',
      difficulty: 2,
    ),
    QuizQuestion(
      id: 'bio_22',
      subject: 'Biology',
      topic: 'Molecular Biology',
      questionText: 'During transcription in protein synthesis, what replaces Thymine when mRNA is synthesized from a DNA template?',
      options: [
        'Cytosine (C)',
        'Uracil (U)',
        'Guanine (G)',
        'Adenine (A)',
      ],
      correctOptionIndex: 1,
      explanation: 'RNA molecules contain the pyrimidine Uracil (U) instead of Thymine (T) to pair with Adenine.',
      difficulty: 2,
    ),
    QuizQuestion(
      id: 'bio_23',
      subject: 'Biology',
      topic: 'Cell Respiration',
      questionText: 'In aerobic cellular respiration, which stage produces the largest amount of ATP via oxidative phosphorylation?',
      options: [
        'Krebs cycle (Citric acid cycle)',
        'Glycolysis',
        'Electron transport chain & chemiosmosis',
        'Pyruvate oxidation',
      ],
      correctOptionIndex: 2,
      explanation: 'The electron transport chain and ATP synthase generate roughly 26 to 28 ATP per glucose through a proton gradient, far exceeding the 2 ATP from glycolysis and 2 ATP from the Krebs cycle.',
      difficulty: 3,
    ),
    QuizQuestion(
      id: 'bio_24',
      subject: 'Biology',
      topic: 'Molecular Biology',
      questionText: 'What is the primary role of DNA Ligase during DNA replication?',
      options: [
        'Unwinding the double helix at the replication fork',
        'Synthesizing short RNA primers',
        'Proofreading nucleotide mismatches',
        'Joining Okazaki fragments on the lagging strand',
      ],
      correctOptionIndex: 3,
      explanation: 'DNA ligase catalyzes the formation of phosphodiester bonds, sealing nicks and joining discontinuous Okazaki fragments on the lagging strand.',
      difficulty: 3,
    ),
    QuizQuestion(
      id: 'bio_25',
      subject: 'Biology',
      topic: 'Genetics',
      questionText: 'The Hardy-Weinberg equilibrium equation \$p^2 + 2pq + q^2 = 1\$ models allele and genotype frequencies under which condition?',
      options: [
        'No mutation, random mating, no gene flow, large population, and no natural selection',
        'High mutation rate and strong sexual selection',
        'Small isolated population with genetic drift',
        'Directional natural selection favoring heterozygotes',
      ],
      correctOptionIndex: 0,
      explanation: 'Hardy-Weinberg equilibrium requires five ideal conditions: no natural selection, no mutation, no migration (gene flow), extremely large population size (no genetic drift), and random mating.',
      difficulty: 3,
    ),
  ];

  static const List<QuizQuestion> historyQuestions = [
    QuizQuestion(
      id: 'hist_1',
      subject: 'History',
      topic: 'World War I',
      questionText: 'What event sparked the outbreak of World War I in 1914?',
      options: [
        'Assassination of Archduke Franz Ferdinand',
        'Invasion of Poland',
        'Sinking of the Lusitania',
        'Treaty of Versailles',
      ],
      correctOptionIndex: 0,
      explanation: 'Archduke Franz Ferdinand of Austria was assassinated in Sarajevo on June 28, 1914.',
      difficulty: 1,
    ),
    QuizQuestion(
      id: 'hist_2',
      subject: 'History',
      topic: 'American Revolution',
      questionText: 'In which year was the United States Declaration of Independence adopted?',
      options: [
        '1789',
        '1776',
        '1812',
        '1765',
      ],
      correctOptionIndex: 1,
      explanation: 'The Declaration of Independence was ratified on July 4, 1776 in Philadelphia.',
      difficulty: 1,
    ),
    QuizQuestion(
      id: 'hist_3',
      subject: 'History',
      topic: 'Ancient Civilizations',
      questionText: 'Which civilization built the pyramids of Giza?',
      options: [
        'Mesopotamians',
        'Romans',
        'Ancient Egyptians',
        'Ancient Greeks',
      ],
      correctOptionIndex: 2,
      explanation: 'The Giza pyramid complex was constructed during Egypt\'s Old Kingdom period.',
      difficulty: 1,
    ),
    QuizQuestion(
      id: 'hist_4',
      subject: 'History',
      topic: 'Cold War',
      questionText: 'What wall fell in 1989, symbolizing the end of the Cold War division in Europe?',
      options: [
        'Great Wall',
        'Hadrian\'s Wall',
        'Western Wall',
        'Berlin Wall',
      ],
      correctOptionIndex: 3,
      explanation: 'The dismantling of the Berlin Wall in November 1989 signaled the collapse of Soviet European control.',
      difficulty: 1,
    ),
    QuizQuestion(
      id: 'hist_5',
      subject: 'History',
      topic: 'American Revolution',
      questionText: 'Who was the principal author of the Declaration of Independence?',
      options: [
        'Thomas Jefferson',
        'George Washington',
        'Benjamin Franklin',
        'John Adams',
      ],
      correctOptionIndex: 0,
      explanation: 'Thomas Jefferson drafted the Declaration in the Second Continental Congress.',
      difficulty: 2,
    ),
    QuizQuestion(
      id: 'hist_6',
      subject: 'History',
      topic: 'World War II',
      questionText: 'Which invasion triggered the beginning of World War II in Europe in September 1939?',
      options: [
        'Invasion of France',
        'German invasion of Poland',
        'Battle of Britain',
        'Attack on Pearl Harbor',
      ],
      correctOptionIndex: 1,
      explanation: 'Germany invaded Poland on September 1, 1939, prompting Britain and France to declare war.',
      difficulty: 2,
    ),
    QuizQuestion(
      id: 'hist_7',
      subject: 'History',
      topic: 'Ancient Civilizations',
      questionText: 'Who became the first official Emperor of Rome?',
      options: [
        'Julius Caesar',
        'Nero',
        'Augustus',
        'Marcus Aurelius',
      ],
      correctOptionIndex: 2,
      explanation: 'Augustus (Octavian) became Rome\'s first emperor in 27 BCE following the fall of the Republic.',
      difficulty: 2,
    ),
    QuizQuestion(
      id: 'hist_8',
      subject: 'History',
      topic: 'Colonial Era',
      questionText: 'What was the widespread transfer of plants, animals, and cultures after 1492 called?',
      options: [
        'Silk Road',
        'Triangular Trade',
        'Industrial Revolution',
        'Columbian Exchange',
      ],
      correctOptionIndex: 3,
      explanation: 'The Columbian Exchange connected the Americas and Afro-Eurasia after 1492.',
      difficulty: 3,
    ),
    QuizQuestion(
      id: 'hist_9',
      subject: 'History',
      topic: 'Renaissance',
      questionText: 'Which European cultural movement marked a rebirth of classical learning and art?',
      options: [
        'The Renaissance',
        'The Dark Ages',
        'The Enlightenment',
        'The Middle Ages',
      ],
      correctOptionIndex: 0,
      explanation: 'The Renaissance began in 14th-century Italy, reviving classical philosophy and arts.',
      difficulty: 2,
    ),
    QuizQuestion(
      id: 'hist_10',
      subject: 'History',
      topic: 'Medieval History',
      questionText: 'In what year was the Magna Carta signed by King John in England?',
      options: [
        '1066',
        '1215',
        '1492',
        '1776',
      ],
      correctOptionIndex: 1,
      explanation: 'The Magna Carta was signed in June 1215 at Runnymede, bounding the monarch to the rule of law.',
      difficulty: 3,
    ),
    QuizQuestion(
      id: 'hist_11',
      subject: 'History',
      topic: 'Ancient Civilizations',
      questionText: 'Which ancient river system was fundamental to the development of early Mesopotamian civilization?',
      options: [
        'Nile',
        'Indus and Ganges',
        'Tigris and Euphrates',
        'Yellow River',
      ],
      correctOptionIndex: 2,
      explanation: 'Mesopotamia (meaning "land between rivers") flourished in the fertile valley between the Tigris and Euphrates rivers in modern-day Iraq and Syria.',
      difficulty: 1,
    ),
    QuizQuestion(
      id: 'hist_12',
      subject: 'History',
      topic: 'World War II',
      questionText: 'What surprise military strike brought the United States into World War II in December 1941?',
      options: [
        'Battle of Midway',
        'Sinking of the Bismarck',
        'Invasion of Normandy',
        'Attack on Pearl Harbor',
      ],
      correctOptionIndex: 3,
      explanation: 'The Imperial Japanese Navy attacked the US naval base at Pearl Harbor, Hawaii on December 7, 1941, leading the US to declare war the following day.',
      difficulty: 1,
    ),
    QuizQuestion(
      id: 'hist_13',
      subject: 'History',
      topic: 'Renaissance',
      questionText: 'Who painted the iconic portrait known as the Mona Lisa?',
      options: [
        'Leonardo da Vinci',
        'Michelangelo',
        'Raphael',
        'Donatello',
      ],
      correctOptionIndex: 0,
      explanation: 'Italian Renaissance polymath Leonardo da Vinci painted the Mona Lisa in the early 16th century.',
      difficulty: 1,
    ),
    QuizQuestion(
      id: 'hist_14',
      subject: 'History',
      topic: 'American Revolution',
      questionText: 'Who was unanimously elected as the first President of the United States under the US Constitution?',
      options: [
        'John Adams',
        'George Washington',
        'Thomas Jefferson',
        'Alexander Hamilton',
      ],
      correctOptionIndex: 1,
      explanation: 'George Washington served as the commander-in-chief of the Continental Army and was inaugurated as the first US President in 1789.',
      difficulty: 1,
    ),
    QuizQuestion(
      id: 'hist_15',
      subject: 'History',
      topic: 'World War I',
      questionText: 'What international peace organization was established following World War I to prevent future global conflict?',
      options: [
        'United Nations',
        'North Atlantic Treaty Organization (NATO)',
        'League of Nations',
        'Warsaw Pact',
      ],
      correctOptionIndex: 2,
      explanation: 'Championed in Woodrow Wilson\'s Fourteen Points, the League of Nations was founded in 1920 by the Treaty of Versailles.',
      difficulty: 1,
    ),
    QuizQuestion(
      id: 'hist_16',
      subject: 'History',
      topic: 'Ancient Civilizations',
      questionText: 'Which Greek city-state was famous for its democratic governance and philosophical schools?',
      options: [
        'Sparta',
        'Corinth',
        'Thebes',
        'Athens',
      ],
      correctOptionIndex: 3,
      explanation: 'Classical Athens is celebrated as the birthplace of direct democracy and the home of Socrates, Plato, and Aristotle.',
      difficulty: 1,
    ),
    QuizQuestion(
      id: 'hist_17',
      subject: 'History',
      topic: 'French Revolution',
      questionText: 'In what year did French revolutionaries storm the Bastille fortress, marking a key milestone of the French Revolution?',
      options: [
        '1789',
        '1776',
        '1799',
        '1804',
      ],
      correctOptionIndex: 0,
      explanation: 'The Storming of the Bastille occurred on July 14, 1789, symbolizing the popular rebellion against royal despotism in France.',
      difficulty: 2,
    ),
    QuizQuestion(
      id: 'hist_18',
      subject: 'History',
      topic: 'Cold War',
      questionText: 'Which 1962 confrontation between the US and the USSR brought the world to the brink of nuclear war?',
      options: [
        'Berlin Airlift',
        'Cuban Missile Crisis',
        'Suez Crisis',
        'Korean Armistice',
      ],
      correctOptionIndex: 1,
      explanation: 'The 13-day Cuban Missile Crisis in October 1962 followed the discovery of Soviet ballistic nuclear missiles deployed in Cuba.',
      difficulty: 2,
    ),
    QuizQuestion(
      id: 'hist_19',
      subject: 'History',
      topic: 'Medieval History',
      questionText: 'What devastating pandemic swept through Europe between 1347 and 1351, wiping out an estimated one-third to one-half of the population?',
      options: [
        'The Spanish Flu',
        'The Justinian Plague',
        'The Black Death (Bubonic Plague)',
        'The Antonine Plague',
      ],
      correctOptionIndex: 2,
      explanation: 'The Black Death, caused by the bacterium *Yersinia pestis*, dramatically transformed European demographics, economics, and feudal structures.',
      difficulty: 2,
    ),
    QuizQuestion(
      id: 'hist_20',
      subject: 'History',
      topic: 'World War II',
      questionText: 'What was the code name for the Allied amphibious invasion of Normandy on June 6, 1944 (D-Day)?',
      options: [
        'Operation Barbarossa',
        'Operation Market Garden',
        'Operation Torch',
        'Operation Overlord',
      ],
      correctOptionIndex: 3,
      explanation: 'Operation Overlord was the Western Allied offensive that opened a major western front and liberated Western Europe from Nazi occupation.',
      difficulty: 2,
    ),
    QuizQuestion(
      id: 'hist_21',
      subject: 'History',
      topic: 'Industrial Revolution',
      questionText: 'In which country did the Industrial Revolution originate in the mid-18th century?',
      options: [
        'Great Britain',
        'Germany',
        'United States',
        'France',
      ],
      correctOptionIndex: 0,
      explanation: 'Abundant coal, iron ore, naval trade power, and innovations in steam and textiles made Great Britain the cradle of the Industrial Revolution.',
      difficulty: 2,
    ),
    QuizQuestion(
      id: 'hist_22',
      subject: 'History',
      topic: 'Ancient Civilizations',
      questionText: 'Which Macedonian king conquered the Persian Empire and established an empire stretching from Greece to northwestern India?',
      options: [
        'Philip II',
        'Alexander the Great',
        'Darius III',
        'Cyrus the Great',
      ],
      correctOptionIndex: 1,
      explanation: 'Alexander III of Macedon (Alexander the Great) created one of history\'s largest empires before dying in Babylon in 323 BCE.',
      difficulty: 2,
    ),
    QuizQuestion(
      id: 'hist_23',
      subject: 'History',
      topic: 'World War I',
      questionText: 'What peace treaty concluded World War I with Germany and imposed strict reparations and the "War Guilt" clause?',
      options: [
        'Treaty of Brest-Litovsk',
        'Treaty of Saint-Germain',
        'Treaty of Versailles',
        'Congress of Vienna',
      ],
      correctOptionIndex: 2,
      explanation: 'Signed in June 1919, the Treaty of Versailles forced Germany under Article 231 to accept sole responsibility for starting the war and pay substantial reparations.',
      difficulty: 3,
    ),
    QuizQuestion(
      id: 'hist_24',
      subject: 'History',
      topic: 'Cold War',
      questionText: 'Which Soviet leader introduced the dual reform policies of *Glasnost* (openness) and *Perestroika* (restructuring) in the 1980s?',
      options: [
        'Nikita Khrushchev',
        'Leonid Brezhnev',
        'Boris Yeltsin',
        'Mikhail Gorbachev',
      ],
      correctOptionIndex: 3,
      explanation: 'Mikhail Gorbachev implemented Glasnost and Perestroika in an effort to modernize the Soviet economic and political system, unintentionally hastening the USSR\'s dissolution.',
      difficulty: 3,
    ),
    QuizQuestion(
      id: 'hist_25',
      subject: 'History',
      topic: 'Medieval History',
      questionText: 'The fall of which imperial capital to the Ottoman Turks under Sultan Mehmed II in 1453 marked the end of the Byzantine Empire?',
      options: [
        'Constantinople',
        'Alexandria',
        'Antioch',
        'Ravenna',
      ],
      correctOptionIndex: 0,
      explanation: 'The Ottoman conquest of Constantinople in May 1453 ended more than a thousand years of the Eastern Roman (Byzantine) Empire and redirected European trade routes.',
      difficulty: 3,
    ),
  ];

  static const List<QuizQuestion> physicsQuestions = [
    QuizQuestion(
      id: 'phys_1',
      subject: 'Physics',
      topic: 'Mechanics',
      questionText: 'What is Newton\'s First Law of Motion commonly referred to as?',
      options: [
        'Law of Inertia',
        'Law of Action and Reaction',
        'Law of Acceleration',
        'Law of Universal Gravitation',
      ],
      correctOptionIndex: 0,
      explanation: 'The Law of Inertia states that an object maintains its velocity unless an external force acts on it.',
      difficulty: 1,
    ),
    QuizQuestion(
      id: 'phys_2',
      subject: 'Physics',
      topic: 'Electromagnetism',
      questionText: 'What is the standard SI unit of electrical resistance?',
      options: [
        'Volt (V)',
        'Ohm (Ω)',
        'Ampere (A)',
        'Watt (W)',
      ],
      correctOptionIndex: 1,
      explanation: 'Electrical resistance is quantified in Ohms (Ω) following Ohm\'s law V = IR.',
      difficulty: 2,
    ),
    QuizQuestion(
      id: 'phys_3',
      subject: 'Physics',
      topic: 'Mechanics',
      questionText: 'What is the standard acceleration due to gravity near Earth\'s surface?',
      options: [
        '8.9 m/s²',
        '10.8 m/s²',
        '9.8 m/s²',
        '6.7 m/s²',
      ],
      correctOptionIndex: 2,
      explanation: 'Standard gravitational acceleration on Earth is approximately 9.8 m/s².',
      difficulty: 1,
    ),
    QuizQuestion(
      id: 'phys_4',
      subject: 'Physics',
      topic: 'Fluids',
      questionText: 'Which principle states that buoyant force equals the weight of displaced fluid?',
      options: [
        'Bernoulli\'s Principle',
        'Pascal\'s Law',
        'Hooke\'s Law',
        'Archimedes\' Principle',
      ],
      correctOptionIndex: 3,
      explanation: 'Archimedes\' Principle governs buoyancy for submerged and floating bodies.',
      difficulty: 2,
    ),
    QuizQuestion(
      id: 'phys_5',
      subject: 'Physics',
      topic: 'Optics & Waves',
      questionText: 'What is the speed of light in a vacuum approximately?',
      options: [
        '3.0 × 10⁸ m/s',
        '3.0 × 10⁶ m/s',
        '1.5 × 10⁸ m/s',
        '3.0 × 10¹⁰ m/s',
      ],
      correctOptionIndex: 0,
      explanation: 'Light travels through a vacuum at roughly 3.0 × 10⁸ meters per second (299,792,458 m/s).',
      difficulty: 2,
    ),
    QuizQuestion(
      id: 'phys_6',
      subject: 'Physics',
      topic: 'Mechanics',
      questionText: 'Which formula encapsulates Newton\'s Second Law of Motion?',
      options: [
        'E = mc²',
        'F = ma',
        'p = mv',
        'W = Fd',
      ],
      correctOptionIndex: 1,
      explanation: 'Net force equals mass multiplied by acceleration (F = ma).',
      difficulty: 1,
    ),
    QuizQuestion(
      id: 'phys_7',
      subject: 'Physics',
      topic: 'Optics & Waves',
      questionText: 'What type of wave is an acoustic sound wave in air?',
      options: [
        'Transverse wave',
        'Electromagnetic wave',
        'Longitudinal wave',
        'Surface wave',
      ],
      correctOptionIndex: 2,
      explanation: 'Sound waves in fluids are longitudinal pressure waves vibrating parallel to propagation.',
      difficulty: 3,
    ),
    QuizQuestion(
      id: 'phys_8',
      subject: 'Physics',
      topic: 'Energy',
      questionText: 'What physical quantity is defined as the rate at which work is done?',
      options: [
        'Energy',
        'Momentum',
        'Velocity',
        'Power',
      ],
      correctOptionIndex: 3,
      explanation: 'Power equals work divided by time (P = W/t), measured in Watts (Joules per second).',
      difficulty: 2,
    ),
    QuizQuestion(
      id: 'phys_9',
      subject: 'Physics',
      topic: 'Electromagnetism',
      questionText: 'Which fundamental principle states that total electric charge remains constant?',
      options: [
        'Conservation of Charge',
        'Coulomb\'s Law',
        'Faraday\'s Law',
        'Ampere\'s Law',
      ],
      correctOptionIndex: 0,
      explanation: 'The Law of Conservation of Electric Charge asserts net charge in an isolated system is constant.',
      difficulty: 3,
    ),
    QuizQuestion(
      id: 'phys_10',
      subject: 'Physics',
      topic: 'Energy',
      questionText: 'What energy does an object possess strictly due to its motion?',
      options: [
        'Potential energy',
        'Kinetic energy',
        'Thermal energy',
        'Chemical energy',
      ],
      correctOptionIndex: 1,
      explanation: 'Kinetic energy (KE = ½mv²) represents the work needed to accelerate an object to its velocity.',
      difficulty: 1,
    ),
    QuizQuestion(
      id: 'phys_11',
      subject: 'Physics',
      topic: 'Mechanics',
      questionText: 'What is the SI unit of force?',
      options: [
        'Joule (\$J\$)',
        'Pascal (\$Pa\$)',
        'Newton (\$N\$)',
        'Watt (\$W\$)',
      ],
      correctOptionIndex: 2,
      explanation: 'Force is measured in Newtons (\$N\$), where \$1\\,N = 1\\,\\text{kg}\\cdot\\text{m/s}^2\$, honoring Sir Isaac Newton.',
      difficulty: 1,
    ),
    QuizQuestion(
      id: 'phys_12',
      subject: 'Physics',
      topic: 'Energy',
      questionText: 'What type of energy is stored in an object due to its elevated position in a gravitational field?',
      options: [
        'Kinetic energy',
        'Thermal energy',
        'Chemical potential energy',
        'Gravitational potential energy',
      ],
      correctOptionIndex: 3,
      explanation: 'Gravitational potential energy (\$PE = mgh\$) is the potential work an object can do by falling from height \$h\$.',
      difficulty: 1,
    ),
    QuizQuestion(
      id: 'phys_13',
      subject: 'Physics',
      topic: 'Electromagnetism',
      questionText: 'What is the SI unit of electrical current?',
      options: [
        'Ampere (\$A\$)',
        'Volt (\$V\$)',
        'Coulomb (\$C\$)',
        'Ohm (\$\\Omega\$)',
      ],
      correctOptionIndex: 0,
      explanation: 'Electric current is the rate of charge flow (\$I = Q/t\$) and is measured in Amperes (Coulombs per second).',
      difficulty: 1,
    ),
    QuizQuestion(
      id: 'phys_14',
      subject: 'Physics',
      topic: 'Thermodynamics',
      questionText: 'What temperature is defined as absolute zero (the theoretical absence of all thermal motion) on the Celsius scale?',
      options: [
        '\$-100^\\circ\\text{C}\$',
        '\$-273.15^\\circ\\text{C}\$',
        '\$0^\\circ\\text{C}\$',
        '\$-459.67^\\circ\\text{C}\$',
      ],
      correctOptionIndex: 1,
      explanation: 'Absolute zero corresponds to 0 Kelvin or \$-273.15^\\circ\\text{C}\$.',
      difficulty: 1,
    ),
    QuizQuestion(
      id: 'phys_15',
      subject: 'Physics',
      topic: 'Optics & Waves',
      questionText: 'What phenomenon describes the bending of a light wave as it passes from one medium into another of differing density?',
      options: [
        'Reflection',
        'Diffraction',
        'Refraction',
        'Polarization',
      ],
      correctOptionIndex: 2,
      explanation: 'Refraction occurs because light changes its phase velocity when transitioning between optical media with different refractive indices.',
      difficulty: 1,
    ),
    QuizQuestion(
      id: 'phys_16',
      subject: 'Physics',
      topic: 'Mechanics',
      questionText: 'What physical quantity is the product of an object\'s mass and its velocity (\$p = mv\$)?',
      options: [
        'Angular acceleration',
        'Mechanical work',
        'Impulse',
        'Linear momentum',
      ],
      correctOptionIndex: 3,
      explanation: 'Linear momentum is a vector quantity defined as \$p = mv\$, conserved in closed systems without external forces.',
      difficulty: 1,
    ),
    QuizQuestion(
      id: 'phys_17',
      subject: 'Physics',
      topic: 'Electromagnetism',
      questionText: 'According to Ohm\'s Law (\$V = IR\$), what is the current passing through a \$10\\,\\Omega\$ resistor connected across a \$50\\,\\text{V}\$ power source?',
      options: [
        '\$5\\,\\text{A}\$',
        '\$0.2\\,\\text{A}\$',
        '\$500\\,\\text{A}\$',
        '\$40\\,\\text{A}\$',
      ],
      correctOptionIndex: 0,
      explanation: 'Rearranging Ohm\'s law gives \$I = V / R = 50\\,\\text{V} / 10\\,\\Omega = 5\\,\\text{A}\$.',
      difficulty: 2,
    ),
    QuizQuestion(
      id: 'phys_18',
      subject: 'Physics',
      topic: 'Optics & Waves',
      questionText: 'For any wave traveling at speed \$v\$ with frequency \$f\$ and wavelength \$\\lambda\$, which wave equation holds true?',
      options: [
        '\$v = \\frac{f}{\\lambda}\$',
        '\$v = f \\lambda\$',
        '\$v = \\frac{\\lambda}{f^2}\$',
        '\$v = f + \\lambda\$',
      ],
      correctOptionIndex: 1,
      explanation: 'Wave speed equals frequency multiplied by wavelength: \$v = f\\lambda\$.',
      difficulty: 2,
    ),
    QuizQuestion(
      id: 'phys_19',
      subject: 'Physics',
      topic: 'Mechanics',
      questionText: 'If the net force acting on a moving object is exactly zero, what describes its motion?',
      options: [
        'It immediately stops moving',
        'It continuously accelerates',
        'It moves with constant velocity in a straight line',
        'It moves in a circle with constant speed',
      ],
      correctOptionIndex: 2,
      explanation: 'By Newton\'s First Law, when \$\\Sigma F = 0\$, acceleration is zero (\$a = 0\$), so the object maintains constant velocity (speed and direction).',
      difficulty: 2,
    ),
    QuizQuestion(
      id: 'phys_20',
      subject: 'Physics',
      topic: 'Fluids',
      questionText: 'What physical law states that an increase in pressure applied to an enclosed fluid is transmitted undiminished throughout the fluid?',
      options: [
        'Bernoulli\'s Principle',
        'Boyle\'s Law',
        'Torricelli\'s Law',
        'Pascal\'s Principle',
      ],
      correctOptionIndex: 3,
      explanation: 'Pascal\'s Principle explains hydraulic systems: pressure applied to a confined fluid propagates uniformly in all directions.',
      difficulty: 2,
    ),
    QuizQuestion(
      id: 'phys_21',
      subject: 'Physics',
      topic: 'Thermodynamics',
      questionText: 'Which law of thermodynamics states that the total entropy of an isolated system always increases over time?',
      options: [
        'Second Law of Thermodynamics',
        'First Law of Thermodynamics',
        'Zeroth Law of Thermodynamics',
        'Third Law of Thermodynamics',
      ],
      correctOptionIndex: 0,
      explanation: 'The Second Law establishes that natural thermodynamic processes are irreversible and drive an isolated system toward maximum entropy.',
      difficulty: 2,
    ),
    QuizQuestion(
      id: 'phys_22',
      subject: 'Physics',
      topic: 'Mechanics',
      questionText: 'What is the kinetic energy of a \$2\\,\\text{kg}\$ mass moving at a speed of \$4\\,\\text{m/s}\$?',
      options: [
        '\$8\\,\\text{J}\$',
        '\$16\\,\\text{J}\$',
        '\$32\\,\\text{J}\$',
        '\$4\\,\\text{J}\$',
      ],
      correctOptionIndex: 1,
      explanation: '\$KE = \\frac{1}{2}mv^2 = \\frac{1}{2}(2\\,\\text{kg})(4\\,\\text{m/s})^2 = 1 \\cdot 16 = 16\\,\\text{Joules}\$.',
      difficulty: 2,
    ),
    QuizQuestion(
      id: 'phys_23',
      subject: 'Physics',
      topic: 'Electromagnetism',
      questionText: 'Which law states that an induced electromotive force (EMF) is proportional to the time rate of change of magnetic flux through the circuit?',
      options: [
        'Ampere\'s Circuital Law',
        'Coulomb\'s Inverse-Square Law',
        'Faraday\'s Law of Electromagnetic Induction',
        'Gauss\'s Law for Magnetism',
      ],
      correctOptionIndex: 2,
      explanation: 'Faraday\'s Law (\$\\mathcal{E} = -\\frac{d\\Phi_B}{dt}\$) dictates how dynamic magnetic fields generate electrical voltages, serving as the basis for generators and transformers.',
      difficulty: 3,
    ),
    QuizQuestion(
      id: 'phys_24',
      subject: 'Physics',
      topic: 'Modern Physics',
      questionText: 'In the photoelectric effect, what parameter of incident light determines whether electrons are ejected from a metal surface?',
      options: [
        'The intensity of the light beam only',
        'The duration of illumination',
        'The polarization angle only',
        'The frequency of the light (must exceed threshold frequency \$f_0\$)',
      ],
      correctOptionIndex: 3,
      explanation: 'Einstein\'s photoelectric theory demonstrated that photon energy depends on frequency (\$E = hf\$). Below the threshold frequency \$f_0\$, no photoelectrons are emitted regardless of beam intensity.',
      difficulty: 3,
    ),
    QuizQuestion(
      id: 'phys_25',
      subject: 'Physics',
      topic: 'Mechanics & Gravitation',
      questionText: 'If the distance between two masses is doubled, how does the gravitational attractive force between them change according to Newton\'s Law of Universal Gravitation?',
      options: [
        'It decreases to \$\\frac{1}{4}\$ of its initial value',
        'It decreases to \$\\frac{1}{2}\$ of its initial value',
        'It stays the same',
        'It increases by a factor of 4',
      ],
      correctOptionIndex: 0,
      explanation: 'Gravitational force obeys an inverse-square law: \$F = G\\frac{m_1 m_2}{r^2}\$. Doubling the separation distance (\$r \\to 2r\$) reduces the force by \$(2)^2 = 4\$, making it \$\\frac{1}{4}F\$.',
      difficulty: 3,
    ),
  ];

  static final Map<String, int> _difficultyLookup = {
    for (final q in [
      ...calculusQuestions,
      ...biologyQuestions,
      ...historyQuestions,
      ...physicsQuestions,
    ])
      q.id: q.difficulty,
  };

  /// Looks up question difficulty (1 = easy, 2 = medium, 3 = hard) by question id.
  static int? lookupDifficulty(String questionId) {
    return _difficultyLookup[questionId];
  }

  static const List<String> availableSubjects = [
    'Calculus',
    'Biology',
    'History',
    'Physics',
  ];

  /// Optional extra questions/subjects injected in tests to verify dynamic
  /// question-bank subject discovery across Group & Challenge dialogs.
  static List<String>? debugExtraSubjects;

  static List<QuizQuestion> get allQuestions => [
        ...calculusQuestions,
        ...biologyQuestions,
        ...historyQuestions,
        ...physicsQuestions,
      ];

  /// Returns the distinct subjects present in the question bank (plus any
  /// additional playable bank modes such as `'Diagnostic'`).
  static List<String> getGroupSubjectOptions({bool includeDiagnostic = false}) {
    final seen = <String>{};
    final result = <String>[];
    for (final q in allQuestions) {
      final s = q.subject.trim();
      if (s.isNotEmpty && seen.add(s)) {
        result.add(s);
      }
    }
    if (debugExtraSubjects != null) {
      for (final s in debugExtraSubjects!) {
        final trimmed = s.trim();
        if (trimmed.isNotEmpty && seen.add(trimmed)) {
          result.add(trimmed);
        }
      }
    }
    if (includeDiagnostic && seen.add('Diagnostic')) {
      result.add('Diagnostic');
    }
    return result;
  }

  static List<QuizQuestion> getQuestionsForSubject(String subject) {
    final normalized = subject.trim().toLowerCase();
    if (normalized.isEmpty) return const [];
    if (normalized.contains('diagnostic')) {
      // Diagnostic pool gathers questions across all 4 subjects
      return allQuestions;
    } else if (normalized.contains('calculus') ||
        normalized.contains('math')) {
      return calculusQuestions;
    } else if (normalized.contains('bio')) {
      return biologyQuestions;
    } else if (normalized.contains('hist') ||
        normalized.contains('war') ||
        normalized.contains('civilization')) {
      return historyQuestions;
    } else if (normalized.contains('phys') ||
        normalized.contains('newton') ||
        normalized.contains('force')) {
      return physicsQuestions;
    }
    return const [];
  }

  /// Returns all questions matching [subject] and [topic] (case-insensitive).
  static List<QuizQuestion> getQuestionsForTopic({
    required String subject,
    required String topic,
  }) {
    final targetTopic = topic.trim().toLowerCase();
    if (targetTopic.isEmpty) {
      return getQuestionsForSubject(subject);
    }
    final subjectPool = allQuestions
        .where((q) => q.subject.toLowerCase() == subject.trim().toLowerCase())
        .toList();
    final basePool =
        subjectPool.isNotEmpty ? subjectPool : getQuestionsForSubject(subject);
    return basePool
        .where((q) => q.topic.trim().toLowerCase() == targetTopic)
        .toList();
  }

  /// Parses display titles like `'Calculus — Derivatives'` or `'Derivatives'`
  /// into their canonical `(subject, topic)` pair when known in the bank.
  static ({String subject, String? topic}) parseSubjectAndTopic(String label) {
    final trimmed = label.trim();
    if (trimmed.isEmpty) {
      return (subject: '', topic: null);
    }
    for (final separator in [' — ', ' - ']) {
      final idx = trimmed.indexOf(separator);
      if (idx > 0) {
        final rawSubject = trimmed.substring(0, idx).trim();
        final rawTopic = trimmed.substring(idx + separator.length).trim();
        if (rawTopic.isNotEmpty) {
          return (subject: rawSubject, topic: rawTopic);
        }
        return (subject: rawSubject, topic: null);
      }
    }
    final lower = trimmed.toLowerCase();
    for (final q in allQuestions) {
      if (q.topic.trim().toLowerCase() == lower) {
        return (subject: q.subject, topic: q.topic);
      }
    }
    return (subject: trimmed, topic: null);
  }

  /// Derives non-empty topic summaries for a canonical bank subject.
  static List<({String subject, String topic, int questionCount, String difficultyLabel})>
      getTopicsForBankSubject(String subject) {
    final questions = allQuestions
        .where((q) => q.subject.toLowerCase() == subject.trim().toLowerCase())
        .toList();
    if (questions.isEmpty) return const [];

    final grouped = <String, List<QuizQuestion>>{};
    for (final q in questions) {
      grouped.putIfAbsent(q.topic, () => []).add(q);
    }

    final summaries = grouped.entries
        .where((entry) => entry.value.isNotEmpty)
        .map((entry) {
      final list = entry.value;
      final avgDifficulty =
          list.fold<int>(0, (sum, q) => sum + q.difficulty) / list.length;
      final String difficultyLabel;
      if (avgDifficulty <= 1.4) {
        difficultyLabel = 'Easy';
      } else if (avgDifficulty <= 2.3) {
        difficultyLabel = 'Medium';
      } else {
        difficultyLabel = 'Hard';
      }
      return (
        subject: list.first.subject,
        topic: entry.key,
        questionCount: list.length,
        difficultyLabel: difficultyLabel,
      );
    }).toList();

    summaries.sort((a, b) {
      final countCmp = b.questionCount.compareTo(a.questionCount);
      if (countCmp != 0) return countCmp;
      return a.topic.compareTo(b.topic);
    });
    return summaries;
  }

  /// Builds an 8-question diagnostic pool (2 per subject, difficulty 1 & 2, distinct topics, mixed order).
  static List<QuizQuestion> buildDiagnosticPool({
    List<QuizQuestion>? sourceBank,
    Random? random,
  }) {
    final allQuestions = sourceBank ??
        [
          ...calculusQuestions,
          ...biologyQuestions,
          ...historyQuestions,
          ...physicsQuestions,
        ];

    const subjects = ['Calculus', 'Biology', 'History', 'Physics'];
    final selectedQuestions = <QuizQuestion>[];

    for (final subject in subjects) {
      final subjectQuestions = allQuestions
          .where((q) => q.subject.toLowerCase() == subject.toLowerCase())
          .toList();

      final diff1Candidates =
          subjectQuestions.where((q) => q.difficulty == 1).toList();
      final diff2Candidates =
          subjectQuestions.where((q) => q.difficulty == 2).toList();

      if (diff1Candidates.isEmpty || diff2Candidates.isEmpty) {
        selectedQuestions.addAll(subjectQuestions.take(2));
        continue;
      }

      final q1 = (random != null)
          ? diff1Candidates[random.nextInt(diff1Candidates.length)]
          : diff1Candidates.first;

      final diff2DifferentTopic = diff2Candidates
          .where((q) => q.topic != q1.topic && q.id != q1.id)
          .toList();

      final q2 = diff2DifferentTopic.isNotEmpty
          ? ((random != null)
              ? diff2DifferentTopic[random.nextInt(diff2DifferentTopic.length)]
              : diff2DifferentTopic.first)
          : ((random != null)
              ? diff2Candidates[random.nextInt(diff2Candidates.length)]
              : diff2Candidates.first);

      selectedQuestions.add(q1);
      selectedQuestions.add(q2);
    }

    final mixed = List<QuizQuestion>.from(selectedQuestions);
    if (random != null) {
      mixed.shuffle(random);
      if (mixed.length >= 2 && mixed[0].subject == mixed[1].subject) {
        final lastIdx = mixed.length - 1;
        final temp = mixed[1];
        mixed[1] = mixed[lastIdx];
        mixed[lastIdx] = temp;
      }
    } else {
      final d1 = [
        selectedQuestions[0],
        selectedQuestions[2],
        selectedQuestions[4],
        selectedQuestions[6],
      ];
      final d2 = [
        selectedQuestions[1],
        selectedQuestions[3],
        selectedQuestions[5],
        selectedQuestions[7],
      ];
      mixed.clear();
      for (var i = 0; i < 4; i++) {
        mixed.add(d1[i]);
        mixed.add(d2[(i + 2) % 4]);
      }
    }
    return mixed;
  }
}
