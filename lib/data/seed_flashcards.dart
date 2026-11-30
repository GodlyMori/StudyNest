import '../models/flashcard.dart';

/// Pre-seeded flashcard questions and answers for each study material.
/// Fixed IDs guarantee idempotent seeding across guest and signed-in profiles.
class SeedFlashcards {
  SeedFlashcards._();

  static final DateTime _seedTimestamp = DateTime.utc(2026, 11, 30, 0, 0);

  static final List<Flashcard> defaultSeedFlashcards = [
    // -------------------------------------------------------------
    // Derivatives Cheat Sheet (mat_derivatives) - 7 cards
    // -------------------------------------------------------------
    Flashcard(
      id: 'seed_derivatives_1',
      materialId: 'mat_derivatives',
      front: 'What is the derivative of any constant c with respect to x?',
      back: '0 (zero). Standalone constants do not change, so their rate of change is always zero.',
      createdAt: _seedTimestamp,
      updatedAt: _seedTimestamp,
    ),
    Flashcard(
      id: 'seed_derivatives_2',
      materialId: 'mat_derivatives',
      front: 'What is the Power Rule for differentiating x^n?',
      back: 'd/dx(x^n) = n * x^(n - 1).',
      createdAt: _seedTimestamp,
      updatedAt: _seedTimestamp,
    ),
    Flashcard(
      id: 'seed_derivatives_3',
      materialId: 'mat_derivatives',
      front: 'What is the Product Rule formula for differentiating (u * v)?',
      back: "(u * v)' = u' * v + u * v' (derivative of first times second, plus first times derivative of second).",
      createdAt: _seedTimestamp,
      updatedAt: _seedTimestamp,
    ),
    Flashcard(
      id: 'seed_derivatives_4',
      materialId: 'mat_derivatives',
      front: 'What is the Quotient Rule formula for differentiating (u / v)?',
      back: "(u / v)' = (u' * v - u * v') / v^2.",
      createdAt: _seedTimestamp,
      updatedAt: _seedTimestamp,
    ),
    Flashcard(
      id: 'seed_derivatives_5',
      materialId: 'mat_derivatives',
      front: 'What is the Chain Rule for differentiating composite functions f(g(x))?',
      back: "d/dx[f(g(x))] = f'(g(x)) * g'(x) (derivative of outer function evaluated at inner, times derivative of inner).",
      createdAt: _seedTimestamp,
      updatedAt: _seedTimestamp,
    ),
    Flashcard(
      id: 'seed_derivatives_6',
      materialId: 'mat_derivatives',
      front: 'What is the derivative of the polynomial function f(x) = 3x^4 - 5x + 7?',
      back: "f'(x) = 12x^3 - 5.",
      createdAt: _seedTimestamp,
      updatedAt: _seedTimestamp,
    ),
    Flashcard(
      id: 'seed_derivatives_7',
      materialId: 'mat_derivatives',
      front: 'What are the derivatives of sin(x) and cos(x)?',
      back: 'd/dx[sin(x)] = cos(x) and d/dx[cos(x)] = -sin(x).',
      createdAt: _seedTimestamp,
      updatedAt: _seedTimestamp,
    ),

    // -------------------------------------------------------------
    // Cell Structure Notes (mat_cell_structure) - 7 cards
    // -------------------------------------------------------------
    Flashcard(
      id: 'seed_cell_1',
      materialId: 'mat_cell_structure',
      front: 'What is the primary function of the cell nucleus in eukaryotic cells?',
      back: 'Houses genomic DNA (chromatin) and directs cellular activities including gene expression and replication.',
      createdAt: _seedTimestamp,
      updatedAt: _seedTimestamp,
    ),
    Flashcard(
      id: 'seed_cell_2',
      materialId: 'mat_cell_structure',
      front: 'Why are mitochondria known as the powerhouse of the cell?',
      back: 'They generate the bulk of cellular chemical energy in the form of ATP via aerobic respiration.',
      createdAt: _seedTimestamp,
      updatedAt: _seedTimestamp,
    ),
    Flashcard(
      id: 'seed_cell_3',
      materialId: 'mat_cell_structure',
      front: 'What organelle is responsible for synthesizing proteins in the cell?',
      back: 'Ribosomes, which translate messenger RNA (mRNA) sequences into amino acid polypeptide chains.',
      createdAt: _seedTimestamp,
      updatedAt: _seedTimestamp,
    ),
    Flashcard(
      id: 'seed_cell_4',
      materialId: 'mat_cell_structure',
      front: 'What is the primary structural and functional difference between Rough ER and Smooth ER?',
      back: 'Rough ER is studded with ribosomes for protein modification; Smooth ER lacks ribosomes and synthesizes lipids and detoxifies chemicals.',
      createdAt: _seedTimestamp,
      updatedAt: _seedTimestamp,
    ),
    Flashcard(
      id: 'seed_cell_5',
      materialId: 'mat_cell_structure',
      front: 'What is the role of the Golgi apparatus in cell physiology?',
      back: 'It modifies, sorts, and packages proteins and lipids received from the ER into transport vesicles.',
      createdAt: _seedTimestamp,
      updatedAt: _seedTimestamp,
    ),
    Flashcard(
      id: 'seed_cell_6',
      materialId: 'mat_cell_structure',
      front: 'Which two structures are found in plant cells but absent in typical animal cells?',
      back: 'Chloroplasts (for photosynthesis) and a rigid cellulose Cell Wall (for structural protection).',
      createdAt: _seedTimestamp,
      updatedAt: _seedTimestamp,
    ),
    Flashcard(
      id: 'seed_cell_7',
      materialId: 'mat_cell_structure',
      front: 'What is the function of lysosomes in animal cells?',
      back: 'They contain hydrolytic digestive enzymes that break down cellular waste, debris, and foreign invaders.',
      createdAt: _seedTimestamp,
      updatedAt: _seedTimestamp,
    ),

    // -------------------------------------------------------------
    // WW2 Timeline (mat_ww2_timeline) - 7 cards
    // -------------------------------------------------------------
    Flashcard(
      id: 'seed_ww2_1',
      materialId: 'mat_ww2_timeline',
      front: 'Which event on September 1, 1939 triggered the outbreak of World War II in Europe?',
      back: 'Nazi Germany invaded Poland, leading Britain and France to declare war on Germany on September 3.',
      createdAt: _seedTimestamp,
      updatedAt: _seedTimestamp,
    ),
    Flashcard(
      id: 'seed_ww2_2',
      materialId: 'mat_ww2_timeline',
      front: 'What surprise attack on December 7, 1941 propelled the United States into World War II?',
      back: 'The Japanese surprise aerial strike on the US naval base at Pearl Harbor, Hawaii.',
      createdAt: _seedTimestamp,
      updatedAt: _seedTimestamp,
    ),
    Flashcard(
      id: 'seed_ww2_3',
      materialId: 'mat_ww2_timeline',
      front: 'Which June 1942 naval battle is widely considered the turning point in the Pacific Theater?',
      back: 'The Battle of Midway, where the US Navy sank four Japanese frontline aircraft carriers.',
      createdAt: _seedTimestamp,
      updatedAt: _seedTimestamp,
    ),
    Flashcard(
      id: 'seed_ww2_4',
      materialId: 'mat_ww2_timeline',
      front: 'Why was the Battle of Stalingrad (1942-1943) decisive on the Eastern Front?',
      back: 'The Soviet encirclement and destruction of the German 6th Army stopped the Axis advance and began Germany’s retreat.',
      createdAt: _seedTimestamp,
      updatedAt: _seedTimestamp,
    ),
    Flashcard(
      id: 'seed_ww2_5',
      materialId: 'mat_ww2_timeline',
      front: 'What was Operation Overlord (D-Day), launched on June 6, 1944?',
      back: 'The massive Allied amphibious invasion of Normandy, France, opening the Western Front in Europe.',
      createdAt: _seedTimestamp,
      updatedAt: _seedTimestamp,
    ),
    Flashcard(
      id: 'seed_ww2_6',
      materialId: 'mat_ww2_timeline',
      front: 'What is celebrated on May 8, 1945 (V-E Day)?',
      back: 'Victory in Europe Day, marking the formal unconditional surrender of Nazi Germany to Allied forces.',
      createdAt: _seedTimestamp,
      updatedAt: _seedTimestamp,
    ),
    Flashcard(
      id: 'seed_ww2_7',
      materialId: 'mat_ww2_timeline',
      front: 'When and where did World War II formally end with the signed surrender of Japan?',
      back: 'September 2, 1945 aboard the battleship USS Missouri in Tokyo Bay.',
      createdAt: _seedTimestamp,
      updatedAt: _seedTimestamp,
    ),

    // -------------------------------------------------------------
    // Calculus Integral Tables (mat_calculus_integrals) - 7 cards
    // -------------------------------------------------------------
    Flashcard(
      id: 'seed_integrals_1',
      materialId: 'mat_calculus_integrals',
      front: 'What is the Power Rule for indefinite integration of x^n when n ≠ -1?',
      back: '∫ x^n dx = (x^(n + 1)) / (n + 1) + C.',
      createdAt: _seedTimestamp,
      updatedAt: _seedTimestamp,
    ),
    Flashcard(
      id: 'seed_integrals_2',
      materialId: 'mat_calculus_integrals',
      front: 'What is the indefinite integral of (1/x) dx for x ≠ 0?',
      back: '∫ (1/x) dx = ln|x| + C.',
      createdAt: _seedTimestamp,
      updatedAt: _seedTimestamp,
    ),
    Flashcard(
      id: 'seed_integrals_3',
      materialId: 'mat_calculus_integrals',
      front: 'What are the indefinite integrals of sin(x) and cos(x)?',
      back: '∫ sin(x) dx = -cos(x) + C and ∫ cos(x) dx = sin(x) + C.',
      createdAt: _seedTimestamp,
      updatedAt: _seedTimestamp,
    ),
    Flashcard(
      id: 'seed_integrals_4',
      materialId: 'mat_calculus_integrals',
      front: 'What is the integral of e^(kx) dx where k is a non-zero constant?',
      back: '∫ e^(kx) dx = (1/k) * e^(kx) + C.',
      createdAt: _seedTimestamp,
      updatedAt: _seedTimestamp,
    ),
    Flashcard(
      id: 'seed_integrals_5',
      materialId: 'mat_calculus_integrals',
      front: 'What is the Integration by Parts formula derived from the Product Rule?',
      back: '∫ u dv = u * v - ∫ v du.',
      createdAt: _seedTimestamp,
      updatedAt: _seedTimestamp,
    ),
    Flashcard(
      id: 'seed_integrals_6',
      materialId: 'mat_calculus_integrals',
      front: 'What is the value of the definite integral ∫ (from 1 to 3) of (2x + 1) dx?',
      back: '10. The antiderivative is [x^2 + x]: (3^2 + 3) - (1^2 + 1) = (9 + 3) - (1 + 1) = 12 - 2 = 10.',
      createdAt: _seedTimestamp,
      updatedAt: _seedTimestamp,
    ),
    Flashcard(
      id: 'seed_integrals_7',
      materialId: 'mat_calculus_integrals',
      front: 'What does the LIATE rule dictate when choosing u in Integration by Parts?',
      back: 'Priority order: Logarithmic, Inverse trigonometric, Algebraic, Trigonometric, Exponential.',
      createdAt: _seedTimestamp,
      updatedAt: _seedTimestamp,
    ),
  ];

  /// Returns seed cards for a specific material ID.
  static List<Flashcard> getByMaterialId(String materialId) {
    return defaultSeedFlashcards.where((c) => c.materialId == materialId).toList();
  }
}
