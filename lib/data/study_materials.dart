import '../models/study_material.dart';

class StudyMaterialBank {
  static const List<StudyMaterial> defaultMaterials = [
    StudyMaterial(
      id: 'mat_derivatives',
      title: 'Derivatives Cheat Sheet',
      category: 'Maths',
      meta: 'Maths • 15 min • Easy',
      content:
          'OVERVIEW & KEY CONCEPTS\n'
          'A derivative represents the instantaneous rate of change of a function with respect to its variable. '
          'Geometrically, the derivative f\'(x) is the slope of the tangent line to the function y = f(x) at any point x. '
          'Formally, it is defined by the difference quotient limit: f\'(x) = lim(h->0) [f(x + h) - f(x)] / h.\n\n'
          'CORE RULES & FORMULAS\n'
          'Key formulas:\n'
          '- Constant Rule: d/dx(c) = 0\n'
          '- Power Rule: d/dx(x^n) = n*x^(n-1)\n'
          '- Constant Multiple: d/dx[c * f(x)] = c * f\'(x)\n'
          '- Sum/Difference: d/dx[f(x) ± g(x)] = f\'(x) ± g\'(x)\n'
          '- Product rule: (uv)\' = u\'v + uv\'\n'
          '- Quotient rule: (u/v)\' = (u\'v - uv\')/v²\n'
          '- Chain Rule: d/dx[f(g(x))] = f\'(g(x)) * g\'(x)\n'
          '- Exponential & Log: d/dx(e^x) = e^x, d/dx(ln x) = 1/x (x > 0)\n'
          '- Trigonometric: d/dx(sin x) = cos x, d/dx(cos x) = -sin x, d/dx(tan x) = sec²(x)\n\n'
          'WORKED EXAMPLES WITH STEP-BY-STEP SOLUTIONS\n'
          'Example 1 (Polynomial with Sum & Power Rule):\n'
          'Find the derivative of f(x) = 4x^3 - 5x^2 + 7x - 9.\n'
          'Step 1: Differentiate each term independently:\n'
          '  d/dx(4x^3) = 4 * 3x^2 = 12x^2\n'
          '  d/dx(-5x^2) = -5 * 2x = -10x\n'
          '  d/dx(7x) = 7 * 1 = 7\n'
          '  d/dx(-9) = 0\n'
          'Step 2: Combine all differentiated terms:\n'
          '  f\'(x) = 12x^2 - 10x + 7.\n'
          'Verification at x = 1: f\'(1) = 12(1)^2 - 10(1) + 7 = 12 - 10 + 7 = 9. Correct.\n\n'
          'Example 2 (Product Rule):\n'
          'Differentiate h(x) = (2x + 3)(x^2 - 4).\n'
          'Step 1: Define components: u = 2x + 3 and v = x^2 - 4.\n'
          'Step 2: Find derivatives: u\' = 2 and v\' = 2x.\n'
          'Step 3: Apply (uv)\' = u\'v + uv\':\n'
          '  h\'(x) = 2*(x^2 - 4) + (2x + 3)*(2x)\n'
          '  h\'(x) = (2x^2 - 8) + (4x^2 + 6x)\n'
          '  h\'(x) = 6x^2 + 6x - 8.\n'
          'Verification by expanding first: h(x) = 2x^3 + 3x^2 - 8x - 12 -> h\'(x) = 6x^2 + 6x - 8. Matches exactly.\n\n'
          'Example 3 (Quotient Rule):\n'
          'Differentiate g(x) = (3x - 1) / (x^2 + 2).\n'
          'Step 1: Define u = 3x - 1, v = x^2 + 2.\n'
          'Step 2: Compute u\' = 3, v\' = 2x.\n'
          'Step 3: Apply (u\'v - uv\') / v²:\n'
          '  Numerator: 3*(x^2 + 2) - (3x - 1)*(2x) = (3x^2 + 6) - (6x^2 - 2x) = -3x^2 + 2x + 6.\n'
          '  Denominator: (x^2 + 2)^2.\n'
          '  g\'(x) = (-3x^2 + 2x + 6) / (x^2 + 2)^2.\n'
          'Verification at x = 0: g\'(0) = 6 / (2^2) = 6 / 4 = 1.5. Correct.\n\n'
          'COMMON MISTAKES TO AVOID\n'
          '1. Forgetting the minus sign in the quotient rule: the numerator must be u\'v - uv\', not u\'v + uv\'.\n'
          '2. Omitting the inner derivative when applying chain rule: d/dx[sin(4x)] is 4*cos(4x), not cos(4x).\n'
          '3. Assuming the derivative of a product is the product of derivatives: (uv)\' ≠ u\'v\'.\n'
          '4. Treating standalone constants as non-zero: d/dx(15) is 0, not 15.\n\n'
          'QUICK SUMMARY\n'
          'Derivatives quantify instantaneous change and curve tangent slopes. Remember power rule brings down the exponent, product and quotient rules preserve cross-terms, and chain rule multiplies by inner rate.',
    ),
    StudyMaterial(
      id: 'mat_cell_structure',
      title: 'Cell Structure Notes',
      category: 'Science',
      meta: 'Science • 18 min • Medium',
      content:
          'OVERVIEW & CELL THEORY\n'
          'All living organisms are made of cells, the basic structural and functional units of life. '
          'Cells arise strictly from pre-existing cells via cellular division. '
          'Prokaryotic cells (e.g. bacteria) lack internal membrane-bound compartments, while eukaryotic cells '
          'possess specialized membrane-bound organelles that isolate distinct biochemical processes.\n\n'
          'KEY ORGANELLES & PHYSIOLOGICAL ROLES\n'
          'Eukaryotic cells contain membrane-bound organelles: Nucleus (houses DNA), Mitochondria (ATP production), Ribosomes (protein synthesis).\n'
          'Key structures include:\n'
          '- Nucleus: Houses genomic DNA in chromatin form, coordinating gene transcription, DNA replication, and ribosome assembly in the nucleolus.\n'
          '- Mitochondria: The powerhouse of the cell, a double-membraned organelle containing cristae that produces adenosine triphosphate (ATP) via aerobic cellular respiration.\n'
          '- Ribosomes: Non-membrane protein factories composed of rRNA and proteins that translate mRNA into functional polypeptide chains.\n'
          '- Rough Endoplasmic Reticulum (RER): Folded membranes studded with ribosomes that fold, quality-check, and modify newly made proteins.\n'
          '- Smooth Endoplasmic Reticulum (SER): Tubular membranes lacking ribosomes that synthesize lipids, metabolize carbohydrates, and detoxify drugs.\n'
          '- Golgi Apparatus: Stack of flattened cisternae that receives, chemically tags (e.g. glycosylates), sorts, and packages proteins into vesicles for secretion or delivery.\n'
          '- Lysosomes: Acidic digestive vesicles containing hydrolytic enzymes that break down worn-out organelles, waste macromolecules, and phagocytosed pathogens.\n'
          '- Chloroplasts: Photosynthetic double-membrane organelles found in plants and algae containing thylakoids and chlorophyll to convert sunlight and CO2 into glucose.\n'
          '- Plasma Membrane & Cell Wall: The plasma membrane is a selective phospholipid bilayer with transport proteins. Plant, fungal, and bacterial cells also have an outer cell wall (cellulose in plants) providing rigid structural support and turgor protection.\n\n'
          'WORKED EXAMPLES & PHYSIOLOGICAL PATHWAYS\n'
          'Example 1 (The Secretory Pathway of Protein Synthesis):\n'
          'Track the production and export of insulin from pancreatic beta cells:\n'
          'Step 1: DNA is transcribed to mRNA inside the nucleus.\n'
          'Step 2: mRNA exits nuclear pores into the cytoplasm and binds to a ribosome on the Rough ER.\n'
          'Step 3: The ribosome feeds the growing polypeptide into the ER lumen for folding into proinsulin.\n'
          'Step 4: A transport vesicle buds off the ER and fuses with the cis-Golgi.\n'
          'Step 5: The Golgi enzymes trim proinsulin into mature insulin and package it into secretory granules at the trans-Golgi.\n'
          'Step 6: High blood glucose signals secretory granules to fuse with the plasma membrane (exocytosis), releasing insulin into the bloodstream.\n\n'
          'Example 2 (Mitochondrial ATP Energy Yield):\n'
          'Contrast ATP output from cytoplasmic glycolysis versus mitochondrial respiration per 1 molecule of glucose (C6H12O6):\n'
          'Step 1: Cytoplasmic glycolysis: 1 glucose -> 2 pyruvate, yielding a net of 2 ATP and 2 NADH.\n'
          'Step 2: Mitochondrial pyruvate oxidation, Krebs cycle, and electron transport chain: consumes 2 pyruvate in oxygen.\n'
          'Step 3: Mitochondrial processes produce approximately 30 to 32 ATP molecules.\n'
          'Conclusion: Mitochondria produce roughly 15 times more ATP than anaerobic glycolysis alone.\n\n'
          'Example 3 (Plant vs. Animal Microscopic Identification):\n'
          'A student examines an unknown specimen under 400x magnification and observes rectangular cells with green disc organelles, a large fluid central compartment, and no centrioles:\n'
          'Step 1: Green disc organelles are chloroplasts performing photosynthesis.\n'
          'Step 2: The rigid boundary is a cellulose cell wall.\n'
          'Step 3: The large fluid compartment is a central vacuole providing turgor pressure.\n'
          'Conclusion: The sample is definitively plant tissue, not animal tissue.\n\n'
          'COMMON MISTAKES TO AVOID\n'
          '1. Assuming plant cells do not have mitochondria: plant cells contain both chloroplasts (to create sugars) and mitochondria (to break sugars into ATP).\n'
          '2. Confusing cell walls with cell membranes: all cells have a plasma membrane, but animal cells never have a cell wall.\n'
          '3. Stating that the nucleus synthesizes proteins: the nucleus stores genetic instructions, while ribosomes assemble the actual protein polymers.\n'
          '4. Believing prokaryotes have no DNA: prokaryotes have genomic DNA in an un-enclosed nucleoid region.\n\n'
          'QUICK SUMMARY\n'
          'Eukaryotic cells thrive through organelle specialization: the nucleus safeguards genetic instructions, ribosomes and ER build proteins, the Golgi ships them, and mitochondria generate ATP to fuel cellular metabolism.',
    ),
    StudyMaterial(
      id: 'mat_ww2_timeline',
      title: 'WW2 Timeline',
      category: 'History',
      meta: 'History • 16 min • Easy',
      content:
          'OVERVIEW & GLOBAL CONFLICT\n'
          'World War II (1939-1945) was the most destructive global military conflict in history, engaging over 100 million personnel across 30 nations. '
          'The war pitted the Axis Powers (Germany, Italy, Japan) against the Allied Powers (principally the United Kingdom, Soviet Union, United States, and China). '
          'Total global casualties are estimated between 70 and 85 million people.\n\n'
          'CHRONOLOGICAL TIMELINE OF MAJOR EVENTS\n'
          'Key timeline:\n'
          '- 1939: Outbreak of war with Poland invasion; on September 1, 1939, Nazi Germany launched a blitzkrieg invasion of Poland, prompting Britain and France to declare war on September 3.\n'
          '- 1940: Fall of France in June and the Battle of Britain (July-October), in which the RAF thwarted the German Luftwaffe air superiority campaign.\n'
          '- 1941: Pearl Harbor; on June 22, Germany launched Operation Barbarossa against the USSR; on December 7, Japan attacked Pearl Harbor, bringing the US into the war on December 8.\n'
          '- 1942: Decisive turning points: Battle of Midway (June 4-7) halted Japanese naval expansion; Second Battle of El Alamein (October-November) cleared Axis forces from Egypt.\n'
          '- 1943: German surrender at Stalingrad (February 2) broke the Nazi Eastern offensive; Allies invaded Sicily and mainland Italy, leading to Mussolini\'s fall.\n'
          '- 1944: D-Day Normandy landings; on June 6, 1944 (Operation Overlord), 156,000 Allied troops assaulted Normandy beaches, opening the Western Front; Soviets launched Operation Bagration on June 22.\n'
          '- 1945: Victory in Europe and Pacific; Soviet forces took Berlin in April; Germany signed unconditional surrender on May 7-8 (V-E Day); following atomic bombings of Hiroshima (Aug 6) and Nagasaki (Aug 9), Japan formally surrendered on September 2, 1945 aboard the USS Missouri (V-J Day).\n\n'
          'WORKED EXAMPLES & HISTORICAL ANALYSIS\n'
          'Example 1 (Eastern Front Casualty Scale at Stalingrad):\n'
          'Calculate the survivor ratio of the trapped Axis 6th Army in the Stalingrad pocket:\n'
          'Step 1: Approximately 260,000 German and allied Axis troops were encircled by the Red Army in late November 1942.\n'
          'Step 2: On February 2, 1943, approximately 91,000 surviving soldiers surrendered, including Field Marshal Friedrich Paulus.\n'
          'Step 3: Due to extreme winter conditions, disease, and captivity hardships, only about 6,000 prisoners ever returned to Germany.\n'
          'Survivor Ratio: (6,000 / 260,000) * 100 = 2.31%. This stark mathematical reality highlights the catastrophic turning point of the war on the Eastern Front.\n\n'
          'Example 2 (Duration and Scope Calculation):\n'
          'Determine the exact duration of the war between initial European hostilities and global conclusion:\n'
          'Step 1: European commencement: September 1, 1939.\n'
          'Step 2: Formal worldwide surrender: September 2, 1945.\n'
          'Step 3: Total elapsed time: Exactly 6 years and 1 day (2,193 days including leap years 1940 and 1944).\n\n'
          'Example 3 (D-Day Troop and Beach Sector Division):\n'
          'Examine the Allied landings on June 6, 1944 across Normandy:\n'
          'Step 1: 5 designated beach sectors spanning 50 miles of French coastline.\n'
          'Step 2: US Forces landed at Utah and Omaha beaches (~73,000 American troops on Day 1).\n'
          'Step 3: British and Canadian forces landed at Gold, Juno, and Sword beaches (~83,000 troops on Day 1).\n'
          'Total Day 1 amphibious assault: over 156,000 troops supported by nearly 7,000 vessels and 11,500 aircraft, securing the beachheads within 6 days.\n\n'
          'COMMON MISTAKES TO AVOID\n'
          '1. Believing the United States entered the war in 1939: the US was officially non-belligerent until Pearl Harbor on December 7, 1941.\n'
          '2. Equating V-E Day with the end of World War II: Nazi Germany surrendered in May 1945, but the war raged in Asia and the Pacific until September 1945.\n'
          '3. Placing D-Day in 1945: Operation Overlord was launched on June 6, 1944, eleven months before Germany\'s collapse.\n'
          '4. Underestimating the Eastern Front: over 75% of German military casualties occurred against the Soviet Red Army.\n\n'
          'QUICK SUMMARY\n'
          'World War II erupted with the 1939 invasion of Poland, expanded globally in 1941 with Barbarossa and Pearl Harbor, turned in 1942-1943 at Midway and Stalingrad, and ended in 1945 with V-E Day (May 8) and V-J Day (September 2).',
    ),
    StudyMaterial(
      id: 'mat_calculus_integrals',
      title: 'Calculus Integral Tables',
      category: 'Maths',
      meta: 'Maths • 20 min • Hard',
      content:
          'OVERVIEW & FUNDAMENTAL THEOREMS\n'
          'Integration is the reverse operation of differentiation, computing accumulated quantities, continuous sums, and areas under curves. '
          'The Fundamental Theorem of Calculus (FTC) unifies differentiation and integration:\n'
          '- FTC Part 1: If f is continuous on [a, b] and g(x) = ∫(a to x) f(t) dt, then g\'(x) = f(x).\n'
          '- FTC Part 2: If F is an integral function of f such that F\'(x) = f(x), then definite integral ∫(a to b) f(x) dx = F(b) - F(a).\n'
          'Every indefinite integral must include an arbitrary constant of integration, written as + C.\n\n'
          'CORE INTEGRAL RULES AND FORMULAS\n'
          'Integration formulas for trigonometric, exponential, and polynomial functions:\n'
          '1. Basic & Algebraic:\n'
          '- Constant: ∫ k dx = kx + C\n'
          '- Power Rule: ∫ x^n dx = (x^(n + 1)) / (n + 1) + C (for n ≠ -1)\n'
          '- Natural Logarithm: ∫ (1/x) dx = ln|x| + C (for x ≠ 0)\n'
          '2. Exponential Functions:\n'
          '- Natural base: ∫ e^x dx = e^x + C\n'
          '- Scaled exponent: ∫ e^(kx) dx = (1/k) * e^(kx) + C (k ≠ 0)\n'
          '- General base: ∫ a^x dx = (a^x) / ln(a) + C (a > 0, a ≠ 1)\n'
          '3. Trigonometric Functions:\n'
          '- Sine: ∫ sin(x) dx = -cos(x) + C\n'
          '- Cosine: ∫ cos(x) dx = sin(x) + C\n'
          '- Secant Squared: ∫ sec²(x) dx = tan(x) + C\n'
          '- Cosecant Squared: ∫ csc²(x) dx = -cot(x) + C\n'
          '- Secant-Tangent: ∫ sec(x)tan(x) dx = sec(x) + C\n'
          '- Cosecant-Cotangent: ∫ csc(x)cot(x) dx = -csc(x) + C\n'
          '4. Integration Techniques:\n'
          '- Substitution (u-sub): ∫ f(g(x))*g\'(x) dx = ∫ f(u) du, with u = g(x)\n'
          '- Integration by Parts: ∫ u dv = u*v - ∫ v du (choose u using LIATE: Logarithmic, Inverse trig, Algebraic, Trig, Exponential)\n\n'
          'WORKED EXAMPLES WITH STEP-BY-STEP ARITHMETIC\n'
          'Example 1 (Definite Integration with Polynomials):\n'
          'Evaluate definite integral ∫(from 1 to 3) (3x^2 - 4x + 5) dx.\n'
          'Step 1: Find integral function F(x):\n'
          '  F(x) = 3*(x^3 / 3) - 4*(x^2 / 2) + 5x = x^3 - 2x^2 + 5x.\n'
          'Step 2: Evaluate F(x) at upper limit x = 3:\n'
          '  F(3) = 3^3 - 2(3^2) + 5(3) = 27 - 2(9) + 15 = 27 - 18 + 15 = 24.\n'
          'Step 3: Evaluate F(x) at lower limit x = 1:\n'
          '  F(1) = 1^3 - 2(1^2) + 5(1) = 1 - 2 + 5 = 4.\n'
          'Step 4: Compute F(3) - F(1):\n'
          '  Result = 24 - 4 = 20.\n'
          'Verification: The interval width is 2; average height is 20 / 2 = 10. Midpoint f(2) = 3(4) - 4(2) + 5 = 9. Simpson\'s rule: (1/3)*(6 + 4*9 + 20) = 20. Exact.\n\n'
          'Example 2 (u-Substitution Technique):\n'
          'Evaluate indefinite integral ∫ 2x * sqrt(x^2 + 4) dx.\n'
          'Step 1: Set u = x^2 + 4.\n'
          'Step 2: Differentiate: du = 2x dx.\n'
          'Step 3: Substitute into integral: ∫ sqrt(u) du = ∫ u^(1/2) du.\n'
          'Step 4: Integrate via power rule:\n'
          '  (u^(1/2 + 1)) / (1/2 + 1) + C = (u^(3/2)) / (3/2) + C = (2/3) * u^(3/2) + C.\n'
          'Step 5: Substitute back u = x^2 + 4:\n'
          '  Result = (2/3) * (x^2 + 4)^(3/2) + C.\n'
          'Verification by differentiation: (2/3)*(3/2)*(x^2 + 4)^(1/2)*(2x) = 2x*sqrt(x^2 + 4). Matches integrand exactly.\n\n'
          'Example 3 (Integration by Parts):\n'
          'Evaluate indefinite integral ∫ x * e^(2x) dx.\n'
          'Step 1: Choose u and dv using LIATE: Algebraic (x) comes before Exponential (e^(2x)).\n'
          '  u = x  ==>  du = dx\n'
          '  dv = e^(2x) dx  ==>  v = (1/2) * e^(2x)\n'
          'Step 2: Apply formula ∫ u dv = u*v - ∫ v du:\n'
          '  = x * (1/2 * e^(2x)) - ∫ (1/2 * e^(2x)) dx\n'
          '  = (1/2) * x * e^(2x) - (1/2) * [(1/2) * e^(2x)] + C\n'
          '  = (1/2) * x * e^(2x) - (1/4) * e^(2x) + C\n'
          '  = (1/4) * e^(2x) * (2x - 1) + C.\n'
          'Verification by differentiation:\n'
          '  d/dx[(1/4)*e^(2x)*(2x - 1)] = (1/4)*[2*e^(2x)*(2x - 1) + e^(2x)*(2)]\n'
          '  = (1/4)*e^(2x)*[4x - 2 + 2] = (1/4)*e^(2x)*[4x] = x*e^(2x). Matches integrand.\n\n'
          'COMMON MISTAKES TO AVOID\n'
          '1. Forgetting the arbitrary constant + C on indefinite integrals.\n'
          '2. Using the power rule when n = -1: ∫ (1/x) dx is ln|x| + C, never (x^0)/0.\n'
          '3. Negative sign confusion on trigonometric integrals: ∫ sin(x) dx is -cos(x) + C, whereas ∫ cos(x) dx is +sin(x) + C.\n'
          '4. Neglecting to change limits when evaluating definite integrals with u-substitution.\n'
          '5. Selecting parts in reverse order: if dv is harder to integrate than the original integral, reassign u and dv using LIATE.\n\n'
          'QUICK SUMMARY\n'
          'Integrals calculate cumulative change and areas under curves. Master foundational polynomial, trigonometric, and exponential integration rules, then deploy u-substitution for composite forms and integration by parts for products.',
    ),
  ];

  static List<StudyMaterial> getMaterials() {
    return List<StudyMaterial>.from(defaultMaterials);
  }

  static StudyMaterial? getById(String id) {
    try {
      return defaultMaterials.firstWhere((m) => m.id == id);
    } catch (_) {
      return null;
    }
  }
}
