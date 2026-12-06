import '../models/study_material.dart';

class StudyMaterialBank {
  static StudyMaterial _material({
    required String id,
    required String title,
    required String category,
    required String difficulty,
    required String content,
  }) {
    return StudyMaterial(
      id: id,
      title: title,
      category: category,
      meta: StudyMaterial.buildMeta(
        category: category,
        content: content,
        difficulty: difficulty,
      ),
      content: content,
    );
  }

  static final List<StudyMaterial> defaultMaterials = [
    _material(
      id: 'mat_derivatives',
      title: 'Derivatives Cheat Sheet',
      category: 'Maths',
      difficulty: 'Easy',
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
    _material(
      id: 'mat_cell_structure',
      title: 'Cell Structure Notes',
      category: 'Science',
      difficulty: 'Medium',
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
    _material(
      id: 'mat_ww2_timeline',
      title: 'WW2 Timeline',
      category: 'History',
      difficulty: 'Easy',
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
    _material(
      id: 'mat_calculus_integrals',
      title: 'Calculus Integral Tables',
      category: 'Maths',
      difficulty: 'Hard',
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
          'Verification: The interval width is 2; average height is 20 / 2 = 10. Midpoint f(2) = 3(4) - 4(2) + 5 = 9. Simpson\'s rule: (1/3)*(4 + 4*9 + 20) = 20. Exact.\n\n'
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
    _material(
      id: 'mat_optics_waves',
      title: 'Optics & Waves Guide',
      category: 'Science',
      difficulty: 'Medium',
      content:
          'OVERVIEW & WAVE PROPERTIES\n'
          'Waves transfer energy and momentum through space or a physical medium without net transport of matter. '
          'Transverse waves oscillate perpendicular to the direction of travel (such as electromagnetic light waves), whereas '
          'longitudinal waves oscillate parallel to propagation (such as sound waves in air). '
          'Every periodic wave obeys the fundamental wave speed equation v = f * lambda, linking wave speed v, frequency f in Hertz, and wavelength lambda in meters.\n\n'
          'GEOMETRIC OPTICS, REFLECTION & REFRACTION\n'
          'Key relationships governing light rays and optical elements:\n'
          '- Law of Reflection: angle of incidence equals angle of reflection (theta_i = theta_r), measured from the surface normal.\n'
          '- Index of Refraction: n = c / v, where c is vacuum light speed (3.00 * 10^8 m/s) and v is speed in the medium.\n'
          '- Snell\'s Law: n_1 * sin(theta_1) = n_2 * sin(theta_2), describing ray bending across media boundaries.\n'
          '- Critical Angle for Total Internal Reflection (when n_1 > n_2): sin(theta_c) = n_2 / n_1.\n'
          '- Thin-Lens Equation: 1 / f = 1 / d_o + 1 / d_i, where f is focal length, d_o is object distance, and d_i is image distance.\n'
          '- Lateral Magnification: m = -d_i / d_o = h_i / h_o; positive m denotes an upright virtual image, negative m denotes an inverted real image.\n'
          '- Constructive & Destructive Interference: path differences of m*lambda produce bright constructive fringes, while (m + 0.5)*lambda produce dark destructive cancellation.\n\n'
          'WORKED EXAMPLES WITH STEP-BY-STEP SOLUTIONS\n'
          'Example 1 (Wave Equation for Acoustic Propagation):\n'
          'A tuning fork emits a 170 Hz sound wave traveling through room-temperature air at 340 m/s. Find its wavelength and period.\n'
          'Step 1: Rearrange v = f * lambda for wavelength:\n'
          '  lambda = v / f = 340 m/s / 170 Hz = 2.0 meters.\n'
          'Step 2: Compute period T = 1 / f:\n'
          '  T = 1 / 170 = 0.00588 seconds (5.88 ms).\n'
          'Verification: f * lambda = 170 * 2.0 = 340 m/s. Exact.\n\n'
          'Example 2 (Snell\'s Law Across Air-to-Glass Boundary):\n'
          'A monochromatic beam enters crown glass (n_2 = 1.50) from air (n_1 = 1.00) at an incident angle of 30 degrees to the normal. Determine the refracted angle theta_2.\n'
          'Step 1: Substitute known values into n_1 * sin(theta_1) = n_2 * sin(theta_2):\n'
          '  1.00 * sin(30 degrees) = 1.50 * sin(theta_2)\n'
          '  0.50 = 1.50 * sin(theta_2).\n'
          'Step 2: Solve for sin(theta_2):\n'
          '  sin(theta_2) = 0.50 / 1.50 = 1/3 ≈ 0.3333.\n'
          'Step 3: Take arcsine: theta_2 = arcsin(0.3333) ≈ 19.5 degrees.\n'
          'Conclusion: Because glass is optically denser than air (n_2 > n_1), the ray bends toward the normal.\n\n'
          'Example 3 (Thin Converging Lens Image Formation):\n'
          'An upright candle is placed 30 cm in front of a converging lens with focal length f = +10 cm. Locate and classify the image.\n'
          'Step 1: Apply 1 / f = 1 / d_o + 1 / d_i:\n'
          '  1 / 10 = 1 / 30 + 1 / d_i\n'
          '  1 / d_i = 1 / 10 - 1 / 30 = 3 / 30 - 1 / 30 = 2 / 30 = 1 / 15.\n'
          'Step 2: Solve: d_i = +15 cm (on the opposite side of the lens, meaning a real image).\n'
          'Step 3: Calculate magnification: m = -d_i / d_o = -15 / 30 = -0.5.\n'
          'Conclusion: The image is real, inverted, and half the candle\'s height.\n\n'
          'COMMON MISTAKES TO AVOID\n'
          '1. Measuring incident and refracted angles from the surface instead of the perpendicular normal line.\n'
          '2. Thinking wave frequency changes during refraction: frequency remains constant across boundaries while speed and wavelength scale together.\n'
          '3. Applying diverging lens focal length as positive: diverging lenses always have f < 0.\n\n'
          'QUICK SUMMARY\n'
          'Waves follow v = f * lambda with constant frequency across media boundaries. Snell\'s law governs refraction toward or away from the normal, and the thin-lens equation predicts image position, inversion, and magnification.',
    ),
    _material(
      id: 'mat_physiology',
      title: 'Human Physiology Notes',
      category: 'Science',
      difficulty: 'Medium',
      content:
          'OVERVIEW & HOMEOSTASIS\n'
          'Human physiology examines how organ systems coordinate chemical, electrical, and mechanical processes to sustain life. '
          'Central to survival is homeostasis: maintaining internal variables such as core temperature (around 37 degrees Celsius), '
          'arterial blood pH (7.35 to 7.45), and blood glucose within narrow bounds despite environmental swings. '
          'Most physiological control relies on negative feedback loops comprising a sensor, an integrating control center, and an effector that reverses deviations from the set point.\n\n'
          'CORE ORGAN SYSTEMS & MECHANISMS\n'
          'Essential physiological pathways across body systems:\n'
          '- Cardiovascular System: Cardiac output (CO) equals heart rate (HR) multiplied by stroke volume (SV): CO = HR * SV. Left ventricular contraction drives systemic perfusion, while baroreceptors regulate arterial pressure.\n'
          '- Respiratory Gas Exchange: Oxygen diffuses down partial pressure gradients across thin alveolar-capillary membranes and binds cooperatively to hemoglobin, whereas carbon dioxide travels primarily as plasma bicarbonate ions (HCO3-).\n'
          '- Renal Filtration: Each kidney contains roughly one million nephrons that filter plasma at the glomerulus into Bowman\'s capsule, selectively reabsorb glucose and electrolytes in the proximal tubule and loop of Henle, and concentrate urine under antidiuretic hormone (ADH).\n'
          '- Excitable Membranes & Action Potentials: Resting neurons maintain roughly -70 mV via the Na+/K+ ATPase pump. Threshold depolarization triggers rapid voltage-gated Na+ influx (+30 mV peak), followed by K+ efflux repolarization.\n\n'
          'WORKED EXAMPLES IN CLINICAL PHYSIOLOGY\n'
          'Example 1 (Cardiac Output & Exercise Reserve):\n'
          'At rest, an adult has a heart rate of 70 beats per minute and a stroke volume of 70 mL per beat. During brisk exercise, heart rate rises to 140 bpm and stroke volume rises to 100 mL. Compare resting and exercise cardiac output.\n'
          'Step 1: Compute resting CO:\n'
          '  CO_rest = 70 bpm * 70 mL/beat = 4,900 mL/min = 4.90 L/min.\n'
          'Step 2: Compute exercise CO:\n'
          '  CO_exercise = 140 bpm * 100 mL/beat = 14,000 mL/min = 14.0 L/min.\n'
          'Step 3: Determine fold increase: 14.0 / 4.90 ≈ 2.86 times resting output.\n\n'
          'Example 2 (Mean Arterial Pressure Calculation):\n'
          'Given a resting blood pressure reading of 120/80 mmHg (systolic SP = 120 mmHg, diastolic DP = 80 mmHg), calculate Mean Arterial Pressure (MAP).\n'
          'Step 1: Recall that ventricular diastole lasts roughly twice as long as systole at rest: MAP = DP + (1/3) * (SP - DP).\n'
          'Step 2: Compute pulse pressure: PP = 120 - 80 = 40 mmHg.\n'
          'Step 3: Compute MAP = 80 + (40 / 3) = 80 + 13.3 = 93.3 mmHg.\n'
          'Clinical interpretation: A MAP above 65 mmHg is generally required to maintain vital organ perfusion.\n\n'
          'Example 3 (Negative Feedback Thermoregulation):\n'
          'Track the physiological response when core body temperature rises to 38.2 degrees Celsius during physical exertion:\n'
          'Step 1: Thermoreceptors in skin and anterior hypothalamus detect elevation above the 37.0 C set point.\n'
          'Step 2: Hypothalamic center increases sympathetic outflow to eccrine sweat glands and dilates cutaneous arterioles.\n'
          'Step 3: Evaporative cooling and surface radiation lower blood temperature back toward 37.0 C, reducing error signal.\n\n'
          'COMMON MISTAKES TO AVOID\n'
          '1. Confusing negative feedback with harmful change: negative feedback stabilizes internal states by opposing initial deviations.\n'
          '2. Assuming carbon dioxide travels mainly bound to hemoglobin: nearly 70% of blood CO2 is transported as dissolved bicarbonate (HCO3-).\n'
          '3. Calculating MAP as a simple average (SP + DP) / 2: cardiac diastole occupies roughly two-thirds of the cycle at rest.\n\n'
          'QUICK SUMMARY\n'
          'Human physiology maintains internal stability through negative feedback across cardiovascular, respiratory, renal, and neural systems, linking cardiac output, gas gradients, nephron reabsorption, and ion channel excitability.',
    ),
    _material(
      id: 'mat_calculus_limits',
      title: 'Limits & Continuity Guide',
      category: 'Maths',
      difficulty: 'Medium',
      content:
          'OVERVIEW & INTUITIVE FOUNDATIONS\n'
          'A limit describes the value a function f(x) approaches as the input x moves arbitrarily close to a target number c, '
          'regardless of whether f(c) itself is defined. Limits form the rigorous foundation of calculus: both the derivative '
          '(instantaneous slope) and the definite integral (Riemann sum) are defined using limits. '
          'A two-sided limit lim(x->c) f(x) = L exists if and only if both the left-hand limit lim(x->c-) f(x) and right-hand limit lim(x->c+) f(x) exist and equal L.\n\n'
          'CORE LIMIT LAWS & CONTINUITY CRITERIA\n'
          'Essential tools for evaluating limits and verifying continuity:\n'
          '- Direct Substitution: If f is a polynomial or rational function defined at c, lim(x->c) f(x) = f(c).\n'
          '- Indeterminate 0/0 Techniques: Factor and cancel common roots, multiply by the conjugate radical, or combine fractions.\n'
          '- Squeeze Theorem: If g(x) <= f(x) <= h(x) near c and lim(x->c) g(x) = lim(x->c) h(x) = L, then lim(x->c) f(x) = L.\n'
          '- Standard Trigonometric Limit: lim(x->0) sin(x) / x = 1 (with x in radians).\n'
          '- Three Continuity Conditions at x = c: (1) f(c) is defined; (2) lim(x->c) f(x) exists; (3) lim(x->c) f(x) = f(c).\n'
          '- Intermediate Value Theorem (IVT): If f is continuous on closed [a, b] and k lies between f(a) and f(b), there exists at least one c in [a, b] with f(c) = k.\n\n'
          'WORKED EXAMPLES WITH STEP-BY-STEP SOLUTIONS\n'
          'Example 1 (Resolving 0/0 by Factoring):\n'
          'Evaluate lim(x->2) (x^2 - 4) / (x - 2).\n'
          'Step 1: Test direct substitution: (2^2 - 4) / (2 - 2) = 0 / 0 (indeterminate).\n'
          'Step 2: Factor numerator as a difference of squares: x^2 - 4 = (x - 2)(x + 2).\n'
          'Step 3: Cancel (x - 2) for x ≠ 2: lim(x->2) (x + 2) = 2 + 2 = 4.\n\n'
          'Example 2 (Conjugate Rationalization of Radicals):\n'
          'Evaluate lim(x->0) [sqrt(x + 9) - 3] / x.\n'
          'Step 1: Direct substitution yields (3 - 3) / 0 = 0 / 0.\n'
          'Step 2: Multiply numerator and denominator by the conjugate [sqrt(x + 9) + 3]:\n'
          '  Numerator becomes (x + 9) - 9 = x.\n'
          '  Denominator becomes x * [sqrt(x + 9) + 3].\n'
          'Step 3: Cancel x (for x ≠ 0): 1 / [sqrt(x + 9) + 3].\n'
          'Step 4: Evaluate at x = 0: 1 / (3 + 3) = 1 / 6.\n\n'
          'Example 3 (Piecewise Continuity Constant):\n'
          'Find constant k so that f(x) = x^2 + 1 for x < 3 and f(x) = 2x + k for x >= 3 is continuous everywhere.\n'
          'Step 1: Compute left-hand limit: lim(x->3-) (x^2 + 1) = 3^2 + 1 = 10.\n'
          'Step 2: Compute right-hand value: f(3) = lim(x->3+) (2x + k) = 2(3) + k = 6 + k.\n'
          'Step 3: Equate limits: 6 + k = 10  ==>  k = 4.\n\n'
          'COMMON MISTAKES TO AVOID\n'
          '1. Concluding a limit does not exist simply because direct substitution gives 0/0: 0/0 indicates algebraic simplification is needed.\n'
          '2. Applying lim(x->0) sin(x)/x = 1 when x is measured in degrees instead of radians.\n'
          '3. Confusing removable holes (where the limit exists but differs from f(c)) with jump or infinite discontinuities.\n\n'
          'QUICK SUMMARY\n'
          'Limits capture approaching behavior independent of function value at the point. Resolve 0/0 indeterminate forms via factoring or conjugates, verify left equals right for continuity, and apply IVT on continuous closed intervals.',
    ),
    _material(
      id: 'mat_cold_war',
      title: 'Cold War History Guide',
      category: 'History',
      difficulty: 'Medium',
      content:
          'OVERVIEW & BIPOLAR RIVALRY\n'
          'The Cold War (1947-1991) was a nearly half-century geopolitical, ideological, and technological confrontation '
          'between the capitalist Western Bloc led by the United States and the communist Eastern Bloc led by the Soviet Union. '
          'Although nuclear deterrence prevented direct full-scale war between the superpowers (Mutually Assured Destruction), '
          'both sides competed fiercely through alliances, espionage, the space race, nuclear stockpiling, and regional proxy conflicts.\n\n'
          'CHRONOLOGY OF KEY CRISES & TURNING POINTS\n'
          'Major milestones shaping the Cold War era:\n'
          '- 1945-1947 (Origins & Containment): Yalta and Potsdam conferences divided postwar Europe into spheres of influence; George Kennan articulated containment, reinforced by the 1947 Truman Doctrine.\n'
          '- 1948-1949 (Berlin Airlift & NATO): After Stalin blockaded West Berlin, Allied aircraft flew over 277,000 supply sorties; Western allies established NATO in April 1949.\n'
          '- 1950-1955 (Asian Proxy Conflict & Warsaw Pact): The Korean War (1950-1953) hardened Cold War lines at the 38th Parallel; the USSR formed the Warsaw Pact in 1955 after West Germany joined NATO.\n'
          '- 1961-1962 (Berlin Wall & Cuban Missile Crisis): East Germany constructed the Berlin Wall in August 1961; in October 1962, the discovery of Soviet missiles in Cuba brought the world to the brink of nuclear war over 13 days before a diplomatic settlement.\n'
          '- 1969-1979 (Detente & Vietnam): Nuclear Non-Proliferation and SALT I (1972) eased arms tensions while the Vietnam War drained US resources until Saigon fell in 1975.\n'
          '- 1985-1991 (Reform & Dissolution): Mikhail Gorbachev introduced glasnost (openness) and perestroika (restructuring); Eastern European revolutions culminated in the fall of the Berlin Wall on November 9, 1989 and formal dissolution of the USSR on December 26, 1991.\n\n'
          'WORKED EXAMPLES & HISTORICAL ANALYSIS\n'
          'Example 1 (Berlin Airlift Logistics Scale):\n'
          'Between June 1948 and May 1949 (323 days), Allied cargo planes delivered roughly 2.3 million tons of coal, food, and medicine across 277,500 flights to West Berlin.\n'
          'Step 1: Compute average cargo per flight: 2,300,000 tons / 277,500 flights ≈ 8.29 tons per sortie.\n'
          'Step 2: Compute average flights per day: 277,500 / 323 days ≈ 859 flights daily.\n'
          'Historical takeaway: Continuous industrial airlift capability forced Stalin to lift the land blockade without firing a shot.\n\n'
          'Example 2 (Cuban Missile Crisis Resolution Mechanics):\n'
          'Examine the 13-day standoff of October 1962:\n'
          'Step 1: US reconnaissance spotted SS-4 medium-range ballistic missiles under construction in Cuba.\n'
          'Step 2: President Kennedy imposed a naval "quarantine" rather than immediate airstrikes to preserve diplomatic time.\n'
          'Step 3: Secret back-channel talks exchanged a public US pledge not to invade Cuba (and a private commitment to withdraw US Jupiter missiles from Turkey) for Soviet dismantling of Cuban missiles.\n\n'
          'Example 3 (Comparing Containment in Korea vs. Marshall Aid in Europe):\n'
          'Step 1: The 1948 Marshall Plan invested over 13 billion dollars to rebuild Western European economies and undercut domestic communist parties.\n'
          'Step 2: In Korea (1950-1953), military intervention by UN coalition forces restored the pre-war 38th Parallel armistice line.\n\n'
          'COMMON MISTAKES TO AVOID\n'
          '1. Confusing the 1948 Berlin Blockade with the 1961 Berlin Wall: the blockade closed western supply corridors in 1948, whereas the physical concrete wall went up in 1961 to halt East German emigration.\n'
          '2. Assuming the USSR collapsed due to a single military battle: economic stagnation, Afghan war strain, and 1980s political reforms dissolved the union peacefully from within.\n'
          '3. Thinking Cold War rivalry stayed confined to Europe: proxy conflicts spanned Asia, Latin America, Africa, and space exploration.\n\n'
          'QUICK SUMMARY\n'
          'From postwar containment and the Berlin Airlift through the 1962 Cuban Missile Crisis and 1970s detente, Cold War tensions persisted until 1989-1991 reforms toppled the Berlin Wall and dissolved the Soviet Union.',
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
