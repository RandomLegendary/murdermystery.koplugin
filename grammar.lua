--[[--
Makes new text instead of picking it from a list. A rule is a pattern in which
"[a|b]" is a choice and "<name>" is another rule, so every rule describes a fixed
(very large) number of different texts, and text number i can be written directly.

Draws walk through those numbers with a fixed step that has no common factor with
the total. That visits every text exactly once before any text returns, and only
one number per rule has to be remembered.
--]]
local G = {}
local floor = math.floor

local RULES = {
    -- Building blocks. Objects are harmless on purpose: never a weapon or a room.
    oadj = "tarnished|broken|borrowed|tiny|painted|silver|wooden|rusty|foreign|lucky|stolen|monogrammed|dented|crooked|polished|leather|paper|brass|beaded|musical|velvet|half-finished|faded|worthless|priceless|secondhand|folding|chipped|striped|forgotten",
    onoun = "thimble|locket|button|pocket watch|teaspoon|snuffbox|compass|passport|postcard|matchbox|hatbox|cufflink|bookmark|keyring|music box|medal|marble|purse|doorknob|brooch|whistle|notebook|ticket stub|playing card|chess pawn|mousetrap|magnifying glass|picture frame|cigar box|perfume sample|sugar bowl|salt cellar|birdcage|violin case|shoehorn|monocle|napkin ring|bell jar|pincushion|fountain pen|theater program|coat hanger|lampshade|dog collar|calendar|toy soldier|tea caddy|railway timetable|letterhead|barometer",
    obj = "<oadj> <onoun>",
    color = "black|white|grey|scarlet|crimson|navy|bottle-green|mustard|lilac|rust-colored|cream|violet|pearl|chocolate|sky-blue|moss-green|salmon-pink|plum|silver|golden",
    stuff = "wool|silk|velvet|linen|tweed|cotton|lace|felt|corduroy|satin",
    cloth = "coat|waistcoat|shawl|cape|dressing gown|jacket|blouse|cardigan|robe|tunic|smock|blazer|raincoat|tailcoat|kimono|sweater",
    garment = "<color> <stuff> <cloth>",
    town = "Antwerp|Trieste|Cork|Leeds|Bruges|Odessa|Lisbon|Tangier|Riga|Geneva|Palermo|Bergen|Malta|Ostend|Vienna|Bordeaux|Galway|Utrecht|Cairo|Porto|Krakow|Marseille|Dover|Naples|Hamburg|Bath|Seville|Tromso|Lucerne|York|Zagreb|Ghent|Dundee|Nice|Salzburg|Cadiz|Turin|Bremen|Corfu|Delft",
    kin = "aunt|uncle|cousin|grandmother|grandfather|godmother|stepbrother|sister-in-law|landlady|piano teacher|dentist|nephew|first employer|old headmaster|bookbinder|fencing partner",
    kadj = "late|favorite|second|deaf|famous|poor|stubborn|rich|superstitious|youngest",
    person = "my <kadj> <kin> from <town>",
    badj = "one-eyed|grumpy|nervous|spoiled|half-blind|three-legged|fat|badly behaved|prizewinning|sleepy|jealous|talkative",
    beast = "parrot|terrier|cat|tortoise|canary|goat|poodle|donkey|rabbit|goose|pony|spaniel|hedgehog|raven",
    pet = "<badj> <beast>",
    meal = "[cold|burned|stale|boiled|pickled|leftover|lukewarm|salted] [toast|porridge|herring|cabbage|rice pudding|onion soup|potatoes|eggs|plums|oatcakes|beetroot|sardines]",
    act = "sits very straight|refuses the chair|looks at the door twice|hums out of tune|keeps both gloves on|smiles at nobody|speaks in a whisper|paces up and down|avoids the mirror|stands to attention|will not stop tidying|waits for you to speak|reads your notes upside down|yawns without apology|counts the ceiling beams|stares at your shoes|asks for the window to be shut|taps one foot|bows slightly|laughs too early|rubs both eyes|checks under the chair|leans against the wall|blushes for no reason|nods at everything|shakes your hand too long|does not blink|sighs like a kettle|talks to the portrait|holds on to the table",
    manner = "over and over|with great care|without looking at it|as if it might bite|under the table|for luck|with two fingers|until it squeaks|and then denies it|like a conjurer|in complete silence|with shaking hands",

    -- Interviews
    gesture = "[is wearing|has arrived in|is buttoned into|keeps smoothing|has spilled tea on|apologizes for] a <garment> and <act>|[turns|polishes|hides|examines|taps|weighs|opens and shuts|spins] a <obj> <manner> and <act>",
    hello = "[You remind me of|You have the eyes of|You talk exactly like|You are the image of|You walk like|I took you for] <person>[, Inspector|, if I may say so|, only taller|, only politer|, and that is no compliment|].|I have eaten nothing but <meal> since [yesterday|it happened|the police arrived|Sunday][, so forgive me|, so be quick|, so my mind is clear|, and it shows].|I was [told|warned|promised|assured] by <person> that the police would [be kinder|bring biscuits|come too late|want my fingerprints|ask about the money|never believe me].|I [packed|lost|sold|pawned|hid] a <obj> this morning, [so you may guess how I feel|if that interests you|and nobody has noticed|before you ask|and I regret it already].|[Do sit down|Mind the step|Excuse the mess|Speak up], my <pet> has [eaten|buried|stolen|chewed] my <obj>.",
    bye = "If you find a <obj>, it is mine, and I [want it back|shall not say how I lost it|would rather you burned it|am fond of it|will pay for it].|As <person> used to say, [least said, soonest mended|never trust a tidy desk|the soup tells you everything|a liar always buys the first round|one funeral leads to another|all guests are strangers|good shoes, bad conscience|nobody is ever only late].|I am going home to my <pet>, who [asks fewer questions|misses me|will need feeding|has better manners|has an alibi].|I shall write to <person> about [this|you|your hat|the way I was treated|tonight].|[Put down|Write|Note|Do not forget] that I [cooperated|was polite|wept|never raised my voice|offered you a seat] in my <garment>.",
    knew = "{v} once [sold|lent|gave|lost|returned|promised|showed] me a <obj> and [never mentioned it again|talked of nothing else|wanted it back|asked for a receipt|laughed about it for years|sent me the bill|swore me to secrecy].|We [met|quarreled|made peace|were introduced|did business|got lost] in <town>, over a <obj>.|{v} [was engaged to|was once sued by|played cards with|shared a house with|rescued|insulted|painted] <person>.|{v} [could not stand|adored|tried to buy|once kidnapped|kept asking after] my <pet>.|I [borrowed|admired|ruined|mended|mislaid] {v}'s <garment> in <town>, and that was that.",
    ask_knew = "[How|Where|When] did you [first meet|come to know|fall in with] {v}?|Was {v} [a friend|a nuisance|a customer|family|a stranger|good company|generous|honest] to you, or with you?|What would <person2> say about you and {v}?|What did you [owe|promise|give|tell|ask] {v}[ last week| this year| in <town>|]?|Did {v} ever [show|sell|lend|send|promise] you a <obj>?|Is it true that you and {v} [argued|laughed|lied] about a <obj> in <town>?",
    person2 = "[a neighbor|an enemy|your doctor|your banker|a good friend|the postman|your landlady|the vicar]",
    ask_night = "[Think back|Take your time|Look at me|Forget the others|Never mind your <obj>]: what do you [know|remember|swear to]?|What [one thing|single fact|detail] would you [tell|give|repeat to|swear before] [a jury|a judge|the Commissioner|your mother|a priest|the press|a notary], with one hand on a <obj>?|If I put a <obj> on the table and asked for one fact, what would it be?",
    ask_enemy = "Who would [cross the road to avoid|spit in the soup of|pay to be rid of|dance on the grave of|shed no tears for|lie about|profit from] {v}[, in your opinion| tonight| in the end|]?|Who [sent|would send] {v} a <obj> [without a card|with a threat|in pieces|out of spite]?",
    gossip = "[I have it from|I was told by|It came to me through|Do not say you heard it from|Ask, or write to,] <person>: {f} {g}.|[Over|Halfway through|Just after] a plate of <meal>, somebody told me that {f} {g}.|{f} {g}, and [I would bet my <obj> on it|my <pet> could have told you that|they know it as far away as <town>].",

    -- Papers
    damage = "[[Torn|Damp|Burned|Crumpled|Folded|Stained|Faded|Unsigned|Hidden|Sealed|Blotted|Misfiled|Pinned|Perfumed|Second|Unsent|Forgotten|Smudged|Dusty|Copied]|[Wrinkled|Yellowed|Rain-soaked|Wax-stained|Ink-stained|Scorched|Cut-up|Taped|Scented|Returned|Opened|Rescued|Numbered|Underlined|Half-eaten|Moldy|Trampled|Anonymous|Final|Secret]]",
    open = "[Found|Discovered|Hidden|Tucked|Pasted|Sewn] [inside|under|behind|beneath] a <obj>:|I was [looking for|mending|polishing|returning|wrapping|hiding|counting the price of|dusting] a <obj> when I [heard voices|looked up|noticed it|should have been asleep|saw everything|stopped to think].|[Written|Scribbled|Set down] on the back of a [bill|receipt|letter|photograph|menu] for a <garment>:|My <pet> [barked|woke me|ran off|would not settle|was sick|got out], and that is how I know.|I [promised|told|wrote to|swore to] <person> that I would be honest, so here it is:|[After|Before|During] a supper of <meal>, I made a note of this:",
    close = "I would [stake|bet|wager|swear on|pawn] my <obj> on it.|[Witnessed|Copied|Read aloud|Confirmed|Signed] by <person>.|[Attached|Enclosed|Pinned to this]: one <obj>, [as proof|for what it is worth|to be returned|with my apologies|slightly damaged].|I was [wearing|mending|carrying|brushing] my <garment> at the time, so I [remember it well|am quite sure|cannot be mistaken].|Please [tell|do not tell|write to|apologize to] <person>.|My <pet> [agrees|was there too|has not been the same since|is my witness].",
    mark = "The paper smells of [tobacco|lavender|fish|gunpowder|oranges|coal|floor polish|brandy|violets|camphor|wet dog|candle wax] and was [folded around|hidden under|found inside|pinned to|used to wrap|stuck to] a <obj>.|[Somebody|A child|A nervous hand|The victim|A clerk] has drawn a <pet> in the [margin|corner|top left|bottom right|middle].|It was [posted|delivered|returned|forwarded] from <town>, [without a stamp|twice|in the wrong envelope|by hand|weeks late|with a <obj>].|Whoever [read|folded|hid|copied] it last [had been eating|spilled] <meal>.",
    pmark = "[SENT FROM|VIA|DELAYED IN|REPEATED FROM] <TOWN> [AT DAWN|BY NIGHT RATE|TWICE|REPLY PAID]",
    TOWN = "ANTWERP|TRIESTE|CORK|LEEDS|BRUGES|ODESSA|LISBON|TANGIER|RIGA|GENEVA|PALERMO|BERGEN|MALTA|OSTEND|VIENNA|BORDEAUX|GALWAY|UTRECHT|CAIRO|PORTO|KRAKOW|DOVER|NAPLES|HAMBURG|SEVILLE|ZAGREB|GHENT|TURIN|CORFU|DELFT",
    wireend = "[REPLY TO|ASK FOR|LETTER FOLLOWS TO|WILL PAY IN|AM LEAVING FOR|WRITE CARE OF POST OFFICE] <TOWN> [BY|BEFORE|AFTER|NOT BEFORE] [MONDAY|TUESDAY|WEDNESDAY|THURSDAY|FRIDAY|SATURDAY|SUNDAY|NOON|DUSK|CHRISTMAS|THE FUNERAL|THE NEXT TRAIN]",

    -- The opening and the ending
    rain = "[A thin|A steady|A bitter|A warm|An endless|A spiteful|A whispering|A black] rain [fell on|blew across|drummed on|crept over|washed|blurred|emptied|beat down on] <outside> <spell>",
    snow = "[A silent|A heavy|A powdery|A wet|A blinding|A stubborn|A blue-white|A sudden] snow [buried|softened|covered|silenced|closed in on|settled on|hid|blew over] <outside> <spell>",
    fog = "[A yellow|A cold|A sour|A woolly|A creeping|A sea-green|A thick|A salty] fog [swallowed|clung to|hid|rolled over|erased|pressed on|crawled along|settled on] <outside> <spell>",
    wind = "[A dry|A howling|A restless|An icy|A fretful|A southern|A thieving|A hollow] wind [shook|tore at|searched|slammed into|whistled over|bullied|emptied|worried] <outside> <spell>",
    clear = "[A full|A thin|A red|A low|A pale|A cracked-looking|A cold|An early] moon [hung over|silvered|watched|lit|leaned over|sharpened|stared at|whitened] <outside> <spell>",
    storm = "[A dry|A distant|A furious|A purple|A second|An early|A muttering|A freak] thunderstorm [broke over|circled|lit up|rattled|battered|cut off|stalked|split] <outside> <spell>",
    outside = "the roofs|the gates|the road|the chimneys|the gardens|the old wall|the bridge|the telegraph poles|the empty yard|the hills|the lamps|the treetops|the churchyard|the river|the weathercock|the fences",
    spell = "all evening|until midnight|since noon|for the third night running|while the guests were at table|and did not let up|as it had the year before|just as the bells stopped|when the first scream came|and nobody went out|after a week of calm|like a bad omen",
    staff = "the porter|the cook|the gardener|a chambermaid|the bookkeeper|the postman|the night watchman|a messenger boy|the housekeeper|the doctor|the youngest maid|the chauffeur|the plumber|the caretaker|a deliveryman|the chaplain",
    Staff = "The porter|The cook|The gardener|A chambermaid|The bookkeeper|The postman|The night watchman|A messenger boy|The housekeeper|The doctor|The youngest maid|The chauffeur|The plumber|The caretaker|A deliveryman|The chaplain",
    mood = "<Staff> [has mislaid|has buried|is missing|refuses to part with|has sold|keeps polishing|has been given|has broken] a <obj>, and [nobody will say why|the bell rope has been cut|two letters have vanished|the clocks have been stopped|a window is open that was shut|the dog will not eat|there are muddy footprints on the ceiling|someone has been crying|the telephone is dead|the lamps have burned all day|one bed was not slept in|the wages have not been paid]",
    vrole = "a [ruthless|celebrated|much-feared|retired|penniless|charming|disgraced|brilliant|tireless|secretive|vain|generous|forgetful|quarrelsome|pious|fashionable] [collector|impresario|financier|critic|judge|surgeon|moneylender|matchmaker|fortune-teller|playwright|chef|conjurer|publisher|diplomat|general|shipowner|professor|jeweler|politician|art expert|composer|landlord|racehorse owner|hotelier] [with a weakness for|famous for losing|who had just sold|who never traveled without|who had once been arrested over|who was writing a book about|who had quarreled over|with a fortune in] a <obj>",
    found = "{vfull}, {vrole}, was found dead by <staff>, [next to|clutching|under|beside|leaning on|holding] a <obj>.|<Staff> [dropped a tray|screamed|fainted|said nothing for an hour|sent for the police|locked the door] on finding {vfull}, {vrole}, beside a <obj>.|[One|A] <obj> was [missing|broken|still warm|on the floor], and {vfull}, {vrole}, was dead.",
    plea = "{N} {people} [remain|are left|cannot leave|have been told to wait|are watching you], and one of them [is a murderer|has killed|hopes you are stupid|would like your train to leave|knows exactly what you will find][ tonight| by now|]. [On the table lies|In the hall they found|Somebody has handed you|Your only clue so far is] a <obj>.|You have {n} {people}, a <obj>, [a pile of papers|a drawer of papers|a trunk of papers|a table full of papers] and [until dawn|very little time|no sleep|one good pencil|cold coffee].",
    confess = "{f} [picks up|puts down|drops|hands you|stares at|breaks|pockets|throws] a <obj> and [says nothing more|laughs once|asks for a lawyer|begins to cry|looks relieved|tells you everything|holds out both wrists|says it was easy|makes for the door, too late|asks how you knew|corrects you on one detail|sits down on the floor].|\"I would have [gotten away with it|left for <town>|burned the rest|finished my tea|married well|been rich],\" says {f}, \"but for that <obj>.\"|\"It was [quick|stupid|necessary|almost beautiful|long overdue],\" says {f}, buttoning a <garment>.",
    after = "[On the way out|Before you leave|At the gate|On the train home|That evening], you find a <obj> in your pocket[ and keep it|, and no explanation| and send it back| and smile|, with a thank-you note].|<Staff> [brings you|offers you|sells you|forgets to charge you for] [a plate of|some|a bowl of] <meal>, and [you eat it all|it tastes of victory|nobody speaks|the sun comes up].|A telegram from <town> is waiting: [there has been another one|somebody has stolen|they are looking for] a <obj>.",
    mended = "You [put down|push aside|reach for|point at|turn over|tap on] a <obj> and [tell it slowly|begin with the papers|count the facts|say the name|leave no way out|let the silence work|go through it once more|explain].",
    lie = "[It came apart on|You never believed|The papers disproved|Nobody else confirmed|You underlined|What gave it away was] one sentence, [spoken over|written down beside|repeated over|sworn on] a <obj>: \"{l}\"",
    reason = "[The reason|The motive|The cause of it all|What lay behind it] was [hidden|waiting|written down] [beside|under|inside|behind] a <obj> [all along|from the start|for anyone to read]: {m}.",
    rules = "[Scratched into|Written on|Engraved on|Pasted on|Chalked on|Stitched into] a <obj> is your only rule: the papers are [genuine|true], the innocent [tell the truth|do not lie], and the killer's statement is false.|<Staff> hands you a <obj>. You [weigh it|nod|write a note] and [remember|repeat] what you know: papers are [genuine|true], the innocent are [honest|truthful], and the killer lies.",
    mtitle = "<damage> {t} from <town>",
    doctor = "[Coroner's report|Medical report|Doctor's findings], Dr. <sur>",
    ship = "[Star|Queen|Spirit|Pride|Maid|Rose|Duke|Bell|Song|Lady|Heart|Crown] of <place>",

    tadj = "Last|Cold|Silent|Crooked|Unfinished|Borrowed|Thirteenth|Velvet|Paper|Burning|Second|Missing|Folded|Broken|Painted|Empty|Yellow|Wrong|Hollow|Patient|Sleeping|Forged|Reluctant|Vanishing|Polite|Drowned|Gilded|Nameless|Restless|Invisible|Scarlet|Blind|Perfect|Forgotten|Stolen|Midnight|Whispering|Faithless|Final|Careful",
    tnoun = "Toast|Witness|Alibi|Waltz|Candle|Farewell|Promise|Hour|Letter|Glove|Key|Guest|Umbrella|Mirror|Mask|Chair|Envelope|Coat|Telegram|Clock|Orchid|Staircase|Inheritance|Violin|Portrait|Footprint|Passenger|Widow|Apprentice|Recipe|Parrot|Signature|Locket|Curtain|Nephew|Photograph|Lamp|Verdict|Bouquet|Supper",
    tcap = "Thimble|Locket|Teaspoon|Compass|Postcard|Matchbox|Brooch|Marble|Whistle|Doorknob|Monocle|Birdcage|Cufflink|Barometer|Lampshade|Pincushion|Music Box|Snuffbox|Calendar|Pawn",
    title = "The <tadj> <tnoun>|The <tnoun> and the <tcap>|{v} and the <tadj> <tnoun>|A <tcap> for {v}|The <tnoun> at {place}|{vfull} and the <tcap>|The Case of the <tadj> <tcap>|<tcap> and <tnoun>",

    -- The doctor
    cor_open = "Subject: {vfull}. [Examined|Seen|Declared dead] by [lamplight|candlelight|daylight|torchlight], [wearing|wrapped in|still in] a <garment>.|Subject: {vfull}. In the [left|right|inside] pocket: a <obj>[, nothing else|, and a return ticket to <town>|, wet through].",
    cor_w = "I [cannot say|do not know|would only be guessing] what was used: [the marks are unclear|it was wiped clean|the wound tells me little], and a <obj> [got in the way|is no help|was placed over it].",
    cor_r = "But the body [was moved|had been carried|was dragged] [on|under|in] a <garment>, so I [cannot say|do not know|would only be guessing] from where.",
    cor_o = "Beyond that, [a <obj> was found|somebody left a <obj>|there was a <obj>], and I [cannot explain it|draw no conclusion|leave that to you].",

    -- Motives. {s} full name, {f} first name, {v} the victim.
    m1 = "{s} [borrowed|had] [two|three|four|six|nine] [hundred|thousand] from {v} to [buy|insure|replace|import] a <obj>, and [missed every payment|paid back nothing|has until Friday].|Final demand. {v} will take {s}'s <garment>, then the house. [A <obj> was accepted as a first payment.|The bailiffs are coming from <town>.]|To <person>: \"{v} wants the money back by [Monday|Friday|noon]. Can you sell the <obj>? Yours, {f}.\"",
    m2 = "{f}: put the money in a <obj> and [leave|hide|send] it [by the gate|at the post office|on the usual bench], or I tell everyone about <town>. {v}.|Receipts for silence: {s} has paid {v} [seven|nine|eleven|thirteen] times because of a <obj>.|{v} has a photograph of {s} in <town>, wearing a <garment>, and [knows what it is worth|wants more each month|has named a price].",
    m3 = "When {v} dies, {s} receives [everything|the whole estate|the house|the shares], and {v}'s <pet> receives a <obj>. [It is to be changed next week.|The change has not been signed.]|Family tree, drawn by a lawyer in <town>: after {v}, the only living heir is {s}. [A <obj> marks the page.|Someone has ticked off the dead.]",
    m4 = "{v} danced with my love in <town>, in that <garment>, and I [held the coats|saw it all|went home alone]. {s}.|{s} wrote {v}'s name [nine|twelve|thirty] times and crossed it out each time. Pinned to it: a <obj>, meant for someone else.|\"You laughed at {v}'s jokes and gave away my <obj>. I will not forget it. {f}.\"",
    m5 = "Letter to {s}: \"Your [brother|sister|father|mother] would be alive if {v} had not [cut the costs|locked the door|lied about the weather|sold the lifeboat] in <town>. All we could send you is a <obj>.\"|{s} kept this list of those who died in <town>. At the bottom: \"{v} gave the order.\" [Folded in it: a <obj>.|The last name is underlined.]",
    m6 = "{s} made the first <obj> of its kind. {v} [sold|patented|exhibited] it in <town> [as a personal triumph|for a fortune|a week later].|Two drawings of a <obj>, one signed {s}, one signed {v}. [The first is older.|Even the mistakes are the same.] [Posted|Sent|Copied] from <town>.",
    m7 = "{s} is dismissed at once. Reason: a <obj>, [found in the wrong drawer|broken on a Sunday|and an unsuitable tone]. No reference will be sent to <town>. {v}.|\"After [nine|fifteen|twenty] years {v} gave me a <obj> and showed me the door. {f}.\"",
    m8 = "{v} wrote to <town> and had this answer: nobody there has heard of {s}, but they [miss|are looking for] a <obj>.|{v}'s notes on {s}: false name, false papers, a <garment> that belongs to [a dead man|somebody else|the army], and a past in <town>.",
    m9 = "Table four, <town>: {s} lost [the house|a year's pay|the business|the boat] to {v}, then a <obj>, then a <garment>.|{v} holds [six|eight|eleven] notes signed by {s}, all from one night in <town>, all due. [The last is for a <obj>.|The last is written on a menu.]",
    m10 = "{v} left {s} at the church in <town> with [ninety|forty|two hundred] guests and a <obj>.|Returned to {s} by {v}: one ring, one <obj>, one <garment>, no letter.",
    m11 = "The policy on {v}'s life pays {s} [double|triple|in full] [this month only|if it happens away from home|without questions]. The agent in <town> received a <obj> as thanks.|{s} asked the agent in <town> [twice|three times|by telephone] how soon the company pays if {v} should die. [Doodled beside it: a <obj>.|The agent kept a note of it.]",
    m12 = "Inside every <obj> shipped by {v} from <town>: [gold dust|diamonds|banknotes|opium]. The stamps lead to {s}, and {v} is ready to say so.|{s}: the crates from <town> were opened. {v} will talk to the customs men unless the <obj> [arrives|is returned] by Friday.",
    m13 = "{v} was given the post that {s} had [waited for|prepared for|been promised] for [nine|twelve|twenty] years. {s} was given a <obj>.|If {v} cannot serve, the post in <town> goes to {s}. [A <obj> was used as ballot box.|The vote was repeated twice.]",
    m14 = "{v} told all of <town> that {s} has the [talent|charm|honesty|brains] of a <obj>. [Everybody laughed.|The papers printed it.]|\"I have seen a <pet> do it better,\" wrote {v} of {s}. [Every contract in <town> was cancelled.|It ended a career.]",
    m15 = "In <town>, {v} married {s}, with a <obj> for a ring. [Neither has told a soul.|It was never undone.]|{s} signs as {v}'s [lawful|wedded|legal] spouse in a hotel register in <town>. [Room service: a <obj>.|Nobody here knew.]",
    m16 = "{v} bought the family land of {s} for a <obj> and a signature, while [the owner was ill|nobody could read the contract|the lawyer was in <town>].|{s} begs {v} to sell back the [graves|farm|mill|woods]. {v}'s answer: a <obj>, [returned|broken|by post], and one word: no.",
    m17 = "{v} gave the police in <town> one name: {s}. The reward was a <obj> and a ticket home.|\"We were both in it, {v}. Only I went to prison. I have had [five|seven|nine] years to think about you, with nothing but a <obj>. {s}.\"",
    m18 = "The <obj> that {v} bought from {s} in <town> was made [last month|from soap|in a garden shed]. {v} is going to [the police|the papers|court].|{v} paid {s} a fortune for a <obj>. [Scratched|Painted|Stamped] underneath, in small letters: made in <town>.",
    m19 = "The families of {s} and {v} have not spoken since a <obj> [was stolen|was broken|went missing] in <town>, and [four|six|nine] people have died of it.|{f} was taught one prayer as a child, and it ends with the name {v}. [A <obj> was kept as a reminder.|It was said facing <town>.]",
    m20 = "{v} loosened one screw in <town>, and {s} [fell|crashed|nearly drowned]. The screw was found in a <obj>.|{s} would have won in <town>. {v} had bet on somebody else and [paid the mechanic|bribed the doctor|hid the map] with a <obj>.",
    m21 = "{v} saw {s} [bury|burn|sink|sell] a <obj> in <town> on the night of the crime, and will say so in court.|{v} knows what {s} did in <town>, and has kept the <garment> with the stain on it.",
    m22 = "{f} loved somebody in <town>. {v} [burned the letters|lied about the date|sent the wrong ticket] and kept the <obj>.|\"{v} told me you were dead, {f}. I married in <town>. I still have your <obj>.\"",
    m23 = "{s} put everything into {v}'s [bank|railway|gold mine|theater] in <town>. What is left is a <obj>.|{v} promised {s} a fortune from a <obj> factory in <town>. There was no factory.",
    m24 = "TO {v} STOP THE <obj> FROM <town> WAS STOLEN FROM MY FAMILY STOP RETURN IT STOP {s}|TO {v} STOP I HAVE FOLLOWED MY <obj> FROM <town> TO YOUR DOOR STOP GIVE IT BACK STOP {s}",

    -- Names and labels
    fa = "Al|Bel|Cor|Dor|El|Fel|Gal|Hel|Is|Jor|Kal|Lor|Mar|Ner|Or|Pal|Quor|Ros|Sel|Tam|Ul|Val|Wil|Xan|Yol|Zel|Bran|Clem|Dray|Esk|Fen|Grel|Hol|Ing|Jas|Kes|Lin|Mor|Nim|Ott|Per|Quil|Rav|Sor|Thal|Um|Ver|Wen|Yas|Zor",
    fm = "a|e|i|o|en|an|is|ar",
    namef = "<fa><fm>[bella|dine|line|lia|nora|ra|sa|tta|ria|vine|mina|dora|lind|wyn|netta|rosa|sine|thea|lotte|berta]",
    namem = "<fa><fm>[bert|mund|ric|ton|ver|dor|go|mir|nard|vin|brand|fried|ldo|rius|stan|wald|ric|lam|mon|dan]",
    sur = "[Ash|Bell|Black|Bram|Carr|Crow|Dun|Ever|Fair|Fen|Grim|Hal|Hart|Haw|Holl|Kest|Lang|Lock|Mar|Mer|Mill|Nor|Oak|Pem|Quill|Rav|Red|Sal|Sker|Stan|Thorn|Tre|Van|Wake|Wex|Whit|Win|Wood|Wren|Yar|Alder|Birch|Cald|Dray|Ells|Fother|Gar|Hazel|Ing|Jes|Kil|Lind|Mallow|Nettle|Os|Pen|Quar|Rook|Sten|Thistle|Ul|Vester|Wither][|er|el|ing|en][bourne|brook|by|combe|croft|dale|den|ditch|field|ford|gate|grave|ham|hurst|kin|ley|low|man|mere|mont|more|ridge|row|shaw|stead|ston|thorpe|ton|wick|win|worth|bridge|cott|holt|lock|nell|pool|sby|well|wood]",
    place = "[||||Great |Little |Upper |Nether |Old |Far ][Alder|Barrow|Bleak|Bracken|Cold|Copper|Crooked|Dead|Drift|Ember|Fallow|Frost|Gallows|Glass|Harrow|Hollow|Iron|King's|Lantern|Low|Marsh|Mist|Moth|Nether|Owl|Pitch|Quiet|Raven|Rook|Salt|Saint|Shadow|Silver|Sorrow|Stone|Tarn|Thistle|Under|Wether|Wolf][bank|bay|beck|bridge|burn|castle|cliff|cross|fall|fell|fleet|ford|garth|gate|glen|haven|heath|hill|holm|lake|marsh|mere|minster|moor|mouth|pool|reach|shore|stead|stow|thwaite|vale|water|well|wick|wold|wood]",
    wadj = "[[Old|Rusty|Heavy|Antique|Broken|Borrowed|Ornate|Plain|Spare|Cracked|Stained|Costly|Cheap|Dented|Bent|Foreign|Engraved|Oiled|Hollow|Weighted|Sharp|Blunt|Royal|Stolen|Polished|Dusty|Lucky|Cursed|Signed|Rare|Short|Long|Second|Worn|Painted|Striped|Scorched|Frosted|Prized|Wrapped]|[Lisbon|Vienna|Ghent|Cork|Riga|Cairo|Malta|Bergen|Porto|Dover|Naples|Bath|Turin|Delft|Seville|Zagreb|Geneva|Odessa|Palermo|Utrecht]|[Sturdy|Slender|Unpaid-for|Auctioned|Inherited|Labeled|Nameless|Repaired|Oversized|Unwashed|Forged|Missing|Loaned|Smuggled|Priceless]|[Tiny|Huge|Odd|Sticky|Cold|Warm|Wet|Scented|Hidden|Third|Twin|Family|Wartime|Seaside|Circus|Garden|Sunday|Stage|Museum|Army]]",
    radj = "[[Old|New|Blue|Red|Green|Small|Great|Lower|Upper|Inner|Outer|Cold|Dark|Lost|Grand|Second|Long|Sunken|Locked|Dusty|Yellow|White|Black|Secret|Round|Narrow|Royal|Plain|Painted|Gilded|Former|Private|Spare|Silent|Damp|Golden|Crooked|Empty|Hidden|Quiet]|[Amber|Jade|Violet|Silver|Copper|Ivory|Rose|Olive|Scarlet|Pearl]|[North|South|East|West|Corner|Winter|Summer|Guest|Family|Second-best|Marble|Oak|Cedar|Mirrored|Vaulted|Tiled|Bare|Crowded|Drafty|Haunted|Candlelit|Flooded|Borrowed|Unused|Best]]",
    jadj = "[[disgraced|former|amateur|famous|part-time|self-taught|ambitious|unlucky|award-winning|semi-retired|traveling|celebrated|reluctant|overworked|bankrupt|fashionable|old-fashioned|third-generation|provincial|eccentric|newly married|left-handed|much-traveled|unpaid|honorary|misunderstood|well-connected|near-sighted|freelance|once-great|aspiring|notorious|respectable|teetotal|widowed|exiled|bilingual|punctual|gifted|humble]|[cheerful|gloomy|suspicious|sleepless|nervous|elegant|untidy|silent|talkative|forgetful|pious|daring|thrifty|reckless|shy|proud|jealous|homesick|impatient|courteous]]",
}

-- Parse "a|b[c|d]<rule>" into { alt, ... }; an alternative is a list of parts.
local compiled = {}
local compile
local function parse(s, i)
    local alts, seq, buf = {}, {}, ""
    local function flush() if buf ~= "" then seq[#seq + 1] = buf buf = "" end end
    while i <= #s do
        local ch = s:sub(i, i)
        if ch == "[" then
            flush()
            local node
            node, i = parse(s, i + 1)
            seq[#seq + 1] = node
        elseif ch == "]" then
            break
        elseif ch == "|" then
            flush()
            alts[#alts + 1] = seq
            seq = {}
        elseif ch == "<" then
            flush()
            local e = s:find(">", i, true)
            seq[#seq + 1] = compile(s:sub(i + 1, e - 1))
            i = e
        else
            buf = buf .. ch
        end
        i = i + 1
    end
    flush()
    alts[#alts + 1] = seq
    local total = 0
    for _, a in ipairs(alts) do
        local c = 1
        for _, part in ipairs(a) do if type(part) == "table" then c = c * part.count end end
        a.count = c
        total = total + c
    end
    alts.count = total
    return alts, i
end
function compile(name)
    if not compiled[name] then compiled[name] = parse(assert(RULES[name], name), 1) end
    return compiled[name]
end
local function write(node, i, out)
    local alt
    for _, a in ipairs(node) do
        if i < a.count then alt = a break end
        i = i - a.count
    end
    for _, part in ipairs(alt) do
        if type(part) == "string" then out[#out + 1] = part
        else
            write(part, i % part.count, out)
            i = floor(i / part.count)
        end
    end
    return out
end

local function gcd(a, b) while b ~= 0 do a, b = b, a % b end return a end
local steps = {}
local function stepFor(n)
    if not steps[n] then
        local step = math.max(1, floor(n * 0.6180339887))
        while gcd(step, n) ~= 1 do step = step + 1 end
        steps[n] = step
    end
    return steps[n]
end

--- Draw a text that hasn't been drawn before. Each alternative of a rule walks on
-- its own, so short ones come up as often as long ones; a finished one is skipped.
-- `walk` remembers { position, used } per alternative. Returns an id for G.text.
function G.draw(name, walk, rng, key)
    key = key or name
    local alts = compile(name)
    local best, least
    for _, k in ipairs(rng:shuffle((function() local t = {} for i = 1, #alts do t[i] = i end return t end)())) do
        local w = walk[key .. "#" .. k]
        local left = w and w[2] >= alts[k].count and 1e15 or 0 -- all used: last resort
        local score = left + (w and w[2] or 0)
        if not least or score < least then best, least = k, score end
    end
    local n, id = alts[best].count, key .. "#" .. best
    local w = walk[id]
    local pos = w and (w[1] + stepFor(n)) % n or floor(rng:next() / 2147483647 * n) % n
    walk[id] = { pos, (w and w[2] or 0) + 1 }
    return { best, pos }
end
function G.text(name, id)
    local alt = compile(name)[id[1]]
    return table.concat(write({ alt }, id[2], {}))
end
function G.count(name) return compile(name).count end
G.RULES = RULES

return G
