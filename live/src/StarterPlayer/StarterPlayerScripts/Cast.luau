-- Client-only rigid attachments. Gameplay, ownership and hitboxes belong to the original actor.
local Cast={}
local humanoid={"Body","Leg.L","Leg.R","Arm.L","Arm.R","Head"}
local hound={"Body","Hind.L","Hind.R","Fore.L","Fore.R","Head","Tail"}
local archer={"Body","Leg.L","Leg.R","Arm.L","Arm.R","Head","String.Top","String.Bottom"}
local water={"Body","Arm.L","Arm.R","Head","Surge"}
local sockets={
    ["H00J_Arm.L"]={["Grip"]={-0.703,-0.442,-0.841},["StaffTip"]={-1.322,3.136,-0.841},["Butt"]={-0.257,-2.962,-0.841}},
    ["H00J_Arm.R"]={["OffHand"]={0.715,-1.054,-0.733}},
    ["H00J_Head"]={["Gaze"]={-0,0.74,-0.819},["HatTip"]={1.183,2.179,0}},
    ["U002_Arm.L"]={["Grip"]={-0.681,-1.186,-0.696},["Tip"]={-1.85,0.934,-0.696},["Pommel"]={-0.423,-1.586,-0.696}},
    ["U002_Arm.R"]={["OffHand"]={0.673,-1.191,-0.554}},
    ["U002_Head"]={["Gaze"]={-0,0.74,-0.942},["Crown"]={-0,2.227,0}},
    ["efon_Arm.L"]={["Strike.L"]={-0.688,-1.94,-0.493}},
    ["efon_Arm.R"]={["Strike.R"]={0.688,-1.94,-0.493}},
    ["efon_Body"]={["Knot"]={-0,2.137,-0.933}},
    ["efon_Head"]={["Sprout"]={-0.612,2.325,0}},
    ["efon_Leg.L"]={["Root.L"]={-0.176,-1.878,0}},
    ["efon_Leg.R"]={["Root.R"]={0.176,-1.878,0}},
    ["ehpr_Arm.L"]={["Grip"]={-0.901,-0.142,-1.033}},
    ["ehpr_Arm.R"]={["ArrowTip"]={-3.633,-0.034,-1.374},["Nock"]={-0.174,-0.034,-1.374}},
    ["ehpr_Body"]={["Beak"]={-0,1.879,-3.139},["Wing.L"]={-3.668,4.773,0.946},["Wing.R"]={3.668,4.773,0.946}},
    ["hmpr_Arm.L"]={["Grip"]={-0.684,-0.598,-0.885},["StaffTip"]={-1.247,2.781,-0.885},["Lantern"]={-1.099,1.347,-0.885}},
    ["hmpr_Arm.R"]={["Spell"]={0.637,-1.089,-1.177}},
    ["hmpr_Body"]={["Buckle"]={-0,2.441,-0.74}},
    ["hmtm_Head"]={["Breech"]={-0,-0.591162,0.354146},["Muzzle"]={-0,2.648646,-1.586718},["Pivot"]={-0,0,0}},
    ["hmtm_Body"]={["Gunner"]={2.521,4.933,0.69},["Loader"]={-2.319,2.47,-0.614},["Tail"]={-0,1.161,1.964}},
    ["h009_Head"]={["Breech"]={-0,-0.591162,0.354146},["Muzzle"]={-0,2.648646,-1.586718},["Pivot"]={-0,0,0}},
    ["h009_Body"]={["Gunner"]={2.521,4.933,0.69},["Loader"]={-2.319,2.47,-0.614},["Tail"]={-0,1.161,1.964}},
    ["ogru_Arm.L"]={["Grip"]={-0.715,-1.474,-1.019},["Pommel"]={0.355368,-3.812857,-1.019},["Strike"]={-0.501972,1.721546,-1.019}},
    ["ogru_Arm.R"]={["Palm"]={0.599,-2.01,-1.022}},
    ["ogru_Head"]={["Crown"]={-0,1.556,0}},
    ["nhea_Arm.R"]={["Grip"]={-0.086924,-0.496956,-1.470538},["Muzzle"]={-5.413518,-0.106142,-2.959991},["Scope"]={-3.813712,0.626272,-2.512644},["SupportGrip"]={-2.519822,-0.499318,-2.150839}},
    ["nhea_Head"]={["Crown"]={-0,1.821,0}},
    ["nhea_Body"]={["Pack"]={-0,3.044,0.782}},
    ["n00F_Arm.L"]={["Grip"]={-0.715,-1.474,-1.019},["Pommel"]={0.355368,-3.812857,-1.019},["Strike"]={-0.601299,1.643108,-1.019}},
    ["n00F_Arm.R"]={["Palm"]={0.599,-2.01,-1.022}},
    ["n00F_Head"]={["Crown"]={-0,1.556,0}},
    ["e007_Arm.L"]={["BowBottom"]={-0.15,-3.37,-1.06},["BowTop"]={-0.93,1.99,-1.06},["Grip"]={-0.83,-0.79,-1.06},["Nock"]={-0.526,-0.79,-1.06}},
    ["e007_Arm.R"]={["OffHand"]={0.46,-1.44,-0.64}},
    ["e007_Body"]={["Quiver"]={1.43,4.36,0.69}},
    ["e008_Arm.L"]={["BowBottom"]={-0.15,-3.37,-1.06},["BowTop"]={-0.93,1.99,-1.06},["Grip"]={-0.83,-0.79,-1.06},["Nock"]={-0.526,-0.79,-1.06}},
    ["e008_Arm.R"]={["OffHand"]={0.46,-1.44,-0.64}},
    ["e008_Body"]={["Quiver"]={1.43,4.36,0.69}},
    ["e009_Arm.L"]={["BowBottom"]={-0.15,-3.37,-1.06},["BowTop"]={-0.93,1.99,-1.06},["Grip"]={-0.83,-0.79,-1.06},["Nock"]={-0.526,-0.79,-1.06}},
    ["e009_Arm.R"]={["OffHand"]={0.46,-1.44,-0.64}},
    ["e009_Body"]={["Quiver"]={1.43,4.36,0.69}},
    ["o00G_Arm.L"]={["Butt"]={-0.361,-3.283,-1.09},["Grip"]={-0.901,-0.691,-1.09},["StaffTip"]={-0.85,2.911,-1.09}},
    ["o00G_Arm.R"]={["OffHand"]={0.702,-1.358,-0.811}},
    ["o00G_Head"]={["Gaze"]={-0,0.866,-0.867}},
    ["o00G_Body"]={["Charm"]={-0,2.513,-1.041}},
    ["o00I_Arm.L"]={["Butt"]={-0.361,-3.283,-1.09},["Grip"]={-0.901,-0.691,-1.09},["StaffTip"]={-0.85,2.911,-1.09}},
    ["o00I_Arm.R"]={["OffHand"]={0.702,-1.358,-0.811}},
    ["o00I_Head"]={["Gaze"]={-0,0.866,-0.867}},
    ["o00I_Body"]={["Charm"]={-0,2.513,-1.041}},
    ["uban_Arm.L"]={["Butt"]={-0.361,-3.283,-1.09},["Grip"]={-0.901,-0.691,-1.09},["StaffTip"]={-1.623,2.846,-1.086}},
    ["uban_Arm.R"]={["OffHand"]={0.702,-1.358,-0.811}},
    ["uban_Head"]={["Gaze"]={-0,0.866,-0.867}},
    ["uban_Body"]={["Charm"]={-0,2.513,-1.041}},
    ["u004_Arm.L"]={["Butt"]={-0.361,-3.283,-1.09},["Grip"]={-0.901,-0.691,-1.09},["StaffTip"]={-1.613,3.07,-1.089}},
    ["u004_Arm.R"]={["OffHand"]={0.702,-1.358,-0.811}},
    ["u004_Head"]={["Gaze"]={-0,0.866,-0.867}},
    ["u004_Body"]={["Charm"]={-0,2.513,-1.041}},
    ["n00A_Arm.L"]={["Butt"]={-0.361,-3.283,-1.09},["Grip"]={-0.901,-0.691,-1.09},["StaffTip"]={-1.481,2.869,-1.177}},
    ["n00A_Arm.R"]={["OffHand"]={0.702,-1.358,-0.811}},
    ["n00A_Head"]={["Gaze"]={-0,0.866,-0.867}},
    ["n00A_Body"]={["Charm"]={-0,2.513,-1.041}},
    ["n00H_Arm.L"]={["Butt"]={-0.361,-3.283,-1.09},["Grip"]={-0.901,-0.691,-1.09},["StaffTip"]={-1.481,3.122,-1.177}},
    ["n00H_Arm.R"]={["OffHand"]={0.702,-1.358,-0.811}},
    ["n00H_Head"]={["Gaze"]={-0,0.866,-0.867}},
    ["n00H_Body"]={["Charm"]={-0,2.513,-1.041}},
    ["ohwd_Arm.L"]={["Bud.L"]={-1.083,0.448,0}},
    ["ohwd_Arm.R"]={["Bud.R"]={1.083,0.448,0}},
    ["ohwd_Head"]={["Pulse"]={-0,1.015,0},["Tip"]={-0,2.115,0}},
    ["ohwd_Body"]={["Heal"]={-0,2.022,-1.35},["Root"]={-0,0,0}},
    ["hrif_Arm.L"]={["Claw.L"]={-0.191,-2.144,-1.596}},
    ["hrif_Arm.R"]={["Claw.R"]={0.191,-2.144,-1.596}},
    ["hrif_Head"]={["Bite"]={-0,-0.038,-2.45},["Fang.L"]={-0.527,-0.494,-2.303},["Fang.R"]={0.527,-0.494,-2.303}},
    ["hrif_Body"]={["Tail"]={-0,2.592,4.036}},
    ["h00A_Arm.L"]={["Claw.L"]={-0.191,-2.144,-1.596}},
    ["h00A_Arm.R"]={["Claw.R"]={0.191,-2.144,-1.596}},
    ["h00A_Head"]={["Bite"]={-0,-0.038,-2.45},["Fang.L"]={-0.527,-1.288,-2.303},["Fang.R"]={0.527,-1.288,-2.303}},
    ["h00A_Body"]={["Tail"]={-0,2.592,4.036}},
    ["h00I_Arm.L"]={["Claw.L"]={-0.191,-2.144,-1.596}},
    ["h00I_Arm.R"]={["Claw.R"]={0.191,-2.144,-1.596}},
    ["h00I_Head"]={["Bite"]={-0,-0.459,-2.011},["Crest"]={-0,1.383,-0.726}},
    ["h00I_Body"]={["Spine"]={-0,5.765,0.181},["Tail"]={-0,0.511,4.137}},
    ["h00K_Arm.L"]={["Claw.L"]={-0.191,-2.144,-1.596}},
    ["h00K_Arm.R"]={["Claw.R"]={0.191,-2.144,-1.596}},
    ["h00K_Head"]={["Bite"]={-0,-0.459,-2.011},["Crest"]={-0,1.383,-0.726}},
    ["h00K_Body"]={["Spine"]={-0,5.765,0.181},["Tail"]={-0,0.511,4.137}},
    ["osw2_Arm.L"]={["Claw.L"]={-0.121,-1.953,-1.529}},
    ["osw2_Arm.R"]={["Claw.R"]={0.121,-1.953,-1.529}},
    ["osw2_Head"]={["Bite"]={-0,0.257,-1.918}},
    ["osw2_Body"]={["Chest"]={-0,2.1,-1.85},["Tail"]={-0,3.316,3.704}},
    ["osw3_Arm.L"]={["Claw.L"]={-0.121,-1.953,-1.529}},
    ["osw3_Arm.R"]={["Claw.R"]={0.121,-1.953,-1.529}},
    ["osw3_Head"]={["Bite"]={-0,0.257,-1.918}},
    ["osw3_Body"]={["Chest"]={-0,2.1,-1.85},["Tail"]={-0,3.316,3.704}},
    ["E002_Arm.L"]={["Claw.L"]={-1.077,-2.637,-1.636}},
    ["E002_Arm.R"]={["Claw.R"]={1.077,-2.637,-1.636}},
    ["E002_Head"]={["Bite"]={-0,0.157,-1.787}},
    ["E002_Body"]={["Belt"]={-0,2.633,-0.972},["Chest"]={-0,4.263,-1.082},["Tail"]={-1.937,1.691,2.489}},
    ["nbal_Arm.L"]={["Strike.L"]={-0.876,-1.421,-2.412}},
    ["nbal_Arm.R"]={["Strike.R"]={0.876,-1.421,-2.412}},
    ["nbal_Head"]={["Fang.L"]={-0.433,-1.344,-2.111},["Fang.R"]={0.433,-1.344,-2.111}},
    ["nbal_Leg.L"]={["Hind.L"]={-1.864,-1.421,2.163}},
    ["nbal_Leg.R"]={["Hind.R"]={1.864,-1.421,2.163}},
    ["nbal_Body"]={["Web"]={-0,2.371,3.078}},
    ["nfel_Arm.L"]={["Strike.L"]={-0.876,-1.421,-2.412}},
    ["nfel_Arm.R"]={["Strike.R"]={0.876,-1.421,-2.412}},
    ["nfel_Head"]={["Fang.L"]={-0.433,-1.344,-2.111},["Fang.R"]={0.433,-1.344,-2.111}},
    ["nfel_Leg.L"]={["Hind.L"]={-1.864,-1.421,2.163}},
    ["nfel_Leg.R"]={["Hind.R"]={1.864,-1.421,2.163}},
    ["nfel_Body"]={["Web"]={-0,2.371,3.078}},
    ["ugar_Arm.L"]={["WingTip.L"]={-3.188,2.282,0.231}},
    ["ugar_Arm.R"]={["WingTip.R"]={3.188,2.282,0.231}},
    ["ugar_Head"]={["Bite"]={-0,-0.293,-1.917}},
    ["ugar_Leg.L"]={["Claw.L"]={-0.895,-2.086,-2.341}},
    ["ugar_Leg.R"]={["Claw.R"]={0.895,-2.086,-2.341}},
    ["ugar_Body"]={["Chest"]={-0,2.843,-0.8}},
    ["ugrm_Arm.L"]={["WingTip.L"]={-0.572,-2.746,-2.486}},
    ["ugrm_Arm.R"]={["WingTip.R"]={0.572,-2.746,-2.486}},
    ["ugrm_Head"]={["Bite"]={-0,-0.293,-1.917}},
    ["ugrm_Leg.L"]={["Claw.L"]={0.412,-1.999,-1.739}},
    ["ugrm_Leg.R"]={["Claw.R"]={-0.412,-1.999,-1.739}},
    ["ugrm_Body"]={["Chest"]={-0,2.843,-0.8}},
    ["nrvi_Arm.L"]={["Claw.L"]={-0.893,-1.221,-1.146}},
    ["nrvi_Arm.R"]={["Claw.R"]={0.893,-1.221,-1.146}},
    ["nrvi_Head"]={["Bite"]={-0,-0.636,-2.364}},
    ["nrvi_Leg.L"]={["Haunch.L"]={-0.866,-0.607,-0.088}},
    ["nrvi_Leg.R"]={["Haunch.R"]={0.866,-0.607,-0.088}},
    ["nrvi_Body"]={["Fire"]={-0.832,4.208,3.883},["Tail"]={-1.223,2.441,3.684}},
    ["hwt2_Arm.L"]={["Strike.L"]={-1.301,-1.111,-2.066}},
    ["hwt2_Arm.R"]={["Strike.R"]={1.301,-1.111,-2.066}},
    ["hwt2_Head"]={["Crest"]={0.65,3.112,-0.3}},
    ["hwt2_Body"]={["Chest"]={-0,3.746,-1.119},["Surge"]={-0,1.756,0}},
    ["hwt3_Arm.L"]={["Strike.L"]={-1.301,-1.111,-2.066},["Trident"]={-1.381,3.562,0.397}},
    ["hwt3_Arm.R"]={["Strike.R"]={1.301,-1.111,-2.066}},
    ["hwt3_Head"]={["Crest"]={-0,3.6,-0.907}},
    ["hwt3_Body"]={["Chest"]={-0,3.746,-1.119},["Surge"]={-0,1.756,0}},
    ["ninf_Arm.L"]={["Strike.L"]={-1.084,-2.449,-1.914}},
    ["ninf_Arm.R"]={["Strike.R"]={1.084,-2.449,-1.914}},
    ["ninf_Head"]={["Crown"]={-0,2.536,1.537}},
    ["ninf_Leg.L"]={["Stomp.L"]={-0.259,-2.242,-1.169}},
    ["ninf_Leg.R"]={["Stomp.R"]={0.259,-2.242,-1.169}},
    ["ninf_Body"]={["Core"]={-0,4.53,-1.027}},
    ["uC20_Arm.L"]={["Grip.L"]={-1.183,-1.664,-0.849},["Tip.L"]={-2.614,-3.252,-0.849}},
    ["uC20_Arm.R"]={["Grip.R"]={1.183,-1.664,-0.849},["Tip.R"]={2.614,-3.252,-0.849}},
    ["uC20_Head"]={["Hood"]={-0.119,2.232,0.064}},
    ["uC20_Body"]={["Belt"]={-0,2.598,-0.921}},
    ["hkni_Arm.L"]={["Butt"]={0.236,-2.064,-1.026},["Grip"]={-0.552,-0.872,-1.026},["Tip"]={-3.008,2.841,-1.026}},
    ["hkni_Arm.R"]={["OffHand"]={0.656,-1.422,-0.861}},
    ["hkni_Head"]={["Crest"]={0.336,2.54,0.054}},
    ["uC21_Arm.L"]={["Butt"]={0.236,-2.064,-1.026},["Grip"]={-0.552,-0.872,-1.026},["Tip"]={-3.008,2.841,-1.026}},
    ["uC21_Arm.R"]={["OffHand"]={0.656,-1.422,-0.861}},
    ["uC21_Head"]={["Crest"]={0.336,2.54,0.054}},
    ["u000_Arm.L"]={["Grip"]={-0.856,-0.831,-1.011},["StaffTip"]={-1.588,2.67,-1.011},["Sun"]={-1.425,1.339,-1.011}},
    ["u000_Arm.R"]={["Spell"]={0.847,-1.314,-1.297}},
    ["u000_Body"]={["Clasp"]={-0,3.013,-0.962}},
    ["uaco_Arm.L"]={["Crescent"]={-2.261,1.529,-1.011},["Grip"]={-0.856,-0.831,-1.011},["StaffTip"]={-0.781,2.124,-1.011}},
    ["uaco_Arm.R"]={["Spell"]={0.847,-1.314,-1.299}},
    ["uaco_Body"]={["Clasp"]={-0,3.679,-0.963}},
    ["hmtt_Head"]={["Crest"]={-0,1.325,-1.587},["RamFace"]={-0,0.267,-2.532},["Strike"]={-0,-0.125,-2.869}},
    ["hmtt_Body"]={["Axle"]={-0,1.015,-1.612},["Tail"]={-0,1.165,2.637}},
    ["h006_Head"]={["Crest"]={-0,1.325,-1.587},["RamFace"]={-0,0.267,-2.532},["Strike"]={-0,-0.125,-2.869}},
    ["h006_Body"]={["Axle"]={-0,1.015,-1.612},["Tail"]={-0,1.165,2.637}},
    ["nass_Arm.L"]={["Grip.L"]={-1.221,-0.496,-0.943},["Tip.L"]={-1.791,1.325,-0.943}},
    ["nass_Arm.R"]={["Grip.R"]={1.196,-1.135,-0.948},["Tip.R"]={3.003,-1.747,-0.948}},
    ["nass_Head"]={["Hood"]={-0.119,2.232,0.064}},
    ["nass_Body"]={["Belt"]={-0,2.598,-0.921}},
    ["ohun_Arm.L"]={["Grip.L"]={-1.281,-0.385,-0.949},["Tip.L"]={-1.851,1.436,-0.949}},
    ["ohun_Arm.R"]={["Grip.R"]={1.281,-0.385,-0.949},["Tip.R"]={1.851,1.436,-0.949}},
    ["ohun_Head"]={["Hood"]={-0.119,2.232,0.064}},
    ["ohun_Body"]={["Belt"]={-0,2.598,-0.921}},
    ["h00E_Arm.R"]={["Grip"]={-0.408,-0.765,-1.438},["Muzzle"]={-4.515,-1.153,-3.163},["String"]={-2.002,-1.022,-2.107},["SupportGrip"]={-2.194,-1.053,-2.188}},
    ["h00E_Head"]={["Crown"]={-0,1.54,-0.142}},
    ["h00E_Body"]={["Chest"]={-0,3.878,-0.971}},
    ["h00L_Arm.R"]={["Grip"]={-0.408,-0.765,-1.438},["Muzzle"]={-4.515,-1.153,-3.163},["String"]={-2.002,-1.022,-2.107},["SupportGrip"]={-2.194,-1.053,-2.188}},
    ["h00L_Head"]={["Crown"]={-0,1.54,-0.142}},
    ["h00L_Body"]={["Chest"]={-0,3.878,-0.971}},
    ["h00N_Arm.L"]={["Butt"]={0.236,-2.064,-1.026},["Grip"]={-0.552,-0.872,-1.026},["Tip"]={-3.24,3.191,-1.026}},
    ["h00N_Arm.R"]={["OffHand"]={0.656,-1.422,-0.861}},
    ["h00N_Head"]={["Crest"]={-0,2.853,-0.042}},
    ["h00O_Arm.L"]={["Butt"]={0.236,-2.064,-1.026},["Grip"]={-0.552,-0.872,-1.026},["Tip"]={-3.24,3.191,-1.026}},
    ["h00O_Arm.R"]={["OffHand"]={0.656,-1.422,-0.861}},
    ["h00O_Head"]={["Crest"]={-0,2.878,0.259}},
    ["n004_Arm.L"]={["Fist.L"]={-1.427,-3.178,-1.508}},
    ["n004_Arm.R"]={["Fist.R"]={1.427,-3.178,-1.508}},
    ["n004_Head"]={["Brow"]={-0,1.073,-0.99}},
    ["n004_Body"]={["Ground"]={-0,0,0},["Heart"]={-0,4.097,-1.499}},
    ["n003_Arm.L"]={["Fist.L"]={-1.427,-3.178,-1.508}},
    ["n003_Arm.R"]={["Fist.R"]={1.427,-3.178,-1.508}},
    ["n003_Head"]={["Brow"]={-0,1.073,-0.99}},
    ["n003_Body"]={["Ground"]={-0,0,0},["Heart"]={-0,4.097,-1.499}},
    ["earc_Arm.L"]={["BowBottom"]={-0.15,-3.37,-1.06},["BowTop"]={-0.93,1.99,-1.06},["Grip"]={-0.83,-0.79,-1.06},["Nock"]={-0.526,-0.79,-1.06}},
    ["earc_Arm.R"]={["OffHand"]={0.46,-1.44,-0.64}},
    ["earc_Body"]={["Quiver"]={1.43,4.36,0.69}},
    ["e005_Arm.L"]={["BowBottom"]={-0.15,-3.37,-1.06},["BowTop"]={-0.93,1.99,-1.06},["Grip"]={-0.83,-0.79,-1.06},["Nock"]={-0.526,-0.79,-1.06}},
    ["e005_Arm.R"]={["OffHand"]={0.46,-1.44,-0.64}},
    ["e005_Body"]={["Quiver"]={1.43,4.36,0.69}},
    ["e004_Arm.L"]={["BowBottom"]={-0.15,-3.37,-1.06},["BowTop"]={-0.93,1.99,-1.06},["Grip"]={-0.83,-0.79,-1.06},["Nock"]={-0.526,-0.79,-1.06}},
    ["e004_Arm.R"]={["OffHand"]={0.46,-1.44,-0.64}},
    ["e004_Body"]={["Quiver"]={1.43,4.36,0.69}},
    ["opeo_Arm.L"]={["Grip"]={-0.935,-0.464,-0.804},["Strike"]={-1.477,0.988,-0.947}},
    ["opeo_Arm.R"]={["Palm"]={0.67,-1.497,-0.751}},
    ["opeo_Head"]={["Crown"]={-0,1.941,0}},
    ["opeo_Body"]={["Belt"]={-0,2.443,-0.827}},
    ["o006_Arm.L"]={["Grip"]={-0.753,-1.031,-0.73},["Strike"]={-2.304,1.026,0.165}},
    ["o006_Arm.R"]={["Palm"]={0.67,-1.497,-0.751}},
    ["o006_Head"]={["Crown"]={-0,1.941,0}},
    ["o006_Body"]={["Belt"]={-0,2.443,-0.827}},
    ["esen_Arm.L"]={["LeftGrip"]={-0.767,-1.27,-0.98},["LeftTip"]={-2.80778,0.361412,-0.98}},
    ["esen_Arm.R"]={["RightGrip"]={0.767,-1.27,-0.98},["RightTip"]={-1.171741,-2.21804,-0.98}},
    ["esen_Head"]={["Crown"]={-0,2.058,0}},
    ["esen_Body"]={["Cloak"]={-0,3.932,0.622}},
    ["uC19_Arm.L"]={["ShieldBoss"]={-0.569,-1.226,-1.65}},
    ["uC19_Arm.R"]={["SwordGrip"]={0.692,-1.426,-0.93},["SwordTip"]={1.714427,1.35545,-0.93}},
    ["uC19_Head"]={["Crown"]={-0,2.2,0}},
    ["uC19_Body"]={["Cape"]={-0,4.1,0.7}},
    ["eC17_Arm.L"]={["Fist.L"]={-1.263,-3.183,-1.57},["Shoulder.L"]={-0.553,0.501,-0.73}},
    ["eC17_Arm.R"]={["Fist.R"]={1.263,-3.183,-1.57},["Shoulder.R"]={0.553,0.501,-0.73}},
    ["eC17_Head"]={["Crest"]={-0,1.186,-0.831}},
    ["eC17_Body"]={["Heart"]={-0,4.387,-1.513}},
    ["uC18_Arm.L"]={["Fist.L"]={-1.263,-3.183,-1.57},["Shoulder.L"]={-0.553,0.501,-0.73}},
    ["uC18_Arm.R"]={["Fist.R"]={1.263,-3.183,-1.57},["Shoulder.R"]={0.553,0.501,-0.73}},
    ["uC18_Head"]={["Crest"]={-0,1.186,-0.831}},
    ["uC18_Body"]={["Heart"]={-0,4.387,-1.513}},
    ["E00A_Arm.L"]={["ArrowTip"]={-3.083,0.069,-1.59},["BowBottom"]={-0.138,-2.802,-1.411},["BowTop"]={-0.138,2.424,-1.411},["Grip"]={-1.443,-0.163,-1.36},["Nock"]={-0.138,0.069,-1.59}},
    ["E00A_Body"]={["Cowl"]={-0,4.273,-1.239},["Quiver"]={1.8,5.13,0.62}},
    ["E00C_Arm.L"]={["BowBottom"]={-0.838,-3.607,-1.64},["BowTop"]={-0.838,2.073,-1.64},["Grip"]={-1.363,-0.767,-1.502}},
    ["E00C_Arm.R"]={["ArrowTip"]={-5.547,-1.091,-1.91},["Nock"]={-0.985,-0.466,-1.91}},
    ["E00C_Body"]={["Brooch"]={-0,4.304,-1.145}},
    ["E00D_Arm.L"]={["BladeTip"]={-2.248555,0.828713,-0.876},["Grip"]={-0.796,-1.185,-0.876}},
    ["E00D_Arm.R"]={["Cast"]={0.776,-1.383,-1.268}},
    ["E00D_Head"]={["Crown"]={-0,1.604,0}},
    ["E00D_Body"]={["Wing.L"]={-0.829,3.942,0.715},["Wing.R"]={0.829,3.942,0.715}},
    ["Edem_Arm.L"]={["BladeTip"]={-2.562,2.922,-1.151},["Grip"]={-1.141,-1.382,-1.151},["Pommel"]={-0.689,-2.248,-1.151}},
    ["Edem_Arm.R"]={["OffHand"]={0.893,-1.496,-1.161}},
    ["Edem_Head"]={["Crest"]={-0.102,2.671,-0.113}},
    ["Edem_Body"]={["Vortex"]={-0,3.779,-1.313}},
    ["H00R_Arm.L"]={["AxeCore"]={-1.532,0.912,-1.348},["AxeEdge"]={-3.116,0.215,-1.16},["Grip"]={-0.652,-1.088,-1.16}},
    ["H00R_Arm.R"]={["OffHand"]={0.97,-1.326,-1.117}},
    ["H00R_Head"]={["Crown.L"]={-1.348,2.796,0.201},["Crown.R"]={1.348,2.796,0.201},["Gaze"]={-0,0.752,-1.01}},
    ["HC23_Arm.L"]={["Grip"]={-1.139,-0.931,-1.15},["Pommel"]={-0.86,-1.991,-1.15},["Star"]={-1.774,1.469,-1.847}},
    ["HC23_Arm.R"]={["OffHand"]={0.931,-1.666,-1.116}},
    ["HC23_Head"]={["Crown"]={-0.193,2.671,-0.218}},
    ["HC30_Arm.L"]={["Grip"]={-0.811,-0.991,-1.21},["Lotus"]={-1.491,2.242,-1.21},["StaffTip"]={-1.633,3.255,-1.21}},
    ["HC30_Arm.R"]={["Spell"]={0.867,-1.516,-1.45}},
    ["HC30_Head"]={["Hat"]={0.407,3.084,0}},
    ["HC30_Body"]={["Buckle"]={-0,2.752,-0.973}},
    ["O00D_Arm.L"]={["Grip"]={-0.976,-0.368,-1.063},["Mirror"]={-1.589,1.688,-1.063},["StaffTip"]={-1.767,2.798,-1.264}},
    ["O00D_Arm.R"]={["Spell"]={0.92,-0.625,-1.268}},
    ["O00D_Head"]={["Horn.L"]={-1.263,3.207,0.079},["Horn.R"]={1.263,3.207,0.079}},
    ["O00D_Body"]={["Pendant"]={-0,2.747,-1.019}},
    ["OC26_Arm.L"]={["Grip"]={-0.657,-1.358,-1.093},["Hammer"]={-1.569,1.194,-1.093},["Pommel"]={-0.308,-2.333,-1.093}},
    ["OC26_Head"]={["Mane"]={-0,2.14,-0.504}},
    ["OC26_Body"]={["Seal"]={-0,2.956,-1.296}},
    ["UC07_Arm.L"]={["Grip"]={-0.738,-0.639,-1.102},["StaffTip"]={-1.679,3.34,-1.102},["Star"]={-1.462,2.192,-1.102}},
    ["UC07_Arm.R"]={["Spell"]={0.874,-0.912,-1.493}},
    ["UC07_Head"]={["Moon"]={0.243,2.257,-0.842}},
    ["UC07_Body"]={["Collar"]={-0,4.169,-1.019}},
    ["UC13_Arm.L"]={["Grip"]={-0.668,-1.414,-1.21},["Hammer"]={-1.839,1.163,-1.21},["Impact"]={-3.13,0.575,-1.21}},
    ["UC13_Head"]={["Brow"]={-0,0.981,-1.02}},
    ["UC13_Body"]={["Clasp"]={-0,4.09,-1.16}},
    ["Udre_Arm.L"]={["Blade"]={-2.181,0.637,-1.21},["Grip"]={-0.668,-1.414,-1.21},["Tip"]={-3.504,2.41,-1.21}},
    ["Udre_Head"]={["Brow"]={-0,0.981,-1.02}},
    ["Udre_Body"]={["Clasp"]={-0,4.09,-1.16}},
    ["EC36_Arm.L"]={["Edge"]={-2.139,0.393,-1.307},["Grip"]={-0.597,-1.682,-1.307},["Tip"]={-2.799,2.051,-1.307}},
    ["EC36_Head"]={["Cowl"]={-0,1.824,-1.146}},
    ["EC36_Body"]={["Mantle"]={-0,4.526,0.796}},
    ["HC08_Arm.L"]={["ArrowTip"]={-2.925,-0.452,-1.663},["BowBottom"]={0.988,-3.304,-1.453},["BowTop"]={-0.794,2.226,-1.453},["Grip"]={-1.135,-0.46,-1.392},["Nock"]={0.097,-0.452,-1.663}},
    ["HC08_Head"]={["Crown"]={-0,1.516,-1.312}},
    ["HC08_Body"]={["Quiver"]={1.8,5.13,0.62}},
    ["O009_Arm.L"]={["Grip"]={-0.588,-0.693,-1.136},["Muzzle"]={-2.111969,0.541036,-2.365294}},
    ["O009_Arm.R"]={["Palm"]={0.712,-1.647,-0.948}},
    ["O009_Head"]={["Crown"]={-0,2.418,0}},
    ["O009_Body"]={["Cape"]={-0,4.299,0.707}},
    ["O00C_Arm.R"]={["Coil"]={-4.98694,0.733247,-1.472},["Grip"]={0.259,-0.861,-1.368},["Muzzle"]={-5.65236,0.868368,-1.472},["SupportGrip"]={-3.113,-0.174,-1.368}},
    ["O00C_Head"]={["Crown"]={-0,2.253,0}},
    ["O00C_Body"]={["Pack"]={-0,4.013,1.424}},
    ["OC03_Arm.L"]={["BladeTip"]={-2.744,3.05,-1.191},["Grip"]={-1.019,-1.5,-1.191},["Pommel"]={-0.691,-2.366,-1.191}},
    ["OC03_Arm.R"]={["OffHand"]={0.886,-1.593,-0.881}},
    ["OC03_Head"]={["Brow"]={-0,1.523,-1.182}},
    ["OC03_Body"]={["Buckle"]={-0,2.963,-1.201}},
    ["OC04_Arm.L"]={["Grip"]={-0.815,-1.069,-1.083},["StaffTip"]={-1.895,3.259,-1.083}},
    ["OC04_Arm.R"]={["Spell"]={0.651,-1.439,-1.345}},
    ["OC04_Body"]={["Buckle"]={-0,2.786,-0.958},["Cape"]={-0,4.019,0.539},["Collar"]={-0,3.837,-0.862}},
    ["OC32_Arm.L"]={["Grip"]={-0.815,-1.069,-1.083},["Lantern"]={-2.347,-2.413,-1.083},["StaffTip"]={-1.606,3.273,-1.083}},
    ["OC32_Arm.R"]={["Spell"]={0.651,-1.439,-1.345}},
    ["OC32_Body"]={["Buckle"]={-0,2.786,-0.958},["Cape"]={-0,4.019,0.539},["Collar"]={-0,3.837,-0.862}},
    ["OC35_Arm.L"]={["Edge"]={-2.199,0.393,-1.307},["Grip"]={-0.597,-1.682,-1.307},["Tip"]={-2.326,1.91,-1.307}},
    ["OC35_Head"]={["Cowl"]={-0,1.824,-1.146}},
    ["OC35_Body"]={["Mantle"]={-0,4.526,0.796}},
    ["U005_Arm.L"]={["Fist.L"]={-1.34,-2.746,-1.57}},
    ["U005_Arm.R"]={["Fist.R"]={1.34,-2.746,-1.57}},
    ["U005_Head"]={["Brow"]={-0,1.087,-0.966}},
    ["U005_Body"]={["Belt"]={-0,2.713,-1.126},["Heart"]={-0,4.12,-1.3}},
    ["U006_Arm.L"]={["Axe"]={-2.367,0.117,-1.43},["Grip"]={-1.186,-1.479,-1.43}},
    ["U006_Arm.R"]={["Fist.R"]={1.094,-2.913,-1.24}},
    ["U006_Head"]={["Brow"]={-0,1.017,-1.046}},
    ["U006_Body"]={["Belt"]={-0,2.916,-1.15}},
    ["UC09_Arm.L"]={["Grip"]={-1.063,-0.86,-1.127},["Maul"]={-1.873,1.39,-1.127},["Pommel"]={-0.666,-1.964,-1.127},["Strike"]={-2.743,1.077,-1.922}},
    ["UC09_Arm.R"]={["OffHand"]={0.818,-1.617,-1.038}},
    ["UC09_Head"]={["Horn.L"]={-1.076,2.629,-0.201},["Horn.R"]={1.076,2.629,-0.201}},
    ["UC28_Arm.L"]={["Grip"]={-1.224,-0.693,-1.176},["StaffTip"]={-2.102,3.001,-1.176}},
    ["UC28_Arm.R"]={["Spell"]={0.653,-1.491,-1.505}},
    ["UC28_Head"]={["Eyes"]={-0,0.866,-1.219}},
    ["UC28_Body"]={["Heart"]={-0,4.163,-1.136},["Web.L"]={-2.449,5.374,0.277},["Web.R"]={2.449,5.374,0.277}},
    ["E00B_Arm.L"]={["Fist.L"]={-1.34,-2.746,-1.57}},
    ["E00B_Arm.R"]={["Fist.R"]={1.34,-2.746,-1.57}},
    ["E00B_Head"]={["Brow"]={-0,1.087,-0.966}},
    ["E00B_Body"]={["Belt"]={-0,2.713,-1.126},["Heart"]={-0,4.12,-1.3}},
    ["EC01_Arm.L"]={["Palm"]={-0.822,-1.831,-0.734}},
    ["EC01_Arm.R"]={["Grip"]={0.786,-0.072,-1.643},["Hammer"]={0.70314,0.2459,-1.69028},["Muzzle"]={1.139268,2.32798,-2.932136}},
    ["EC01_Head"]={["Crown"]={-0,2.39,0}},
    ["EC01_Body"]={["Bandolier"]={-0,3.813,-0.982}},
    ["EC02_Arm.L"]={["Grip"]={-0.815,-1.069,-1.083},["StaffTip"]={-1.864,3.227,-1.083}},
    ["EC02_Arm.R"]={["Spell"]={0.651,-1.439,-1.345}},
    ["EC02_Body"]={["Buckle"]={-0,2.786,-0.958},["Cape"]={-0,4.019,0.539},["Collar"]={-0,3.837,-0.862}},
    ["EC11_Arm.L"]={["Fist.L"]={-1.34,-2.746,-1.57}},
    ["EC11_Arm.R"]={["Fist.R"]={1.34,-2.746,-1.57}},
    ["EC11_Head"]={["Brow"]={-0,1.087,-0.966}},
    ["EC11_Body"]={["Belt"]={-0,2.713,-1.126},["Heart"]={-0,4.12,-1.3}},
    ["EC14_Arm.L"]={["Grip"]={-1.054,-0.902,-0.948},["Muzzle"]={-2.313,1.396,-1.794},["StaffTip"]={-2.256,2.8,-0.772}},
    ["EC14_Arm.R"]={["Palm"]={0.686,-1.872,-0.863}},
    ["EC14_Head"]={["Crown"]={-0,1.836,0}},
    ["EC14_Body"]={["Pelt"]={1.623,4.785,-0.73}},
    ["EC29_Arm.L"]={["BladeTip"]={-2.728,3.01,-1.191},["Grip"]={-1.019,-1.5,-1.191},["Pommel"]={-0.691,-2.366,-1.191}},
    ["EC29_Arm.R"]={["OffHand"]={0.867,-1.711,-0.918}},
    ["EC29_Head"]={["Crest"]={-0,2.459,-1.016}},
    ["EC29_Body"]={["Star"]={-0,4.005,-1.195}},
    ["EC34_Arm.L"]={["BowBottom"]={-0.131,-3.603,-1.442},["BowTop"]={-0.431,1.656,-1.442},["Grip"]={-1.203,-1.103,-1.32},["Nock"]={-0.281,-0.972,-1.442}},
    ["EC34_Arm.R"]={["DrawHand"]={-0.923,-0.901,-1.67}},
    ["EC34_Body"]={["Quiver"]={1.8,5.13,0.62}},
    ["H00S_Arm.L"]={["Foot"]={0.02,-4.298,-1.046},["Grip"]={-0.674,-1.312,-1.046},["Headpiece"]={-1.424,1.913,-1.046}},
    ["H00S_Body"]={["Badge"]={-0,2.984,-1.157},["Mantle"]={-0,4.47,0.809}},
    ["H00U_Arm.L"]={["Grip"]={-0.815,-1.069,-1.083},["StaffTip"]={-1.741,3.066,-1.083}},
    ["H00U_Arm.R"]={["Spell"]={0.651,-1.439,-1.345}},
    ["H00U_Body"]={["Buckle"]={-0,2.786,-0.958},["Cape"]={-0,4.019,0.539},["Collar"]={-0,3.837,-0.862}},
    ["HC06_Arm.L"]={["Foot"]={0.02,-4.298,-1.046},["Grip"]={-0.674,-1.312,-1.046},["Headpiece"]={-1.424,1.913,-1.046}},
    ["HC06_Body"]={["Badge"]={-0,2.984,-1.157},["Mantle"]={-0,4.47,0.809}},
    ["HC24_Arm.L"]={["AxeEye"]={-1.968,1.381,-1.093},["Grip"]={-1.042,-0.724,-1.093},["Pommel"]={-0.389,-2.208,-1.093}},
    ["HC24_Arm.R"]={["OffHand"]={0.853,-1.568,-1.071}},
    ["HC24_Head"]={["Horn.L"]={-1.172,2.656,-0.081},["Horn.R"]={1.172,2.656,-0.081}},
    ["HC33_Arm.L"]={["BowBottom"]={-0.524,-3.626,-1.45},["BowTop"]={-0.524,2.138,-1.45},["Grip"]={-1.33,-0.833,-1.42}},
    ["HC33_Arm.R"]={["ArrowTip"]={-5.802,-0.9,-1.828},["Nock"]={-0.998,-0.634,-1.828}},
    ["HC33_Body"]={["Cowl"]={-0,4.33,-1.11}},
    ["H00P_Arm.L"]={["OffHand"]={-0.824,-1.62,-0.899}},
    ["H00P_Arm.R"]={["Grip"]={1.123,-1.5,-1.16},["Strike"]={2.405,0.525,-1.16}},
    ["H00P_Head"]={["Crest"]={0.495,2.66,-0.13}},
    ["H00P_Body"]={["Finial"]={-2.084,7.19,1.17}},
    ["O00A_Arm.L"]={["BladeTip"]={-3.099,-0.057,-1.17},["Grip"]={-1.115,-1.24,-1.17},["Root"]={-0.4,-3.44,-1.17}},
    ["O00A_Arm.R"]={["OffHand"]={0.865,-1.697,-0.855}},
    ["O00A_Head"]={["Hood"]={-0,1.994,-0.279}},
    ["HC10_Arm.L"]={["BladeTip"]={-2.476,2.818,-1.244},["Grip"]={-1.124,-1.493,-1.244},["Pommel"]={-0.802,-2.428,-1.244}},
    ["HC10_Arm.R"]={["OffHand"]={0.826,-1.634,-0.938}},
    ["HC10_Head"]={["Crest"]={0.602,2.676,-0.13}},
    ["Hamg_Arm.L"]={["Grip"]={-0.861,-1.036,-1.151},["StaffTip"]={-1.634,3.134,-1.151}},
    ["Hamg_Arm.R"]={["Spell"]={0.63,-1.275,-1.426}},
    ["Hamg_Body"]={["Brooch"]={-0,4.102,-1.083},["Phial"]={1.227,2.447,-1.226}},
    ["UC31_Arm.L"]={["AxeCore"]={-1.658,0.987,-1.21},["Grip"]={-0.668,-1.414,-1.21},["Tip"]={-1.407,2.547,-1.21}},
    ["UC31_Head"]={["Brow"]={-0,0.981,-1.02}},
    ["UC31_Body"]={["Clasp"]={-0,4.09,-1.16}},
    ["Otch_Arm.L"]={["Grip"]={-0.657,-1.358,-1.093},["Maul"]={-1.569,1.194,-1.093},["Pommel"]={-0.308,-2.333,-1.093}},
    ["Otch_Head"]={["Crown"]={-0,2.026,-0.938}},
    ["Otch_Body"]={["Seal"]={-0,2.956,-1.296}},
    ["UC00_Arm.L"]={["Strike.L"]={-1.199,-1.852,-1.696}},
    ["UC00_Arm.R"]={["Strike.R"]={1.199,-1.852,-1.696}},
    ["UC00_Head"]={["Sensor"]={-0,1.185,-1.072}},
    ["UC00_Body"]={["Furnace"]={-0,3.126,-1.701},["Stack.L"]={-1.325,7.25,0.619},["Stack.R"]={1.325,7.25,0.619}},
    ["U008_Arm.L"]={["Grip"]={-1.079,-0.699,-1.102},["StaffTip"]={-1.995,3.252,-1.102}},
    ["U008_Arm.R"]={["Spell"]={0.64,-1.45,-1.457}},
    ["U008_Head"]={["Crown"]={-0,2.868,-0.939}},
    ["U008_Body"]={["Brooch"]={-0,3.809,-1.076},["Cape"]={-0,4.302,0.733}},
    ["hcth_Arm.L"]={["ShieldBoss"]={-0.569,-1.226,-1.65}},
    ["hcth_Arm.R"]={["SwordGrip"]={0.692,-1.426,-0.93},["SwordTip"]={-2.03565,-3.116501,-0.93}},
    ["hcth_Head"]={["Crown"]={-0,2.23,0}},
    ["hcth_Body"]={["Cape"]={-0,4.1,0.7}},
    ["ugho_Arm.L"]={["ShieldBoss"]={-0.569,-1.226,-1.65}},
    ["ugho_Arm.R"]={["SwordGrip"]={0.692,-1.426,-0.93},["SwordTip"]={1.34966,1.40834,-0.93}},
    ["ugho_Head"]={["Crown"]={-0,1.89,0}},
    ["ugho_Body"]={["Cape"]={-0,4.1,0.7}},
    ["e003_Arm.L"]={["Fist.L"]={-0.94,-1.917,-1.84}},
    ["e003_Arm.R"]={["Fist.R"]={0.94,-1.917,-1.84}},
    ["e003_Head"]={["Brow"]={-0,0.954,-1.017}},
    ["e003_Body"]={["Heart"]={-0,4.02,-1.34},["Wing.L"]={-2.53,4.97,0.8},["Wing.R"]={2.53,4.97,0.8}},
    ["u003_Arm.L"]={["Fist.L"]={-0.94,-1.917,-1.84}},
    ["u003_Arm.R"]={["Fist.R"]={0.94,-1.917,-1.84}},
    ["u003_Head"]={["Brow"]={-0,0.954,-1.017}},
    ["u003_Body"]={["Heart"]={-0,4.02,-1.34},["Wing.L"]={-2.53,4.97,0.8},["Wing.R"]={2.53,4.97,0.8}},
    ["OC25_Arm.L"]={["AxeEdge"]={-2.817,1.032,-1.06},["AxeHeel"]={-1.267,-1.908,-1.06},["Grip"]={-0.677,-1.328,-1.06}},
    ["OC25_Head"]={["Crest"]={-0,1.81,-0.19}},
    ["OC25_Body"]={["Mantle"]={-0,4.52,0.68}},
    ["HC22_Arm.R"]={["BladeTip"]={2.40672,2.6772,-1.02},["Grip"]={0.58,-1.61,-1.02}},
    ["HC22_Head"]={["Crown"]={-0,2.3,-0.97}},
    ["HC22_Body"]={["Cloak"]={-0,4.76,0.87}},
    ["h00F_Arm.L"]={["ShieldBoss"]={-0.63,-1.15,-1.46}},
    ["h00F_Arm.R"]={["AxeEdge"]={-0.01,-2.53,-1.18},["AxeGrip"]={0.6,-1.1,-0.79}},
    ["h00F_Head"]={["Crown"]={-0,1.85,0}},
    ["hwat_Arm.L"]={["Hand.L"]={-1.024,-0.925,-1.698}},
    ["hwat_Arm.R"]={["Hand.R"]={1.024,-0.925,-1.698}},
    ["hwat_Head"]={["Crest"]={0.2,2.73,-0.18}},
    ["hwat_Surge"]={["Whirlpool"]={-0,-0.03,0}},
    ["OC27_Arm.L"]={["Grip"]={-1.34,-0.295,-1.05},["HammerHead"]={-1.95,1.855,-1.05},["Strike"]={-3.18,1.505,-1.05}},
    ["OC27_Arm.R"]={["OffHand"]={1.03,-1.475,-0.92}},
    ["Emoo_Arm.L"]={["BowBottom"]={-0.127,-2.912,-1.59},["BowTop"]={-0.127,2.606,-1.59},["Grip"]={-1.273,-0.153,-1.59}},
    ["Emoo_Arm.R"]={["ArrowTip"]={-5.577,0.507,-1.82},["Nock"]={-1.137,0.117,-1.82}},
    ["Emoo_Body"]={["Quiver"]={1.8,5.13,0.62}},
    ["Ulic_Arm.L"]={Grip={-0.772,-1.124,-1.13},StaffTip={-1.332,3.246,-1.16}},
    ["Hmkg_Arm.L"]={ShieldBoss={-0.73,-1.24,-2.07}},
    ["Hmkg_Arm.R"]={BladeTip={0.03,2.76,-1.37},Grip={1.5,-1.16,-1.37}},
    ["Hmkg_Head"]={Crown={-0.0,2.22,-0.31}},
}
local entries={
    H00J={badge=6.538,kind="staff",left=true},
    U002={badge=5.674,kind="sword",left=true},
    efon={badge=6.594,kind="fists"},
    ehpr={badge=6.555,kind="bow",left=true},
    hmpr={badge=6.581,kind="staff",left=true},
    hmtm={kind="cart",badge=5.445},
    h009={kind="cart",badge=5.445},
    ogru={kind="axe",badge=7.231,left=true},
    nhea={kind="gun",badge=5.511},
    n00F={kind="hammer",badge=6.776,left=true},
    e007={kind="bow",badge=6.486,left=true},
    e008={kind="bow",badge=6.98,left=true},
    e009={kind="bow",badge=7.003,left=true},
    o00G={kind="staff",badge=6.712,left=true},
    o00I={kind="staff",badge=6.749,left=true},
    uban={kind="staff",badge=6.654,left=true},
    u004={kind="staff",badge=7.095,left=true},
    n00A={kind="staff",badge=7.013,left=true},
    n00H={kind="staff",badge=7.026,left=true},
    ohwd={kind="fixed",badge=6.236},
    hrif={kind="beast",badge=6.319},
    h00A={kind="beast",badge=6.319},
    h00I={kind="beast",badge=6.148},
    h00K={kind="beast",badge=6.148},
    osw2={kind="beast",badge=5.44},
    osw3={kind="beast",badge=5.44},
    E002={kind="fists",badge=8.008,title=true},
    nbal={kind="spider",badge=5.528},
    nfel={kind="spider",badge=4.555},
    ugar={kind="fists",badge=6.703},
    ugrm={kind="fists",badge=7.379},
    nrvi={kind="beast",badge=4.593},
    hwt2={kind="tide",badge=7.955},
    hwt3={kind="tide",badge=8.32},
    ninf={kind="fists",badge=8.352},
    uC20={kind="dual",badge=6.645},
    hkni={kind="lance",badge=6.637,left=true},
    uC21={kind="lance",badge=6.637,left=true},
    u000={kind="hammer",badge=6.666,left=true},
    uaco={kind="axe",badge=6.581,left=true},
    hmtt={kind="cart",badge=4.818},
    h006={kind="cart",badge=4.818},
    nass={kind="dual",badge=6.645},
    ohun={kind="dual",badge=6.645},
    h00E={kind="crossbow",badge=6.698},
    h00L={kind="crossbow",badge=6.729},
    h00N={kind="lance",badge=6.98,left=true},
    h00O={kind="lance",badge=6.98,left=true},
    n004={kind="fists",badge=7.652},
    n003={kind="fists",badge=7.653},
    earc={kind="bow",badge=6.486,left=true},
    e005={kind="bow",badge=6.486,left=true},
    e004={kind="bow",badge=6.586,left=true},
    opeo={kind="hammer",badge=6.476,left=true,title=true},
    o006={kind="hammer",badge=6.477,left=true,title=true},
    esen={kind="dual",badge=6.615},
    uC19={kind="sword",badge=6.776,shield=true},
    eC17={kind="fists",badge=8.58,title=true},
    uC18={kind="fists",badge=8.604,title=true},
    E00A={starter=true,title=true,kind="bow",badge=7.583,left=true,parts=archer},
    E00C={starter=true,title=true,kind="bow",badge=7.584,left=true,parts=archer},
    E00D={starter=true,title=true,kind="sword",badge=7.62,left=true},
    Edem={starter=true,title=true,kind="sword",badge=7.96,left=true},
    H00R={starter=true,title=true,kind="axe",badge=7.571,left=true},
    HC23={starter=true,title=true,kind="hammer",badge=7.586,left=true},
    HC30={starter=true,title=true,kind="staff",badge=7.618,left=true},
    O00D={starter=true,title=true,kind="staff",badge=6.474,left=true},
    OC26={starter=true,title=true,kind="hammer",badge=7.63,left=true},
    UC07={starter=true,title=true,kind="staff",badge=7.637,left=true},
    UC13={starter=true,title=true,kind="hammer",badge=7.625,left=true},
    Udre={starter=true,title=true,kind="sword",badge=7.625,left=true},
    EC36={starter=true,title=true,kind="sword",badge=7.495,left=true},
    HC08={starter=true,title=true,kind="bow",badge=7.536,left=true,parts=archer},
    O009={starter=true,title=true,kind="gun",badge=7.593,left=true},
    O00C={starter=true,title=true,kind="gun",badge=7.413},
    OC03={starter=true,title=true,kind="sword",badge=7.59,left=true},
    OC04={starter=true,title=true,kind="staff",badge=7.616,left=true},
    OC32={starter=true,title=true,kind="staff",badge=7.624,left=true},
    OC35={starter=true,title=true,kind="sword",badge=7.495,left=true},
    U005={starter=true,title=true,kind="fists",badge=7.666},
    U006={starter=true,title=true,kind="axe",badge=7.664,left=true},
    UC09={starter=true,title=true,kind="hammer",badge=7.594,left=true},
    UC28={starter=true,title=true,kind="staff",badge=7.681,left=true},
    E00B={starter=true,title=true,kind="fists",badge=7.652},
    EC01={starter=true,title=true,kind="gun",badge=7.545},
    EC02={starter=true,title=true,kind="staff",badge=7.612,left=true},
    EC11={starter=true,title=true,kind="fists",badge=7.664},
    EC14={starter=true,title=true,kind="staff",badge=7.622,left=true},
    EC29={starter=true,title=true,kind="sword",badge=7.55,left=true},
    EC34={starter=true,title=true,kind="bow",badge=7.421,left=true,parts=archer},
    H00S={starter=true,title=true,kind="staff",badge=7.552,left=true},
    H00U={starter=true,title=true,kind="staff",badge=7.619,left=true},
    HC06={starter=true,title=true,kind="staff",badge=7.624,left=true},
    HC24={starter=true,title=true,kind="axe",badge=7.597,left=true},
    HC33={starter=true,title=true,kind="bow",badge=7.419,left=true,parts=archer},
    H00P={badge=7.54,kind="hammer",starter=true,title=true},
    O00A={badge=7.54,kind="axe",starter=true,title=true,left=true},
    HC10={badge=7.56,kind="sword",starter=true,title=true,left=true},
    Hamg={badge=7.57,kind="staff",starter=true,title=true,left=true},
    UC31={badge=7.58,kind="axe",starter=true,title=true,left=true},
    Otch={badge=7.58,kind="hammer",starter=true,title=true,left=true},
    UC00={badge=7.58,kind="fists",starter=true,title=true},
    U008={badge=7.57,kind="staff",starter=true,title=true,left=true},
    hcth={badge=6.74,kind="sword",shield=true},
    ugho={badge=6.4,kind="sword",shield=true},
    e003={badge=8.63,kind="fists",title=true},
    u003={badge=8.63,kind="fists",title=true},
    OC27={badge=6.78,kind="hammer",title=true,starter=true,left=true,ratio=.89},
    Emoo={badge=6.78,kind="bow",title=true,starter=true,ratio=.89,parts=archer},
    OC25={badge=6.78,kind="axe",title=true,starter=true,left=true,ratio=.89},
    HC22={badge=6.78,kind="sword",title=true,starter=true,ratio=.89},
    h00F={badge=6.15,kind="axe",shield=true},
    hwat={badge=6,kind="tide",parts=water},
    Hmkg={starter=true,shield=true,badge=6.78,kind="sunblade",title=true,ratio=.89}, Ulic={starter=true,left=true,badge=7.37,kind="staff",title=true,ratio=.94},
    hmil={badge=6.15,kind="axe"}, hfoo={badge=6.15,kind="sword"},
    n009={badge=6.67,kind="wrench"},
    osw1={parts=hound,badge=5.12,kind="beast"},
}
-- Read only the authored silhouette data. No asset or slot is requested.
function Cast.profile(id)
    local entry=entries[id]
    if entry then return entry.kind,entry.badge,entry.left,entry.shield end
end
local cache={}
function Cast.display(u)
    -- Frame.encode normally applies the hero form first. Respect unencoded actors as well.
    if u.formCode then return u.formCode end
    if u.illusion or u.summonType=="AOmi" then return u.ownerCode or u.code end
    return u.code
end
function Cast.ready(u,sample)
    local id=Cast.display(u)
    local def=entries[id]
    if not def then return false end
    if id=="efon" then return u.code==id and not u.formCode and not u.illusion and u.summonType~="AOmi" and (cache[id] or sample)~=nil end
    if id=="E002" then return u.code==id and u.hero==true and not u.formCode and (cache[id] or sample)~=nil end
    if def.starter then return u.code==id and not u.formCode and (cache[id] or sample)~=nil end
    if u.illusion or u.summonType=="AOmi" or u.formCode or u.hero then return false end
    if (id=="osw1" or id=="osw2" or id=="osw3") and u.summonType and u.summonType~="AOsf" then return false end
    if (id=="hwat" or id=="hwt2" or id=="hwt3") and u.summonType and u.summonType~="AHwe" then return false end
    return (cache[id] or sample)~=nil
end
function Cast.loaded(id) return cache[id]~=nil end
function Cast.release(id)
    local old=cache[id]
    cache[id]=nil
    return old or {}
end
function Cast.prepare(create,discard,only)
    for _,id in {"H00J","U002","efon","ehpr","hmpr",
        "hmtm","h009","ogru","nhea","n00F","e007","e008","e009","o00G","o00I","uban","u004","n00A","n00H","ohwd","hrif","h00A","h00I","h00K","osw2","osw3","E002","nbal","nfel","ugar","ugrm","nrvi","hwt2","hwt3","ninf",
        "uC20","hkni","uC21","u000","uaco","hmtt","h006","nass","ohun","h00E","h00L","h00N","h00O","n004","n003","earc","e005","e004","opeo","o006","esen","uC19","eC17","uC18",
        "hmil","hfoo","n009","osw1","Hmkg","Ulic","OC27","OC25","Emoo","HC22","h00F","hwat",
        "H00P","O00A","HC10","Hamg","UC31","Otch","UC00","U008","hcth","ugho","e003","u003",
        "E00A","E00C","E00D","Edem","H00R","HC23","HC30","O00D","OC26","UC07","UC13","Udre","EC36","HC08","O009","O00C","OC03","OC04","OC32","OC35","U005","U006","UC09","UC28","E00B","EC01","EC02","EC11","EC14","EC29","EC34","H00S","H00U","HC06","HC24","HC33"} do
        if only and only~=id then continue end
        local parts={}
        local ok,err=pcall(function()
            for _,socket in (entries[id].parts or humanoid) do
                parts[socket]=assert(create(id.."_"..socket))
            end
        end)
        if ok then
            cache[id]=parts
        else
            discard(id,parts,err)
            warn("Rig not admitted",id,err)
        end
    end
end
function Cast.figure(m,id,s,moving,sample)
    local F=CFrame.new
    local def=entries[id]
    local rig={kind=def.kind,arms={},shield=def.shield,leftHanded=def.left}
    -- These imported weapons hang below the shoulder at rest.
    if id=="h00F" then rig.strikePitch=.93 elseif id=="hcth" then rig.strikePitch=.79 end
    -- Thicket Runner carries the right blade below its shoulder.
    if id=="esen" then rig.strikePitch=.93 end
    -- Both hand contacts are authored across a common shoulder axis.
    rig.pairedGrip=id=="O00C"
    local bowMarkers=if moving and (id=="Emoo" or id=="E00A" or id=="E00C" or id=="EC34" or id=="HC33" or id=="HC08") then {} else nil
    local k=s*(def.ratio or 1)
    local parts=cache[id] or sample
    for socket,d in parts do
        local p=d.part:Clone()
        if d.size then
            p:ClearAllChildren()
            p.LocalTransparencyModifier=0
            p.Size,p.Color,p.Transparency=d.size,Color3.new(1,1,1),0
        end
        p.Size*=k
        p.CFrame=F(d.offset*k)
        p.PivotOffset=F((d.pivot-d.offset)*k)
        local markers=sockets[id.."_"..socket]
        if markers then
            for tag,offset in markers do
                local attach=Instance.new("Attachment")
                attach.Name=tag
                attach.Position=(Vector3.new(unpack(offset))+d.pivot-d.offset)*k
                attach.Parent=p
                if bowMarkers then bowMarkers[tag]=attach end
            end
        end
        -- Preserve the actual limb as the coordinate frame. Never scale an
        -- Attachment.WorldPosition again or use the moving nock as the rest.
        if socket=="Arm.L" and markers then
            local tip=markers.StaffTip or markers.Headpiece
            if tip then
                rig.staffTip=F(Vector3.new(unpack(tip))*k)
            elseif def.kind=="bow" and markers.Grip then
                local right=sockets[id.."_Arm.R"]
                local shaft=if markers.ArrowTip then markers elseif right and right.ArrowTip then right else nil
                local rest=Vector3.new(unpack(markers.Grip))
                if shaft and shaft.Nock then
                    -- Intersect the authored arrow axis with the grip plane.
                    -- Some arrows are pitched, and three move with the draw hand.
                    local n=Vector3.new(unpack(shaft.Nock))
                    local line=Vector3.new(unpack(shaft.ArrowTip))-n
                    if shaft==right then n+=parts["Arm.R"].pivot-d.pivot end
                    if math.abs(line.X)>.0001 then rest=n+line*((rest.X-n.X)/line.X) end
                end
                rig.bowRest=F(rest*k)
            end
        end
        -- Store pivot-relative offsets only. No extra attachments or parts.
        if moving and markers and (socket=="Arm.L" or socket=="Arm.R") then
            local left=socket=="Arm.L"
            local tip=markers.BladeTip or markers.SwordTip or markers.AxeEdge or markers.AxeEye
                or markers.Axe or markers.Tip or markers.AxeCore or markers.HammerHead
                or markers.Strike or markers.Impact or markers.Maul or markers.Hammer or markers.Star
                or markers[left and "Claw.L" or "Claw.R"]
                or markers[left and "Strike.L" or "Strike.R"] or markers[left and "Fist.L" or "Fist.R"]
            if tip then
                rig[left and "edgeL" or "edgeR"]=F(Vector3.new(unpack(tip))*k)
            end
        end
        -- FieldLite01 Units/hmil and Units/hfoo rig.json, localRoblox.
        if moving and id=="hmil" and socket=="Arm.L" then rig.edgeL=F(Vector3.new(-2.11,.26,-1.06)*k) end
        if moving and id=="hfoo" and socket=="Arm.R" then rig.edgeR=F(Vector3.new(-1.93,.84,-.97)*k) end
        local joint={group=p,at=F(d.pivot*k)}
        if def.starter and socket~="Body" and not socket:find("String",1,true) then
            local group=Instance.new("Model")
            group.Name=socket
            p.Parent=group
            group.WorldPivot=joint.at
            group.Parent=m
            joint.group=group
        else
            p.Parent=m
        end
        local side=if socket:sub(-1)=="L" then -1 else 1
        if socket:sub(1,4)=="Leg." or socket:sub(1,5)=="Hind." then rig[side]=joint
        elseif socket:sub(1,4)=="Arm." or socket:sub(1,5)=="Fore." then rig.arms[side]=joint
        elseif socket=="Body" then rig.torso=joint
        elseif socket=="Head" then rig.head=joint
        elseif socket=="Surge" then rig.surge=joint
        elseif socket=="Tail" then rig.tail=joint end
    end
    if rig.kind=="spider" then
        -- Figures.animate iterates the four leg pairs in order.
        local left,right=rig[-1],rig[1]
        rig[1],rig[2],rig[3],rig[4]=rig.arms[-1],rig.arms[1],left,right
        rig[-1]=nil
    end
    -- World models need a moving nock. Viewports keep the two authored mesh strings.
    if bowMarkers then
        local bind=require(script.Parent:WaitForChild("Bowstring"))
        bind(m,bowMarkers.BowTop,bowMarkers.BowBottom,bowMarkers.Nock,id)
    end
    return def.badge*s,def.title==true,rig,nil,s
end
return Cast
