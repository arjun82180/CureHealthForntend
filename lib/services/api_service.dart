import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiService {
  static const String baseUrl = "https://curehealth-backend-production.up.railway.app";
  static final Map<String, String> _headers = {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
  };

  static Future<Map<String, dynamic>> getSymptoms() async {
    try {
      final res = await http.get(Uri.parse('$baseUrl/symptoms'), headers: _headers)
          .timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) return jsonDecode(res.body);
      throw Exception('Failed to load symptoms: ${res.statusCode}');
    } catch (e) {
      return {'symptoms': _fallbackSymptoms, 'categories': _fallbackCategories};
    }
  }

  static Future<Map<String, dynamic>> predictDisease({
    required List<String> symptoms,
    int age = 25,
    String gender = 'unknown',
  }) async {
    try {
      final res = await http.post(
        Uri.parse('$baseUrl/predict'),
        headers: _headers,
        body: jsonEncode({'symptoms': symptoms, 'age': age, 'gender': gender}),
      ).timeout(const Duration(seconds: 15));
      if (res.statusCode == 200) return jsonDecode(res.body);
      throw Exception('Prediction failed: ${res.statusCode}');
    } catch (e) {
      throw Exception('Could not connect to prediction service: $e');
    }
  }

  static Future<String> chat({
    required String message,
    List<Map<String, String>> history = const [],
    Map<String, dynamic> context = const {},
  }) async {
    try {
      final res = await http.post(
        Uri.parse('$baseUrl/chat'),
        headers: _headers,
        body: jsonEncode({'message': message, 'history': history, 'context': context}),
      ).timeout(const Duration(seconds: 20));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        return data['reply'] ?? 'No response received.';
      }
      throw Exception('Chat failed: ${res.statusCode}');
    } catch (e) {
      throw Exception('Chat service unavailable: $e');
    }
  }

  static Future<Map<String, dynamic>> generateReport({
    required List<String> symptoms,
    required List<dynamic> predictions,
    required String userName,
    int age = 25,
    String gender = 'unknown',
  }) async {
    try {
      final res = await http.post(
        Uri.parse('$baseUrl/report'),
        headers: _headers,
        body: jsonEncode({'symptoms': symptoms, 'predictions': predictions,
          'user_name': userName, 'age': age, 'gender': gender}),
      ).timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) return jsonDecode(res.body);
      throw Exception('Report generation failed');
    } catch (e) {
      throw Exception('Report service unavailable: $e');
    }
  }

  // ══════════════════════════════════════════════════════════════
  //  160+ SYMPTOMS — English name + Hindi aliases for voice match
  // ══════════════════════════════════════════════════════════════
  static final List<Map<String, dynamic>> _fallbackSymptoms = [
    // ── General ──────────────────────────────────────────────
    {"id":0,  "name":"Fever",               "icon":"🌡️","category":"general",    "hindi":["bukhaar","tez bukhaar","bukhar"]},
    {"id":1,  "name":"Chills",              "icon":"🥶","category":"general",    "hindi":["kaanpna","thandi","thithuran"]},
    {"id":2,  "name":"Fatigue",             "icon":"😴","category":"general",    "hindi":["thakan","kamzori","sust","neend"]},
    {"id":3,  "name":"Weakness",            "icon":"💪","category":"general",    "hindi":["kamzori","takat nahi","nirbalata"]},
    {"id":4,  "name":"Weight Loss",         "icon":"⚖️","category":"general",    "hindi":["wajan kam","wajan ghata","patla ho"]},
    {"id":5,  "name":"Weight Gain",         "icon":"📈","category":"general",    "hindi":["wajan badhna","mota hona"]},
    {"id":6,  "name":"Night Sweats",        "icon":"💦","category":"general",    "hindi":["raat ko paseena","raat mein paseena"]},
    {"id":7,  "name":"Sweating",            "icon":"💧","category":"general",    "hindi":["paseena","bahut paseena"]},
    {"id":8,  "name":"Swollen Lymph Nodes", "icon":"🔵","category":"general",    "hindi":["gandh badhna","ganthen","lymph granthi"]},
    {"id":9,  "name":"Loss of Appetite",    "icon":"🍽️","category":"general",    "hindi":["bhookh nahi","bhookh kam","khaane ki ichha nahi"]},
    {"id":10, "name":"Dehydration",         "icon":"💧","category":"general",    "hindi":["paani ki kami","pyaas","sukha muh"]},
    {"id":11, "name":"Pallor",              "icon":"😶","category":"general",    "hindi":["chehra safed","pila chehra","rang udna"]},
    {"id":12, "name":"Body Swelling",       "icon":"🫸","category":"general",    "hindi":["sujan","sooja","phula hua"]},
    {"id":13, "name":"Low Grade Fever",     "icon":"🌡️","category":"general",    "hindi":["halka bukhaar","halki garmi"]},
    {"id":14, "name":"Excessive Sweating",  "icon":"🌊","category":"general",    "hindi":["zyada paseena","bahut zyada paseena"]},
    // ── Neurological ─────────────────────────────────────────
    {"id":15, "name":"Headache",            "icon":"🤕","category":"neuro",      "hindi":["sar dard","sar mein dard","matha dard"]},
    {"id":16, "name":"Migraine",            "icon":"💢","category":"neuro",      "hindi":["aadha sar dard","migraine","adha sar"]},
    {"id":17, "name":"Dizziness",           "icon":"😵","category":"neuro",      "hindi":["chakkar","chakkar aana","sar ghoomna"]},
    {"id":18, "name":"Confusion",           "icon":"🌀","category":"neuro",      "hindi":["ghabhrahat","dimag ulajhna","confusion"]},
    {"id":19, "name":"Memory Loss",         "icon":"🧠","category":"neuro",      "hindi":["yaaddasht jaana","bhoolna","memory problem"]},
    {"id":20, "name":"Seizures",            "icon":"⚡","category":"neuro",      "hindi":["daura","mirgi","fits"]},
    {"id":21, "name":"Fainting",            "icon":"😵","category":"neuro",      "hindi":["behoshi","hosh jaana","bahu padhna"]},
    {"id":22, "name":"Tremors",             "icon":"🫨","category":"neuro",      "hindi":["haath kaanpna","kaanpna","thartharana"]},
    {"id":23, "name":"Numbness",            "icon":"🖐️","category":"neuro",      "hindi":["sunnahat","jhaanjhnahat","sunn padhna"]},
    {"id":24, "name":"Paralysis",           "icon":"🦽","category":"neuro",      "hindi":["lakwa","paralysis","ang ka sunn hona"]},
    {"id":25, "name":"Slurred Speech",      "icon":"🗣️","category":"neuro",      "hindi":["boli lad jaana","bol nahi paana","speech problem"]},
    {"id":26, "name":"Neck Stiffness",      "icon":"🧍","category":"neuro",      "hindi":["gardan akadna","gardan dard","gardan nahi ghoomna"]},
    {"id":27, "name":"Blurred Vision",      "icon":"👁️","category":"neuro",      "hindi":["aankhon ka dhundhlapan","andhera","nazar kamzor"]},
    {"id":28, "name":"Lack of Concentration","icon":"🎯","category":"neuro",     "hindi":["dhyan nahi lagta","focus nahi","dimag nahi chalta"]},
    // ── Eyes ─────────────────────────────────────────────────
    {"id":29, "name":"Eye Pain",            "icon":"👁️","category":"eyes",       "hindi":["aankhon mein dard","aankh dard","aankhon mein jalan"]},
    {"id":30, "name":"Redness of Eyes",     "icon":"🔴","category":"eyes",       "hindi":["aankhon mein laali","laal aankhen","aankh laal"]},
    {"id":31, "name":"Watery Eyes",         "icon":"💧","category":"eyes",       "hindi":["aankhon se paani","aansu aana","aankhein bahna"]},
    {"id":32, "name":"Sensitivity to Light","icon":"☀️","category":"eyes",       "hindi":["roshni se takleef","prakash se dard","roshni nahi sahna"]},
    {"id":33, "name":"Yellow Eyes",         "icon":"🟡","category":"eyes",       "hindi":["aankhein peeli","peeli aankhein","peela"]},
    {"id":34, "name":"Dry Eyes",            "icon":"🏜️","category":"eyes",       "hindi":["aankhein sukhi","aankhon mein khushki"]},
    {"id":35, "name":"Double Vision",       "icon":"👀","category":"eyes",       "hindi":["do do dikhna","double dikhna"]},
    // ── Ears / Nose / Throat ─────────────────────────────────
    {"id":36, "name":"Ear Pain",            "icon":"👂","category":"ent",        "hindi":["kaan dard","kaan mein dard","kan mein takleef"]},
    {"id":37, "name":"Hearing Loss",        "icon":"🔇","category":"ent",        "hindi":["sunai nahi deta","sunne mein takleef","behraapan"]},
    {"id":38, "name":"Ringing in Ears",     "icon":"🔔","category":"ent",        "hindi":["kaan mein ghanti","kaan bajna","tinnitus"]},
    {"id":39, "name":"Loss of Smell",       "icon":"👃","category":"ent",        "hindi":["sunghne ki shakti nahi","smell nahi aati","khushbu nahi aati"]},
    {"id":40, "name":"Loss of Taste",       "icon":"👅","category":"ent",        "hindi":["swaad nahi aata","taste nahi","khaana beswad"]},
    {"id":41, "name":"Runny Nose",          "icon":"🤧","category":"ent",        "hindi":["naak bahna","naak se paani","nazla"]},
    {"id":42, "name":"Nasal Congestion",    "icon":"👃","category":"ent",        "hindi":["naak band","naak jam gayi","naak nahi chalna"]},
    {"id":43, "name":"Sneezing",            "icon":"🤧","category":"ent",        "hindi":["chhheenk","chheenkna","bar bar chheenk"]},
    {"id":44, "name":"Sinus Pressure",      "icon":"😫","category":"ent",        "hindi":["sinus dard","naak ke paas dard","chehra dard"]},
    {"id":45, "name":"Nosebleed",           "icon":"🩸","category":"ent",        "hindi":["naak se khoon","naak se lahu","epistaxis"]},
    {"id":46, "name":"Sore Throat",         "icon":"🤒","category":"ent",        "hindi":["gala dard","gale mein dard","gala kharab","gala sukhna"]},
    {"id":47, "name":"Hoarseness",          "icon":"🗣️","category":"ent",        "hindi":["awaaz baiThna","awaaz bhaarhi","bhaari awaaz"]},
    {"id":48, "name":"Difficulty Swallowing","icon":"😬","category":"ent",       "hindi":["nigalna mushkil","gale mein kuch atak","khaana nahi nigalta"]},
    {"id":49, "name":"Mouth Ulcers",        "icon":"😮","category":"ent",        "hindi":["muh ke chhaale","muh mein chhaale","chhale"]},
    {"id":50, "name":"Swollen Tonsils",     "icon":"🔴","category":"ent",        "hindi":["tonsil badhna","gale ki giltiyaan","tonsils"]},
    {"id":51, "name":"Bad Breath",          "icon":"💨","category":"ent",        "hindi":["muh ki badboo","saanson mein boo","bad breath"]},
    // ── Respiratory ──────────────────────────────────────────
    {"id":52, "name":"Cough",               "icon":"😷","category":"respiratory","hindi":["khansi","khaansi","khaas"]},
    {"id":53, "name":"Coughing Blood",      "icon":"🩸","category":"respiratory","hindi":["khansi mein khoon","khoon aana","lahu"]},
    {"id":54, "name":"Shortness of Breath", "icon":"😤","category":"respiratory","hindi":["saanson ki takleef","saas nahi aati","dama","takleef"]},
    {"id":55, "name":"Wheezing",            "icon":"🌬️","category":"respiratory","hindi":["saanson ki awaaz","seethi","wheez"]},
    {"id":56, "name":"Chest Tightness",     "icon":"🫁","category":"respiratory","hindi":["seena jaam","seene mein jalan","chhaati bhaari"]},
    {"id":57, "name":"Phlegm",              "icon":"🦠","category":"respiratory","hindi":["balgam","kaph","kaph aana"]},
    {"id":58, "name":"Rapid Breathing",     "icon":"💨","category":"respiratory","hindi":["tez saanlen","saanlen badhna"]},
    {"id":59, "name":"Sleep Apnea",         "icon":"😴","category":"respiratory","hindi":["neend mein saanlen rukna","kharrata","neend mein rukawat"]},
    // ── Cardiovascular ───────────────────────────────────────
    {"id":60, "name":"Chest Pain",          "icon":"💗","category":"cardiac",    "hindi":["seena dard","chhaati dard","seene mein dard"]},
    {"id":61, "name":"Palpitations",        "icon":"💓","category":"cardiac",    "hindi":["dil ki dharkan","dhadkan","heart beating fast"]},
    {"id":62, "name":"Irregular Heartbeat", "icon":"💔","category":"cardiac",    "hindi":["dil ki dharkan thik nahi","atrial fibrillation"]},
    {"id":63, "name":"Swollen Legs",        "icon":"🦵","category":"cardiac",    "hindi":["paon sujna","paon phulna","pair sujna"]},
    {"id":64, "name":"Swollen Ankles",      "icon":"🦶","category":"cardiac",    "hindi":["takhe sujna","takhne phulna"]},
    {"id":65, "name":"Cyanosis",            "icon":"🔵","category":"cardiac",    "hindi":["hont neele","neela rang","skin neeli"]},
    {"id":66, "name":"Cold Extremities",    "icon":"🥶","category":"cardiac",    "hindi":["haath paon thande","thande haath","thande pair"]},
    {"id":67, "name":"High Blood Pressure", "icon":"📊","category":"cardiac",    "hindi":["BP high","blood pressure","haigh BP","zyada BP"]},
    {"id":68, "name":"Low Blood Pressure",  "icon":"📉","category":"cardiac",    "hindi":["BP low","low BP","BP kam"]},
    // ── Digestive ────────────────────────────────────────────
    {"id":69, "name":"Nausea",              "icon":"🤢","category":"digestive",  "hindi":["ulti jaisi lagti","ji machlana","ulti ka dil","achha nahi lagta"]},
    {"id":70, "name":"Vomiting",            "icon":"🤮","category":"digestive",  "hindi":["ulti","vomit","qaai"]},
    {"id":71, "name":"Vomiting Blood",      "icon":"🩸","category":"digestive",  "hindi":["ulti mein khoon","khoon ki ulti"]},
    {"id":72, "name":"Diarrhea",            "icon":"💊","category":"digestive",  "hindi":["dast","loose motion","patlaa pakhana"]},
    {"id":73, "name":"Bloody Diarrhea",     "icon":"🩸","category":"digestive",  "hindi":["khoon ke dast","khoooni dast","pechish"]},
    {"id":74, "name":"Constipation",        "icon":"😣","category":"digestive",  "hindi":["kabz","pet saaf nahi","qabz"]},
    {"id":75, "name":"Stomach Pain",        "icon":"🫃","category":"digestive",  "hindi":["pet dard","pait dard","pet mein dard"]},
    {"id":76, "name":"Lower Abdominal Pain","icon":"⬇️","category":"digestive",  "hindi":["neeche pet dard","naaf ke neeche dard","pelvic dard"]},
    {"id":77, "name":"Acidity / Heartburn", "icon":"🔥","category":"digestive",  "hindi":["acidity","khatta","seene mein jalan","acid reflux"]},
    {"id":78, "name":"Bloating",            "icon":"🫀","category":"digestive",  "hindi":["pet phulna","gas","pet bhaari lagta","afaara"]},
    {"id":79, "name":"Bloody Stool",        "icon":"🩸","category":"digestive",  "hindi":["pakhane mein khoon","khoon aana","mala mein lahu"]},
    {"id":80, "name":"Rectal Bleeding",     "icon":"🩸","category":"digestive",  "hindi":["guda mein khoon","neeche se khoon","bawaseer"]},
    {"id":81, "name":"Anal Pain",           "icon":"😣","category":"digestive",  "hindi":["guda dard","peeche dard","haemorrhoids dard"]},
    {"id":82, "name":"Hiccups",             "icon":"😮","category":"digestive",  "hindi":["hichki","hiccup"]},
    {"id":83, "name":"Belching",            "icon":"💨","category":"digestive",  "hindi":["dakar","belch","ugeelna"]},
    // ── Liver ────────────────────────────────────────────────
    {"id":84, "name":"Yellowing Skin",      "icon":"🟡","category":"liver",      "hindi":["peeli skin","peela rang","piliya","jaundice"]},
    {"id":85, "name":"Dark Urine",          "icon":"🫙","category":"liver",      "hindi":["pesha ka rang kaala","kaala pesha","dark urine"]},
    {"id":86, "name":"Pale Stool",          "icon":"⬜","category":"liver",      "hindi":["safed pakhana","kacha pakhana","pale stool"]},
    {"id":87, "name":"Right Upper Abdomen Pain","icon":"▶️","category":"liver",  "hindi":["seedhe taraf pet dard","jigar dard","liver dard"]},
    // ── Urinary ──────────────────────────────────────────────
    {"id":88, "name":"Frequent Urination",  "icon":"🚽","category":"urinary",    "hindi":["baar baar pesha","baar baar bathroom","zyada pesha"]},
    {"id":89, "name":"Burning Urination",   "icon":"🔥","category":"urinary",    "hindi":["pesha mein jalan","peshab mein dard","peshab jalan"]},
    {"id":90, "name":"Blood in Urine",      "icon":"🩸","category":"urinary",    "hindi":["pesha mein khoon","laal pesha","hematuria"]},
    {"id":91, "name":"Reduced Urine Output","icon":"💧","category":"urinary",    "hindi":["pesha kam aana","oliguria","pesha nahi aata"]},
    {"id":92, "name":"Frothy Urine",        "icon":"🫧","category":"urinary",    "hindi":["jhaag wala pesha","foamy urine"]},
    {"id":93, "name":"Urinary Incontinence","icon":"💦","category":"urinary",    "hindi":["pesha ruk nahi pata","pesha nikal jaata","incontinence"]},
    {"id":94, "name":"Difficulty Urinating","icon":"😣","category":"urinary",    "hindi":["pesha mushkil se aata","stream weak","pesha atak atak"]},
    {"id":95, "name":"Flank Pain",          "icon":"◀️","category":"urinary",    "hindi":["kamar dard","gurda dard","kidney dard","kamar ke neeche dard"]},
    // ── Reproductive / Hormonal ──────────────────────────────
    {"id":96, "name":"Irregular Periods",   "icon":"📅","category":"reproductive","hindi":["periods thik nahi","mahwari problem","masik thik nahi"]},
    {"id":97, "name":"Heavy Periods",       "icon":"🩸","category":"reproductive","hindi":["zyada bleeding","zyada mahwari","periods mein zyada"]},
    {"id":98, "name":"Painful Periods",     "icon":"😣","category":"reproductive","hindi":["periods mein dard","masik mein dard","period pain"]},
    {"id":99, "name":"Missed Periods",      "icon":"❌","category":"reproductive","hindi":["period nahi aaya","masik band","periods miss"]},
    {"id":100,"name":"Vaginal Discharge",   "icon":"💧","category":"reproductive","hindi":["paani aana","safed paani","discharge"]},
    {"id":101,"name":"Pelvic Pain",         "icon":"⬇️","category":"reproductive","hindi":["kamar ke neeche dard","pet ke neeche dard","pelvis dard"]},
    {"id":102,"name":"Breast Pain",         "icon":"💗","category":"reproductive","hindi":["chhati dard","stan dard","breast dard"]},
    {"id":103,"name":"Breast Lump",         "icon":"🔴","category":"reproductive","hindi":["chhati mein ganth","stan ganth","breast ganth"]},
    {"id":104,"name":"Excessive Thirst",    "icon":"🥤","category":"reproductive","hindi":["bahut pyaas","zyada pyaas","paani zyada peena"]},
    {"id":105,"name":"Excessive Hunger",    "icon":"🍔","category":"reproductive","hindi":["bahut bhookh","zyada bhookh","khaane ki bahut ichha"]},
    {"id":106,"name":"Hot Flashes",         "icon":"🔥","category":"reproductive","hindi":["andar se garmi","garm laher","menopause garmi"]},
    {"id":107,"name":"Erectile Dysfunction","icon":"⚠️","category":"reproductive","hindi":["sex mein takleef","shakti nahi","erectile problem"]},
    // ── Musculoskeletal ──────────────────────────────────────
    {"id":108,"name":"Joint Pain",          "icon":"🦴","category":"musculo",    "hindi":["jodo mein dard","gathia","joint dard"]},
    {"id":109,"name":"Joint Swelling",      "icon":"🔴","category":"musculo",    "hindi":["jodo mein sujan","gathia sujna","joint sooja"]},
    {"id":110,"name":"Joint Stiffness",     "icon":"🦵","category":"musculo",    "hindi":["jodo mein akadahat","subah akadahat","jod akadna"]},
    {"id":111,"name":"Muscle Pain",         "icon":"💪","category":"musculo",    "hindi":["maanspeshiyon mein dard","maanspeshi dard","body pain"]},
    {"id":112,"name":"Muscle Cramps",       "icon":"⚡","category":"musculo",    "hindi":["maanspeshi mein khichav","cramping","maanspeshi akadna"]},
    {"id":113,"name":"Back Pain",           "icon":"🔙","category":"musculo",    "hindi":["peeth dard","kamar dard","kamar mein dard"]},
    {"id":114,"name":"Neck Pain",           "icon":"🧍","category":"musculo",    "hindi":["gardan dard","gardan mein dard","cervical"]},
    {"id":115,"name":"Shoulder Pain",       "icon":"🙆","category":"musculo",    "hindi":["kandha dard","kandhe mein dard","shoulder mein dard"]},
    {"id":116,"name":"Knee Pain",           "icon":"🦵","category":"musculo",    "hindi":["ghutna dard","ghutne mein dard","knee dard"]},
    {"id":117,"name":"Hip Pain",            "icon":"🦴","category":"musculo",    "hindi":["kataan dard","kadhla dard","hip mein dard"]},
    {"id":118,"name":"Bone Pain",           "icon":"🦴","category":"musculo",    "hindi":["haddi dard","haddiyon mein dard","bone dard"]},
    {"id":119,"name":"Painful Walking",     "icon":"🚶","category":"musculo",    "hindi":["chalna mushkil","chalte waqt dard","limp"]},
    // ── Skin ─────────────────────────────────────────────────
    {"id":120,"name":"Skin Rash",           "icon":"🔴","category":"skin",       "hindi":["chakte","daane","skin par daane","rash"]},
    {"id":121,"name":"Itching",             "icon":"🖐️","category":"skin",       "hindi":["khujli","kharish","skin khujlahat"]},
    {"id":122,"name":"Blisters",            "icon":"🫧","category":"skin",       "hindi":["chhale","phapholen","blisters"]},
    {"id":123,"name":"Skin Peeling",        "icon":"🧻","category":"skin",       "hindi":["skin utarna","chhilna","chamd utarna"]},
    {"id":124,"name":"Skin Discoloration",  "icon":"🎨","category":"skin",       "hindi":["rang badalna","daag","skin ka rang"]},
    {"id":125,"name":"Acne",                "icon":"😤","category":"skin",       "hindi":["muhase","pimple","daane chehre par"]},
    {"id":126,"name":"Dry Skin",            "icon":"🏜️","category":"skin",       "hindi":["skin sukhi","sookhapan","khushk skin"]},
    {"id":127,"name":"Hives",               "icon":"🔴","category":"skin",       "hindi":["khujli aur daane","chhapaki","urticaria"]},
    {"id":128,"name":"Bruising",            "icon":"🟣","category":"skin",       "hindi":["neel padhna","chot ka neel","bruise"]},
    {"id":129,"name":"Nail Changes",        "icon":"💅","category":"skin",       "hindi":["nakhun kharab","nakhun ka rang","nail problem"]},
    {"id":130,"name":"Hair Loss",           "icon":"💇","category":"skin",       "hindi":["baal jharna","baal tutna","gadanjpan"]},
    {"id":131,"name":"Excessive Hair Growth","icon":"🦱","category":"skin",      "hindi":["zyada baal","hirsutism","bejodd baal"]},
    // ── Endocrine ────────────────────────────────────────────
    {"id":132,"name":"Enlarged Thyroid",    "icon":"🔵","category":"endocrine",  "hindi":["thyroid badhna","gardan mein ganth","ghengha"]},
    {"id":133,"name":"Heat Intolerance",    "icon":"☀️","category":"endocrine",  "hindi":["garmi nahi sahna","garmi se takleef","bahut garmi lagti"]},
    {"id":134,"name":"Cold Intolerance",    "icon":"❄️","category":"endocrine",  "hindi":["thand nahi sahna","bahut thand lagti","sardi se takleef"]},
    {"id":135,"name":"Bleeding Tendency",   "icon":"🩸","category":"endocrine",  "hindi":["khoon zyada nikalna","khoon band nahi hota","bleeding"]},
    {"id":136,"name":"Frequent Infections", "icon":"🦠","category":"endocrine",  "hindi":["baar baar bimari","immunity kam","baar baar infection"]},
    // ── Mental Health ─────────────────────────────────────────
    {"id":137,"name":"Anxiety",             "icon":"😰","category":"mental",     "hindi":["ghabrahat","chinta","pareshan","anxiety"]},
    {"id":138,"name":"Depression",          "icon":"😔","category":"mental",     "hindi":["udaasi","dil behlata nahi","depression","nakaratmak soch"]},
    {"id":139,"name":"Irritability",        "icon":"😡","category":"mental",     "hindi":["gussa","chidchidapan","jaldi gussa aana"]},
    {"id":140,"name":"Sleep Problems",      "icon":"😴","category":"mental",     "hindi":["neend nahi aati","insomnia","neend ki takleef"]},
    {"id":141,"name":"Hallucinations",      "icon":"🌀","category":"mental",     "hindi":["kuch nazar aana jo nahi hai","aawaazein sunna","bhram"]},
    {"id":142,"name":"Personality Changes", "icon":"🎭","category":"mental",     "hindi":["swabhaav badal gaya","behav badal gaya","mood swing"]},
    {"id":143,"name":"Panic Attacks",       "icon":"😱","category":"mental",     "hindi":["panic attack","achanak ghabrahat","dar jaana"]},
    {"id":144,"name":"Excessive Sleepiness","icon":"💤","category":"mental",     "hindi":["zyada neend","bahut neend","din mein neend"]},
    // ── Eyes extra ────────────────────────────────────────────
    {"id":145,"name":"Eye Discharge",       "icon":"😥","category":"eyes",       "hindi":["aankhon se kichad","aankh gandagi","aankhon mein maal"]},
    {"id":146,"name":"Floaters",            "icon":"🔲","category":"eyes",       "hindi":["aankhon mein kuch girta","aankhon mein dhagge","floaters"]},
    {"id":147,"name":"Night Blindness",     "icon":"🌙","category":"eyes",       "hindi":["raat ko nahi dikhta","andhere mein nahi dikhta","rataundhi"]},
    // ── Misc ──────────────────────────────────────────────────
    {"id":148,"name":"Testicular Pain",     "icon":"⚠️","category":"reproductive","hindi":["ande mein dard","testicle dard","andkosh dard"]},
    {"id":149,"name":"Testicular Swelling", "icon":"🔴","category":"reproductive","hindi":["ande mein sujan","andkosh sooja","testis badhna"]},
    {"id":150,"name":"Ear Discharge",       "icon":"💧","category":"ent",        "hindi":["kaan mein se paani","kaan bahna","kaan se liquid"]},
    {"id":151,"name":"Swollen Tonsils",     "icon":"🔴","category":"ent",        "hindi":["tonsil sujna","giltiyaan","tonsils sooja"]},
    {"id":152,"name":"Throat Lump",         "icon":"😬","category":"ent",        "hindi":["gale mein kuch atak","gale mein goola","globus"]},
    {"id":153,"name":"Leg Pain on Walking", "icon":"🚶","category":"musculo",    "hindi":["chalte waqt paon dard","claudication","paon dard chalna"]},
    {"id":154,"name":"Enlarged Liver",      "icon":"🫀","category":"liver",      "hindi":["jigar badhna","liver badhna","jigar bada"]},
    {"id":155,"name":"Enlarged Spleen",     "icon":"🫀","category":"liver",      "hindi":["tilli badhna","spleen badhna","tilli"]},
    {"id":156,"name":"Abdominal Fullness",  "icon":"🫃","category":"digestive",  "hindi":["pet bhaari","pet bhara lagta","early satiety"]},
    {"id":157,"name":"Mucus in Stool",      "icon":"💊","category":"digestive",  "hindi":["pakhane mein balgam","latpata pakhana","IBS"]},
    {"id":158,"name":"Wound Healing Issues","icon":"🩹","category":"skin",       "hindi":["zakhm na bharna","ghav nahi bharta","slow healing"]},
    {"id":159,"name":"Pallor / Anemia",     "icon":"🩸","category":"general",    "hindi":["khoon ki kami","anemia","khoon kam","khoon ki kami"]},
  ];

  static final Map<String, dynamic> _fallbackCategories = {
    "general":      {"label": "General",       "color": "#1565C0"},
    "neuro":        {"label": "Neuro",          "color": "#6A1B9A"},
    "eyes":         {"label": "Eyes",           "color": "#00838F"},
    "ent":          {"label": "ENT",            "color": "#0288D1"},
    "respiratory":  {"label": "Respiratory",    "color": "#01579B"},
    "cardiac":      {"label": "Cardiac",        "color": "#C62828"},
    "digestive":    {"label": "Digestive",      "color": "#2E7D32"},
    "liver":        {"label": "Liver",          "color": "#F57F17"},
    "urinary":      {"label": "Urinary",        "color": "#F9A825"},
    "reproductive": {"label": "Reproductive",   "color": "#AD1457"},
    "musculo":      {"label": "Muscles/Joints", "color": "#4E342E"},
    "skin":         {"label": "Skin",           "color": "#E65100"},
    "endocrine":    {"label": "Hormonal",       "color": "#558B2F"},
    "mental":       {"label": "Mental Health",  "color": "#00695C"},
  };
}