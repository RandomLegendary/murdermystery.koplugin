--[[-- Sentences, one per line. Each is shown at most once; after that, grammar.lua takes over. --]]
local L = {}
local function lines(s) local t = {} for l in s:gmatch("[^\n]+") do t[#t + 1] = l:match("^%s*(.-)%s*$") end return t end

L.gesture = lines([[sits very straight
does not take the chair offered
twists a handkerchief into a rope
looks at the door twice
lights a cigarette and forgets it
smiles as if at a party
grunts by way of greeting
stares at the wall
opens a notebook of prepared remarks
polishes a pair of spectacles
has plainly been crying
speaks in a whisper
paces up and down
slams a hand on the table
offers you a peppermint
settles in for a long talk
straightens every object on your desk
hums something out of tune
counts the buttons on a sleeve
has not slept, or is pretending so
keeps both gloves on
smells faintly of turpentine
asks for the window to be opened
asks for the window to be shut
laughs before you have said anything
folds a napkin into a bird
answers the question before it is asked
wears two wristwatches, both wrong
feeds crumbs to an invisible pigeon
reads your notes upside down, openly
drums on the arm of the chair
has ink on three fingers
shakes your hand a moment too long
refuses to shake your hand
takes the seat facing the mirror
keeps glancing at the clock
has brought a suitcase
arrives with a lawyer's card and no lawyer
peels an orange in one long strip
leans in as if to share a secret
yawns, and does not apologize
checks under the chair before sitting
wears mourning, and wears it well
hiccups throughout
rolls a coin across the knuckles
tears a matchbook to pieces
has a plaster on one thumb
admires your hat insincerely
stands to attention
sips cold tea with great care
hides a book behind the cushion
will not stop tidying
speaks to the portrait, not to you
wraps a shawl tighter, though it is warm
tries three chairs before choosing
keeps a hand over one pocket
bows, slightly
waits for you to speak, and waits, and waits
asks whether the recording has started
chews the end of a pencil]])

L.hello = lines([[I have nothing to hide, Inspector.
Ask, and let us be done with it.
You are wasting a good evening.
Oh, it is all too dreadful.
I knew you would want to see me.
Is it true there was blood?
How thrilling. Am I a suspect?
I had wondered when you would get to me.
Do make yourself comfortable.
Well?
Make it quick.
I don't like policemen.
I have drawn up a short account.
Let us be precise about this.
I took notes, naturally.
I still hear the clock striking.
I keep thinking it was a joke.
We were laughing only an hour before.
This is an outrage!
Do you know who I am?
I shall write to your superiors!
Now where shall I begin?
I do love a mystery, though not this sort.
I told them something would happen.
My doctor says I must not be upset.
You look younger than your photograph.
I was told there would be coffee.
Before you ask: no.
I dreamed this, you know. All of it.
Shall I speak slowly?
Is this going to be in the papers?
I have already told the constable everything.
I have not told the constable everything.
Forgive me, I am not myself today.
I suppose somebody has been talking.
I was hoping you would be taller.
You will want to write this down.
I will not cry. I promised myself.
You have mud on your shoes, Inspector.
Let me save you some trouble.
I read a great many detective stories.
Nobody ever asks me anything. How refreshing.
I came of my own free will.
My train leaves at nine.
I can give you five minutes.
I was beginning to feel left out.
What have the others said about me?
I should like it noted that I am cooperating.
Do we have to do this here?
There is a draft in this room. There is always a draft.
I am a simple person, Inspector.
I never forget a face. Or a slight.
Please, not so loud.
You do not waste time. Good.
It is always the quiet evenings.
I have seen worse, I am sorry to say.
Are you quite sure it was murder?
I suppose I had better sit down.
This chair was the victim's favorite.
Go on, then. Surprise me.]])

L.bye = lines([[May I go now?
I trust that is all.
Write it down exactly as I said it.
You do believe me, don't you?
Please, may I have some water?
I shall never sleep again.
Was that helpful?
You must come to dinner when this is over.
I should look at the others, if I were you.
That's the lot.
Nothing more to say.
Are we finished?
I can supply a copy.
You will find no inconsistency.
Kindly spell my name correctly.
Find whoever did this.
I should like to be alone.
Somebody ought to tell the family.
Now catch the real villain!
Good day to you!
I have never been so insulted!
I could go on, you know.
Such a pity about the carpet.
You look tired, Inspector. Eat something.
You know where to find me.
I will sign nothing without my glasses.
There. I feel much lighter.
Do not tell them I said so.
I expect you will want to check that.
If I remember more, I shall keep it to myself.
Somebody should water the plants.
I would lock your door tonight.
That is God's truth, Inspector.
Is there a reward?
I hope you are better at this than you look.
Ask me again tomorrow. I shall say the same.
My hands are cold. Are yours?
And that is all I ate, too.
I have a witness, but she is a parrot.
You may keep the pencil.
One last thing. No, never mind.
I miss the old inspector.
Send in the next one, shall I?
I would like my photograph back.
Will there be an inquest? I have nothing to wear.
You have been very patient.
Tell my mother I was brave.
I bear no grudge. Not any longer.
The truth is always shorter than people expect.
Mind the step on your way out.
I shall be in the garden, if it stops.
You have kind eyes. It is a pity about the job.
Burn those notes when you are done.
It was not me, if that was the next question.
I am sure it will all come out in the wash.
Do give my regards to the Commissioner.
Was there something in my tea?
One of us will not be at breakfast, I suppose.
I have said too much. Or too little.
Shut the door behind you. Firmly.]])

L.knew = lines([[We met years ago and never got on.
We met last winter and were civil, no more.
Better than most people did.
Hardly at all, whatever you may have heard.
{v}? Charming to your face.
{v}? A bully with good manners.
{v}? Generous, on a good day.
I admired the hat and little else.
I was invited. One did not refuse {v}.
I was summoned. One did not refuse {v}.
Everybody here had dealings with {v}.
We did business together, once.
We shared a table and nothing more.
I owed {v} a letter. I suppose I still do.
{v} never remembered my name. I remembered that.
We were friends until it became expensive.
I laughed at the jokes. It was safer.
{v} taught me chess, and how to lose.
I was paid to like {v}. I earned it.
We had not spoken since the regatta.
A godparent of mine, if you can believe it.
Neighbors. The hedge was a sore point.
{v} once pulled me out of a river, and never let me forget it.
Our families holidayed together. It rained.
I knew the voice better than the face. Telephones, you see.
We were at school together. That is never an advantage.
{v} collected people. I was a minor piece.
I typed the letters. You would be surprised.
We exchanged cards at Christmas. Short ones.
I thought {v} was a genius, and then I met {v}.
We were introduced twice, and neither of us mentioned it.
I was fond of {v}. Somebody had to be.
{v} read my palm once and stopped halfway.
We disagreed about a dog.
I had asked for a favor. I was still waiting.
We were rivals, then partners, then strangers.
I sold {v} a piano. It was a good piano.
{v} called me a friend in public. Only in public.
I nursed {v} through a fever. There was no thank-you.
We danced, badly, in another century.
I came to apologize, as it happens.
{v} owed me an explanation.
A voice on the stairs, mostly.
I never understood what {v} did all day.
We argued about everything except the weather.
{v} gave me my first job, and my first ulcer.
I was the one who did the introductions. I regret it.
We had an arrangement. It was working perfectly well.
I had only just arrived. I barely unpacked.
{v} cheated at croquet. That tells you everything.]])

L.ask_knew = lines([[How did you know {v}?
What was {v} to you?
Were you close to {v}?
You and {v}: friends?
When did you first meet {v}?
How would you describe {v}?
Did you like {v}?
What brought you and {v} together?
Tell me about {v}.
And your connection with {v}?]])
L.ask_night = lines([[What can you tell me about last night?
What did you see?
What do you know for certain?
Think back. What do you remember?
Is there anything you would swear to?
What did you notice?
Give me one solid fact.
What should I know about last night?
What would you tell a jury?
Leave out the gossip. What do you know?]])
L.ask_enemy = lines([[Who would want {v} dead?
Did {v} have enemies?
Whom should I be looking at?
Who gains by this?
Whom do you suspect?
Who had a reason?
Was anybody angry with {v}?
Who is not mourning?
Who lied to me tonight, in your opinion?
If you were me, whom would you question?]])
L.gossip = lines([[Ask {f}. They say {f} {g}.
I would look at {f}. The story is that {f} {g}.
Talk to {f}. It is no secret that {f} {g}.
You might try {f}. I have heard that {f} {g}.
{f}, obviously. {f} {g}.
It is not for me to say. But {f} {g}.
Has nobody told you? {f} {g}.
Well, {f} {g}. Make of that what you like.
I name no names. All right, one: {f} {g}.
Only that {f} {g}. Everyone knows it.
{f} {g}. I should not have said that.
Start with {f}. People forget that {f} {g}.
There was talk. They say {f} {g}.
If I were you? {f}. The servants say {f} {g}.
I like {f}, but the fact is that {f} {g}.
Look at who is sweating. {f} {g}, you know.
I overheard something: {f} {g}.
My money is on {f}. It seems {f} {g}.
{f} {g}. Or so I was told at breakfast.
Poor {f} {g}. It changes a person.]])

-- Around a key fact in a paper
L.open = lines([[My hands are still shaking.
I was told to say nothing, so I write it here.
I polish the silver and I notice things.
Took a walk round the premises.
Rain in my boots again.
Lamps trimmed, doors locked.
Keep this safe.
In case anything happens to me.
For the inspector only.
The ink has run, but not where it matters.
Most pages are about the weather.
Written by candle, to judge by the wax.
Forgive the spelling.
I am no hand at writing.
I could not say this in front of the others.
Taken down at the kitchen table.
Witness sober and sure.
Between two shopping lists:
After a recipe for glue:
Under a sum that does not add up:
Taken to finish the roll.
Slightly out of focus, but clear enough.
Found folded in a matchbox.
Found inside a left shoe.
Found under the tea caddy.
Found in the birdcage.
All in order, except the world.
Arrived on time. Left late.
The door was open a crack.
I was only dusting.
Sound carries in this place.
Heard twice, answered the same twice.
Given freely, under oath.
The page is stuck down with jam.
In shorthand, since deciphered:
The stamp is foreign, the hand is not.
The envelope had been steamed open.
On the back of a concert program:
In green ink, very small:
In the margin of a cookery book:
Somebody tried to burn this, and failed.
Pieced together from eleven scraps:
I do not hold with gossip, but facts are facts.
Nobody looks at me, so I look at everybody.
It was my evening off. I stayed anyway.
My wife says I should mention it.
I have kept this to myself since supper.
Three sugars, as usual, and then this.
I count things. It calms me.
The moon was out, so I saw it plainly.
I went back for my umbrella.
This was pinned behind a calendar.
The first line is crossed out. The second reads:
Not important, perhaps, but true.
I wrote it on my cuff so as not to forget.
I am sending this by the early post.
I had a clear view from the stairs.
They think the deaf hear nothing.
Put down at once, while it was fresh:
Underneath the crossword:
I was looking for the cat.
From the pocket of a coat nobody has claimed:
Copied out twice, in case one is lost.
You will have seen that the lamp was broken. I had a torch.
I have an excellent memory and no friends.
To whom it may concern, and it should.
Between the lines of a love letter:
A blot, a date, and then:
The dog barked. That is why I looked.
It took me a day to find the courage.]])
L.close = lines([[I would swear to it in church.
I have told nobody yet.
Nobody asked me, of course.
The sergeant agrees.
I have underlined it.
No room for error here.
Entry countersigned.
Do not trust anybody.
You did not get this from me.
The rest of the page is blank.
Then back to the weather.
It is underlined three times.
I would say so in court.
That is all I know, but I know it well.
Please do not use my name.
No changes were made.
Witness did not hesitate.
The pencil was pressed hard.
Dated and initialed.
The shadow gives it away.
The writer stands by it.
We have confirmed it since.
Time noted to the minute.
Signed, as always.
I stopped listening after that.
My knees ached for an hour.
Not disputed by any party.
The next page is missing.
Keep it to yourself.
Burn this. No, do not.
I have checked it twice.
Two others saw the same.
Make of it what you can.
I never liked any of them.
I wish it were not so.
After that I went to bed.
My tea went cold.
I remember, because the clock struck.
That is the honest truth.
The ink is the same throughout.
An expert has confirmed the hand.
I can show you the very spot.
I should have spoken sooner.
Then somebody called me away.
I thought nothing of it until this morning.
It gave me quite a turn.
Ask the cook if you doubt me.
And I was wearing my glasses.
There is a sketch, but it is poor.
I hope this helps. I hope it ends.
It cannot be explained away.
Photographed and filed.
I have never told a lie on paper.
A full stop, then nothing.
I leave it in your hands.
The rest concerns the laundry.
You may keep this.
I will not be thanked, I am sure.
There is a tear stain, or gravy.
God forgive whoever did it.
I was sober, for once.
So now you know as much as I do.
That part is certain.
The handwriting does not waver.
It is the last entry.
I have said it, and I am glad.
There was nobody else about.
I kept the stub as proof.
Please return the matchbox.
Yours, in haste.]])

L.found = lines([[{vfull}, {vrole}, was found dead a little after midnight.
{vfull}, {vrole}, was found dead before the clocks struck one.
By morning {vfull}, {vrole}, was dead, and nobody was sorry enough.
By morning {vfull}, {vrole}, was dead, and every face was a shade too calm.
Then somebody found the body of {vfull}, {vrole}.
{vfull}, {vrole}, had a full diary and, as of last night, no pulse.
The scream came at ten past eleven. {vfull}, {vrole}, did not hear it.
{vfull}, {vrole}, will not be coming down to breakfast.
Somebody knocked twice, then went in. {vfull}, {vrole}, had been dead an hour.
You never met {vfull}, {vrole}. You are too late by one evening.
The soup was still warm when they found {vfull}, {vrole}.
{vfull}, {vrole}, had promised an announcement at midnight. It was never made.
It took them an hour to notice that {vfull}, {vrole}, was not asleep.
One chair was empty this morning. It belonged to {vfull}, {vrole}.
The telegram to headquarters was four words long: {vfull} is dead. Come.
{vfull}, {vrole}, had asked for police protection. It arrives today, with you.
Whoever killed {vfull}, {vrole}, took the trouble to close the door softly.
They covered {vfull}, {vrole}, with a tablecloth and sent for you.
{vfull}, {vrole}, had made many enemies, and one of them was punctual.
There was a cry, a thud, and then no more {vfull}, {vrole}.
The last person to see {vfull}, {vrole}, alive is not telling.
Nobody touched anything, they say. {vfull}, {vrole}, certainly did not.
The doctor was called for {vfull}, {vrole}, and left without opening his bag.
{vfull}, {vrole}, died as the guests would later describe it: suddenly, and in character.]])

L.plea = lines([[The doors are locked. {N} {people} remain, and one of them is a murderer.
Nobody has left. {N} {people} remain, and one of them is a murderer.
All the keys are in your pocket. {N} {people} are waiting.
You have {n} {people}, a drawer full of papers and until dawn.
You have {n} {people}, a stack of papers and very little time.
{N} {people} are waiting for you. {N2} of them are honest.
There are {n} {people}, {n} stories, and one of the stories is false.
{N} {people} had the chance. One of them took it.
{N} {people} look at you. One of them looks a moment too long.
The list is short: {n} {people}. Cross out the innocent.
You line up the {n} {people} in your mind. One of them does not fit.
Somebody among these {n} {people} would like you to go home.
{N} {people} have been told to wait. One is hoping you are stupid.
It comes down to {n} {people} and what they will not say.
The constable has written down {n} names. You need one.
{N} {people}, and not one good alibi between them.]])

L.confess = lines([["{v} had it coming," says {f}, almost pleasantly.
"{v} had it coming," says {f}, to nobody in particular.
{f} laughs once. "How did you know?"
{f} sits down slowly. "I was so careful."
{f} puts on a pair of gloves. "It took you long enough."
{f} says nothing at all, and holds out both wrists.
{f} looks, for the first time, relieved.
"I would do it again," {f} tells you, "but with more patience."
"I would do it again," {f} tells you, "and I would not talk so much."
{f} makes for the door. The constable is standing in it.
{f} tries the door. You have the key.
The color goes out of {f}'s face, and stays out.
{f} looks at the others, one by one. None of them looks back.
"Prove it," says {f}. So you do.
{f} asks for a glass of water and does not drink it.
"You cannot imagine what it was like," {f} begins, and then does not go on.
{f} applauds, three times, very slowly.
"May I finish my tea?" asks {f}. You let that happen.
{f} closes both eyes. "I heard it in my sleep. I hear it now."
"The stupid thing," says {f}, "is that nobody else would have noticed."
{f} reaches for a pocket. The sergeant is faster. It was only a photograph.
{f} starts to cry, stops, and checks whether it worked.
"I want it known that I was provoked," says {f}. It is duly noted.
{f} corrects you on one detail, and so confirms all the rest.
"Tell them it was quick," says {f}.]])

L.after = lines([[The others file out without looking back.
Somebody finally opens a window.
The kettle is put on. It seems the only thing to do.
By noon the papers have it, with your name misspelled.
Outside, the weather is turning.
The clock, stopped since last night, begins to tick.
You put the cap back on your pen.
You close the file and ask for breakfast.
It will be a long drive home.
The constable asks how you knew. You say it was the papers. It was.
You keep one of the notes. Nobody needs to know which.
Your hat is where you left it. Not everybody here can say the same.
The dog, at last, stops barking.
Somebody begins to play the piano, badly, and nobody objects.
On the way out you straighten a picture.
The sergeant has already fallen asleep in the car.
A telegram is waiting for you. There has been another one.
You sleep for eleven hours and dream of nothing.
The innocent are the first to ask for their coats.
By spring, they say, the place will be sold.
You write the last line of the report, and cross it out.
In the silence that follows, somebody says thank you.
Your tea has gone cold again.
The sun comes up as if it knew nothing about it.
There is a train at nine. You mean to be on it.]])

L.title = lines([[Death Comes to {place}
Death Visits {place}
A Death at {place}
Who Killed {vfull}?
Farewell to {vfull}
The Trouble with {vfull}
The Enemies of {vfull}
A Knife at {place}
A Shadow over {place}
A Stranger at {place}
A Lie at {place}
A Whisper at {place}
A Grudge at {place}
The {p} Affair
The {p} Mystery
The {p} Business
The {p} Case
Murder at {place}
Malice at {place}
Silence at {place}
Midnight at {place}
The Secret of {vfull}
The Ruin of {vfull}
The Last Guest of {vfull}
Nobody Liked {vfull}
Nobody Mourned {vfull}
Everybody Knew {vfull}
Good Night, {vfull}
Not a Word about {v}
Five Minutes to {p}
What {v} Knew
One Lie Too Many
Somebody Closed the Door
An Evening at {place}
No Flowers for {v}
A Seat for {v}
The Trouble at {place}
Too Late for {v}
Remember {vfull}
The Man with the Wrong Hat
Ashes at {place}
The Quiet Ones
Nothing to Declare
A Perfectly Good Alibi]])
for i, t in ipairs(L.title) do if t:find("Wrong Hat") then L.title[i] = "The Wrong Hat" end end

L.mended = lines([[You lay it out piece by piece.
The facts leave no other way.
It all fits.
You put the last paper on the table.
There is only one answer left.
You have checked it three times.
Every road leads to the same place.
You tell it slowly, so that nobody can interrupt.
The pieces click, one after another.
You begin with the papers and end with a name.]])
L.lie = lines([[You had been told: "{l}" That was the lie.
In the interview you heard: "{l}" Not a word of it was true.
The statement was: "{l}" The papers proved it false.
"{l}" It sounded so reasonable. It was false.
It came apart on one sentence: "{l}" It could not be so.
One sentence gave it away: "{l}" It was a lie.
"{l}" Those words were in your notes from the start, and they were false.
Everybody else had told the truth. This was the exception: "{l}"
You read the statement back aloud: "{l}" Nobody in the room believes it now.
The lie was this: "{l}"]])
L.reason = lines([[The reason was as old as time: {m}.
The reason was in the papers all along: {m}.
Behind it all: {m}.
And why? You already knew: {m}.
It had begun long before last night, with {m}.
One word is enough for the motive: {m}.
The report will say: {m}.
In the end it came down to {m}.]])

L.form = lines([[diary|diary
letter|letter
sworn statement|police
notebook|ledger
snapshot|photo
scribbled note|note
work log|ledger
wire|telegram
testimony|legal
confession of eavesdropping|letter
postcard|letter
pocket diary|diary
report|police
shopping list|note
account book|ledger
affidavit|legal
unfinished letter|letter
calendar|diary
box camera|photo
memorandum|legal
sketchbook|note
prayer book|note
receipt book|ledger
dream journal|diary]])
return L
