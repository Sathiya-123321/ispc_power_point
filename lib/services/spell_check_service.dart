/// Lightweight, offline spelling checker used by Review > Spelling.
///
/// It combines a compact English dictionary with a list of commonly
/// misspelled words. Suggestions are produced with an edit-distance search,
/// so the dialog can offer real replacements without any network access.
class SpellCheckService {
  SpellCheckService();

  static final RegExp _wordPattern = RegExp(r"[A-Za-z]+(?:'[A-Za-z]+)?");

  static const Map<String, String> _commonMisspellings = {
    'acheive': 'achieve',
    'adress': 'address',
    'alot': 'a lot',
    'arguement': 'argument',
    'basicly': 'basically',
    'becuase': 'because',
    'beleive': 'believe',
    'calender': 'calendar',
    'colum': 'column',
    'comming': 'coming',
    'completly': 'completely',
    'concensus': 'consensus',
    'copywrite': 'copyright',
    'definately': 'definitely',
    'dependancy': 'dependency',
    'diffrent': 'different',
    'dissapear': 'disappear',
    'enviroment': 'environment',
    'existance': 'existence',
    'experiance': 'experience',
    'familar': 'familiar',
    'finaly': 'finally',
    'foriegn': 'foreign',
    'freind': 'friend',
    'goverment': 'government',
    'grammer': 'grammar',
    'guarentee': 'guarantee',
    'happend': 'happened',
    'immediatly': 'immediately',
    'independant': 'independent',
    'knowlege': 'knowledge',
    'langauge': 'language',
    'liason': 'liaison',
    'maintainance': 'maintenance',
    'managment': 'management',
    'mispell': 'misspell',
    'neccessary': 'necessary',
    'noticable': 'noticeable',
    'occassion': 'occasion',
    'occured': 'occurred',
    'oppurtunity': 'opportunity',
    'paralel': 'parallel',
    'percieve': 'perceive',
    'persistant': 'persistent',
    'posession': 'possession',
    'prefered': 'preferred',
    'priviledge': 'privilege',
    'proffesional': 'professional',
    'recieve': 'receive',
    'recomend': 'recommend',
    'refered': 'referred',
    'relevent': 'relevant',
    'religous': 'religious',
    'remeber': 'remember',
    'resistence': 'resistance',
    'seperate': 'separate',
    'similiar': 'similar',
    'speach': 'speech',
    'succesful': 'successful',
    'supercede': 'supersede',
    'teh': 'the',
    'tommorow': 'tomorrow',
    'truely': 'truly',
    'unforseen': 'unforeseen',
    'untill': 'until',
    'vaccuum': 'vacuum',
    'vehical': 'vehicle',
    'wierd': 'weird',
  };

  /// Words accepted even though they are not in the general dictionary.
  static const Set<String> _allowedWords = {
    'ispc',
    'powerpoint',
    'pptx',
    'ppt',
    'smartart',
    'wordart',
    'webcam',
    'narration',
    'rehearsed',
    'autosave',
    'gridlines',
    'grayscale',
    'slideshow',
    'toolbar',
    'tooltip',
    'hyperlink',
    'hyperlinks',
    'placeholder',
    'placeholders',
    'webinar',
    'screencast',
    'undo',
    'redo',
    'rgb',
    'cmyk',
    'png',
    'jpeg',
    'jpg',
    'gif',
    'svg',
    'pdf',
    'mp3',
    'mp4',
    'wav',
    'api',
    'ui',
  };

  /// Compact dictionary of everyday English words plus presentation terms.
  static final Set<String> _dictionary = _dictionaryText
      .split(RegExp(r'\s+'))
      .where((word) => word.isNotEmpty)
      .toSet();

  static const String _dictionaryText = '''
a able about above accept access according account across act action active
activity actually add addition address advanced advice affect after again
against age ago agree ahead all allow almost alone along already also
although always amazing among amount an analysis and animal another answer
any anyone anything appear apple application apply approach April area argue
arm around art article as ask associate assume at audio August author
available avoid away baby back bad bag ball bank base basic be beautiful
because become bed been before begin behind being believe below best better
between beyond big bill bit black block blue board body book both box boy
break bring brother brown build building business but buy by call camera can
cancel candidate cannot cap car card care career carry case catch cause
center central certain chair chance change character charge chart check
child choice choose church city class clear click client close club color
column come comment commercial common community company compare computer
concern condition conference consider contact contain content continue
control conversation copy corporate correct cost could country couple course
court cover create current cut dark data date daughter day dead deal
debate decade decide decision deep defense degree design desk detail
determine develop development die difference different difficult dinner
direction director discover discuss discussion do doctor dog door down draw
dream drive drop during each early east easy eat economic edge education
effect effort eight either else email employee end energy enjoy enough enter
entire environment especially establish even evening event ever every
everyone everything evidence exactly example executive exist expect
experience expert explain eye face fact factor fail fall family far fast
father fear federal feel feeling few field figure fill film final finally
find fine finger finish fire firm first fish five floor focus follow food
foot force foreign forget form former forward four free friend from front
full fund future game garden general get girl give glass go goal good
government great green ground group grow growth guess gun guy hair half hand
hang happen happy hard have he head health hear heart heavy help her here
herself high him himself his history hit hold home hope hospital hot hotel
hour house how however huge human hundred husband idea identify if image
imagine impact important improve in include including increase indeed
indicate individual industry information inside instead interest
interesting international interview into investment involve issue it item
its itself job join just keep key kid kill kind kitchen know knowledge land
language large last late later laugh law lawyer lay lead learn least leave
left leg legal less let letter level lie life light like likely line list
listen little live local long look lose loss lot love low machine main
maintain major make man manage management manager many market matter may me
mean measure media medical meet meeting member memory mention message
method middle might military million mind minute miss mission model modern
moment money month more morning most mother mouth move movement movie much
music must my myself name nation national natural nature near nearly
necessary need network never new news next nice night no none nor not note
nothing notice now number occur of off offer office officer official often
oh oil ok old on once one only open operation option or order organization
other others our out outside over own owner page pain painting paper parent
part participant particular particularly partner party pass past patient
pattern pay peace people per perform performance perhaps period person
personal phone physical pick picture piece place plan plant play player
point police policy political politics poor popular population position
positive possible power practice prepare present president pressure pretty
prevent price private probably problem process produce product production
professional program project property protect prove provide public pull
purpose push put quality question quickly quite race radio raise range
rate rather reach read ready real reality realize really reason receive
recent recently recognize record red reduce reflect region relate
relationship religious remain remember remove report represent require
research resource respond response responsibility rest result return reveal
rich right rise risk road rock role room rule run safe same save say scene
school science score sea season seat second section security see seek seem
sell send senior sense series serious serve service set seven several shake
share she shoot short should shoulder show side sign significant similar
simple simply since sing single sister sit site situation six size skill
skin small smile so social society soldier some somebody someone something
sometimes son song soon sort sound source south space speak special specific
speech spend sport spring staff stage stand standard star start state
statement station stay step still stock stop store story strategy street
strong structure student study stuff style subject success successful such
suddenly suffer suggest summer support sure surface system table take talk
task tax teach teacher team technology television tell ten tend term test
than thank that the their them themselves then theory there these they thing
think third this those though thought thousand threat three through
throughout throw thus time to today together tonight too top total tough
toward town trade traditional training travel treat treatment tree trial
trip trouble true truth try turn two type under understand unit until up
upon us use usually value various very victim view violence visit voice vote
wait walk wall want war watch water way we weapon wear week weight well west
western what whatever when where whether which while white who whole whom
whose why wide wife will win wind window wish with within without woman
wonder word work worker world worry would write writer wrong yard yeah year
yes yet you young your yourself
able absolute academic accept access account achieve acquire across active
adapt address adjust admin advance advertise advice affect afford agent
agree allow almost alone along already also alter always amazing among
amount analyze angle announce annual answer anyone appear apply approach
appropriate approve area arrange arrive article artist aspect assess assign
assist assume attach attend attract author auto available average avoid
award aware background balance bar base basic basis beautiful become
before begin behavior benefit best better between beyond board boost brand
brief bring budget build button camera cancel candidate capture card career
carry category cause center certain challenge change channel chapter chart
choose circle claim class classic clear click client close cloud code
collect color column combine comment common company compare complete
complex computer concept concern conduct confirm connect consider contact
contain content continue control convert correct cost create creative
credit current custom customer damage dark data deal decide decision
default define degree deliver demand design detail develop device digital
direct display document double download draft drag draw drive drop easy
edit effect element email enable encode energy engine enhance enter entire
error event every exact example exchange execute expand expect experience
expert explain explore export express extend extra factor feature field
file fill final find finish first fit fix focus folder follow font form
format forward frame free full function future gallery general generate
global goal good graph graphic grid group guide handle header height help
hidden high highlight history home host hot icon idea image import improve
include increase index info input insert inside install instance interest
interface internal internet item join keep keyword large layout learn
leave left legal level library light line link list live load local lock
log logo look loop main manage mark master match media menu merge message
method middle mode model modify module monitor month more move movie multi
music name native near need network new next node normal note notice
number object office offset online open option order organize original
output page paint panel paper paragraph part paste path pattern pause
perform period permission photo picture place plain plan platform play
plus point poll position post power prefer prefix present preview
previous print private process produce product profile program project
prompt protect public publish pull push quality query quick quote radio
range rate read ready record recover reduce refer refresh region register
relate release remove rename repeat replace report request require reset
resize resource respond rest result resume return review rich right role
room root rotate row rule run safe sample save scale scene schedule
screen script search section secure select send server service session
set shape share sheet shift show side sign simple single site size slide
slideshow smart small smooth social source space speaker special speed
spell split stage standard start state status step stop storage store
story style submit success suggest support surface switch symbol system
table tab tag task team template text theme thread time title today tool
toolbar top topic total track transition translate tray tree trigger
trim true type undo unit update upload user value video view visible
voice volume web white width window word work world write zoom
the and for are but not you all any can had her was one our out day get
has him his how man new now old see two way who boy did its let put say
she too use that with have this will your from they know want been good
much some time very when come here just like long make many more only
over such take than them well were what with work
''';

  /// Returns the misspelled words in [text], preserving display casing and
  /// removing duplicates.
  List<String> checkSpelling(String text) {
    final List<String> issues = [];
    final Set<String> seen = {};
    for (final match in _wordPattern.allMatches(text)) {
      final word = match.group(0)!;
      if (word.contains("'")) continue;
      final normalized = word.toLowerCase();
      if (!_shouldCheck(normalized)) continue;
      if (_isKnown(normalized)) continue;
      if (seen.add(normalized)) issues.add(word);
    }
    return issues;
  }

  /// True when [word] is accepted by the dictionary.
  bool isKnownWord(String word) => _isKnown(word.toLowerCase());

  /// The first suggestion for [word], or an empty string when none is close.
  String firstSuggestion(String word) {
    final suggestions = suggest(word);
    return suggestions.isEmpty ? '' : suggestions.first;
  }

  /// Up to [limit] edit-distance suggestions for [word].
  List<String> suggest(String word, {int limit = 6}) {
    final normalized = word.toLowerCase();
    final direct = _commonMisspellings[normalized];
    if (direct != null) {
      return [direct, ..._nearbySuggestions(normalized, limit - 1)];
    }
    return _nearbySuggestions(normalized, limit);
  }

  List<String> _nearbySuggestions(String word, int limit) {
    if (limit <= 0) return const [];
    final int maxDistance = word.length <= 4 ? 1 : (word.length <= 7 ? 2 : 3);
    final List<_ScoredWord> scored = [];
    for (final candidate in _dictionary) {
      if ((candidate.length - word.length).abs() > maxDistance) continue;
      final distance = _editDistance(word, candidate);
      if (distance <= maxDistance) {
        scored.add(_ScoredWord(candidate, distance));
      }
    }
    scored.sort((a, b) {
      final byDistance = a.distance.compareTo(b.distance);
      if (byDistance != 0) return byDistance;
      return a.word.compareTo(b.word);
    });
    return scored.take(limit).map((entry) => entry.word).toList();
  }

  bool _isKnown(String word) {
    if (_commonMisspellings.containsKey(word)) return false;
    if (_dictionary.contains(word)) return true;
    if (_allowedWords.contains(word)) return true;
    // Simple plural/possessive forms of a known word.
    if (word.endsWith('s') &&
        _dictionary.contains(word.substring(0, word.length - 1))) {
      return true;
    }
    if (word.endsWith('es') &&
        _dictionary.contains(word.substring(0, word.length - 2))) {
      return true;
    }
    if (word.endsWith('ed') &&
        _dictionary.contains(word.substring(0, word.length - 2))) {
      return true;
    }
    if (word.endsWith('ing') &&
        _dictionary.contains(word.substring(0, word.length - 3))) {
      return true;
    }
    return false;
  }

  bool _shouldCheck(String word) {
    if (word.length <= 2) return false;
    // Leave acronyms (ISPC, PDF, URL) alone.
    if (word.toUpperCase() == word && word.length <= 6) return false;
    return true;
  }

  int _editDistance(String a, String b) {
    if (a == b) return 0;
    if (a.isEmpty) return b.length;
    if (b.isEmpty) return a.length;
    List<int> previous = List<int>.generate(b.length + 1, (i) => i);
    for (int i = 0; i < a.length; i++) {
      final current = List<int>.filled(b.length + 1, 0);
      current[0] = i + 1;
      for (int j = 0; j < b.length; j++) {
        final cost = a.codeUnitAt(i) == b.codeUnitAt(j) ? 0 : 1;
        final insertion = current[j] + 1;
        final deletion = previous[j + 1] + 1;
        final substitution = previous[j] + cost;
        current[j + 1] = insertion < deletion
            ? (insertion < substitution ? insertion : substitution)
            : (deletion < substitution ? deletion : substitution);
      }
      previous = current;
    }
    return previous[b.length];
  }
}

class _ScoredWord {
  final String word;
  final int distance;

  const _ScoredWord(this.word, this.distance);
}
