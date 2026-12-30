import Foundation

struct ProductGroup: Hashable, Identifiable {
    var name: String
    var emoji: String
    var department: String
    var id: String { name }
}

/// Varegruppene appen kjenner igjen av seg selv.
///
/// Format per linje: Gruppe|ikon|nøkkelord. Et nøkkelord med «=» foran må være et helt ord.
/// Uten «=» treffer det også inni sammensatte ord, og siste ledd teller mest:
/// «tomatsuppe» er en suppe, ikke en tomat.
enum Catalog {
    static let otherGroup = "Uten gruppe"
    static let depositGroup = "Pant"

    private static let table = """
    # Meieri og egg
    Rømme|🥣|rømme,romme,rømmekolle,crème fraîche,creme fraiche,cremefraiche
    Melk|🥛|melk,=mjølk,helmelk,lettmelk,skummet,skummetmelk,lettm,helm,melange melk,havredrikk,havremelk,soyadrikk,mandeldrikk,laktosefri melk
    Sjokolademelk og iskaffe|🧋|sjokomelk,sjokolademelk,iskaffe,litago,=yt,proteinshake,=cocio
    Yoghurt|🍶|yoghurt,yogurt,yog,skyr,=kesam,kvarg,biola,cultura,go morgen
    Ost|🧀|=ost,gulost,hvitost,brunost,norvegia,jarlsberg,synnøve,smøreost,philadelphia,kremost,parmesan,mozzarella,cheddar,brie,feta,fetaost,revet ost,gudbrandsdal,fløtemysost,cottage cheese,halloumi,ridderost,snøfrisk,burrata
    Smør og margarin|🧈|=smør,meierismør,smøremyk,bremykt,brelett,margarin,melange,=soft flora,vita hjertego,lurpak
    Fløte|🥛|fløte,kremfløte,matfløte,kremf,vaniljekrem,=piano
    Egg|🥚|=egg,frokostegg,eggehvite,egg frittgående,økologiske egg,=egg12
    # Brød og bakevarer
    Brød|🍞|brød,kneipp,kneippbrød,loff,baguette,baguett,ciabatta,rundstykke,rundstykker,grovbrød,surdeig,polarbrød,toastbrød,pitabrød,=pita,naan,focaccia,hamburgerbrød,pølsebrød
    Lomper og lefser|🫓|lompe,lomper,lefse,lefser,tortilla,tortillalefser,wrap,flatbrød
    Knekkebrød og kjeks|🍘|knekkebrød,wasa,=kjeks,kjeks,cookies,riskaker,maiskaker,sørlandschips kjeks,ritz,smørbrødkjeks
    Kaker og boller|🥐|=kake,kake,bolle,boller,skolebolle,wienerbrød,muffins,croissant,donut,berliner,kanelsnurr,kanelbolle,formkake,sjokoladekake,vaffel,vafler,pepperkake,marsipan
    # Kjøtt og pålegg
    Kjøttdeig|🥩|kjøttdeig,karbonadedeig,kjøttd,karbonaded,kyllingdeig,familiedeig,deig storfe,svinedeig
    Kylling og kalkun|🍗|kylling,kyllingfilet,kyll,kyllinglår,kyllingvinger,kalkun,prior filet,kylling strimlet
    Svin|🥓|bacon,svinekoteletter,koteletter,svinefilet,ribbe,juleribbe,ytrefilet svin,indrefilet svin,nakkekoteletter,pulled pork,svineknoke,=medister
    Storfe|🥩|biff,entrecote,entrecôte,indrefilet,ytrefilet,oksekjøtt,høyrygg,storfe,grytekjøtt,flatbiff,roastbiff,oksestek
    Lam|🍖|lam,=lam,pinnekjøtt,lammelår,fårikålkjøtt,lammekjøtt,=får,fenalår
    Pølser|🌭|pølse,pølser,grillpølse,wiener,wienerpølse,bratwurst,chorizo,kjøttpølse,=leiv vidar
    Kjøttkaker og burgere|🍔|kjøttkaker,karbonader,hamburger,burger,kjøttboller,=hamb
    Pålegg|🥪|skinke,kokt skinke,salami,servelat,leverpostei,spekeskinke,pålegg,kaviar,makrell i tomat,=makrell,syltetøy,nugatti,nutella,peanøttsmør,=sunda,prim,majones,mills kaviar,rekesalat,italiensk salat,=stabbur-makrell,honning,sjokade
    # Fisk
    Fisk og sjømat|🐟|fisk,laks,laksefilet,torsk,torskefilet,=sei,ørret,reker,=reke,scampi,fiskekaker,fiskepinner,fiskeboller,fiskegrateng,krabbe,blåskjell,=sild,tunfisk,gravlaks,røkelaks,klippfisk,lutefisk,sushi
    # Frukt og grønt
    Banan|🍌|banan,bananer
    Epler|🍎|eple,epler,pink lady,granny smith,royal gala
    Appelsin og sitrus|🍊|appelsin,appelsiner,klementin,klementiner,mandarin,sitron,sitroner,lime,grapefrukt
    Bær|🍓|jordbær,blåbær,bringebær,bjørnebær,tyttebær,multer,bær
    Druer|🍇|druer,=drue
    Annen frukt|🥝|avokado,mango,ananas,=melon,vannmelon,galia,=kiwi frukt,kiwi gul,plomme,plommer,pære,pærer,fersken,nektarin,granateple,=frukt,fruktposer
    Poteter|🥔|potet,poteter,mandelpotet,søtpotet,bakepotet
    Tomat|🍅|tomat,tomater,cherrytomat,cherrytomater,klasetomat,plommetomat
    Agurk og squash|🥒|agurk,squash,slangeagurk
    Løk|🧅|=løk,gulløk,rødløk,vårløk,hvitløk,purre,purreløk,sjalottløk
    Salat|🥬|salat,isberg,isbergsalat,ruccola,=rucola,spinat,romanosalat,crispi,salatmix
    Andre grønnsaker|🥕|gulrot,gulrøtter,paprika,brokkoli,blomkål,=kål,hodekål,rødkål,surkål,kålrot,rosenkål,=mais,maiskolber,sopp,sjampinjong,selleri,asparges,ingefær,chili,=erter,sukkererter,aubergine,bønner,=reddik,grønnsaker,rødbet,pastinakk
    Urter|🌿|basilikum,persille,koriander,dill,gressløk,=mynte,timian,rosmarin
    # Tørrvarer og middag
    Pasta og ris|🍝|pasta,spaghetti,makaroni,penne,fusilli,tagliatelle,lasagneplater,nudler,=ris,jasminris,basmatiris,basmati,risotto,couscous,bulgur,quinoa,grøtris
    Mel og baking|🥣|hvetemel,=mel,speltmel,sukker,melis,bakepulver,gjær,vaniljesukker,kakao,maizena,=natron,kokesjokolade,sirup,havregryn,=gryn,potetmel,perlesukker
    Frokostblanding|🥣|frokostblanding,cornflakes,müsli,musli,granola,havrefras,cheerios,weetabix,lion cereal,4-korn,leksands
    Hermetikk|🥫|hermetisk,hakkede tomater,hermetiske,kikerter,kidneybønner,=bønner tomat,maiskorn,oliven,sylteagurk,soltørket,kokosmelk,tomatpuré,tomatpure,tomatbønner
    Sauser og krydder|🧂|ketchup,sennep,dressing,=saus,saus,pesto,taco,tacokrydder,krydder,=salt,pepper,buljong,soya,sriracha,remulade,aioli,bearnaise,brun saus,=eddik,balsamico,tacosaus,tacoskjell,guacamole,salsa,hummus
    Matolje|🫒|olivenolje,rapsolje,matolje,solsikkeolje,=olje,kokosolje
    Supper og ferdigmat|🍲|suppe,toro,lapskaus,ferdigrett,fjordland,grateng,lasagne,=gryte,grøt,risgrøt,salatboks,poke bowl
    Pizza|🍕|pizza,grandiosa,big one,pizzabunn,pizzasaus,calzone
    Frossenmat|🧊|pommes frites,=pommes,vårruller,frossen,frosne,dypfryst,findus wok,wok
    Vegetar|🌱|tofu,falafel,vegetar,vegansk,hälsans,plantebasert,quorn,linser
    # Snacks og godteri
    Snacks|🍿|chips,potetgull,popcorn,sørlandschips,ostepop,nøtter,peanøtter,cashew,mandler,=dip,dipmix,tortillachips,nachos,pistasj,maarud,saltstenger,nøtteblanding
    Sjokolade|🍫|sjokolade,melkesjokolade,kvikk lunsj,kvikklunsj,=freia,firkløver,=twist,smash,snickers,=mars,kinder,=daim,japp,stratos,troika,toblerone,=nidar,=marabou
    Godteri|🍬|godteri,smågodt,lakris,vingummi,=laban,haribo,bamsemums,seigmenn,=non stop,nonstop,tyggis,tyggegummi,=extra,=ifa,pastiller,drops,=malaco,=påskeegg
    Is|🍦|=is,iskrem,saftis,=kroneis,pinneis,hennig olsen,diplom-is,=krone-is,sandwich is
    # Drikke
    Brus|🥤|brus,cola,coca-cola,coca cola,pepsi,pepsi max,solo,=fanta,sprite,=urge,=villa,=7up,7-up,champis,=mozell,julebrus,ginger ale,tonic
    Energidrikk|⚡️|energidrikk,red bull,redbull,=monster,=burn,=battery,=nocco,=celsius
    Vann|💧|=vann,farris,imsdal,mineralvann,=bonaqua,=voss vann,=olden,=isklar,kullsyre
    Juice og saft|🧃|juice,appelsinjuice,eplejuice,smoothie,nektar,saft,husholdningssaft,=sunniva,=fun light,bringebærsaft,lerum,=zeroh
    Kaffe|☕️|kaffe,filterkaffe,friele,evergood,nescafe,kaffekapsler,espresso,=ali,latte,cappuccino,americano
    Te og kakao|🍵|=te,twinings,lipton,grønn te,urtete,o'boy,rett i koppen,isteblanding,iste
    Øl og cider|🍺|=øl,pils,pilsner,hansa,ringnes,=ipa,=frydenlund,=dahls,=aass,=carlsberg,=heineken,=tuborg,cider,=corona,=mack,=borg,lettøl,juleøl,=somersby
    Vin og brennevin|🍷|=vin,rødvin,hvitvin,musserende,prosecco,champagne,=cava,akevitt,=gin,vodka,whisky,=rom,likør,riesling,chardonnay,pinot noir,rosévin,=rosé
    # Husholdning
    Toalettpapir|🧻|toalettpapir,toalettp,dopapir,=lambi,toapapir
    Tørkepapir|🧻|tørkepapir,kjøkkenpapir,tørkerull,husholdningspapir,servietter,serviett,lommetørkle
    Vaskemiddel|🧺|vaskemiddel,=omo,ariel,tøyvask,=blenda,=milo,tøymykner,comfort,flekkfjerner,vaskekapsler,=neutral,klesvask
    Oppvask|🍽️|oppvask,oppvaskmiddel,oppvasktabletter,zalo,=sun,finish,maskinoppvask,skylleglans,oppvaskbørste
    Rengjøring|🧽|rengjøring,ajax,=jif,grønnsåpe,klorin,universalspray,mopp,svamp,microfiberklut,klut,kluter,støvsugerpose,støvsugerposer,vindusvask,=salmi,skurekrem,avløpsåpner,plumbo,toalettrens,skrubb
    Poser og folie|🛍️|bærepose,=pose,poser,søppelsekk,søppelsekker,avfallssekk,avfallssekker,avfallspose,fryseposer,plastfolie,aluminiumsfolie,=alufolie,bakepapir,matpapir,bæreposer,brødpose,plastpose,papirpose
    Lys og fyrstikker|🕯️|telys,stearinlys,kubbelys,kronelys,=lys,fyrstikker,lighter,tennbriketter,opptenning,grillkull,briketter,=ved,vedsekk
    Batterier|🔋|batteri,batterier,duracell,=varta,knappcelle
    Kjøkkenutstyr|🍳|stekepanne,kjele,gryte,kniv,skjærebrett,tallerken,tallerkener,kopp,kopper,glass drikke,vinglass,bestikk,matboks,termos,kjøkkenvekt,bakebolle,stekespade
    # Hygiene og helse
    Tannpleie|🪥|tannkrem,tannbørste,solidox,colgate,zendium,tanntråd,munnskyll,flux,sensodyne
    Hår og kropp|🧴|sjampo,shampoo,balsam,dusjsåpe,dusj,deodorant,=deo,håndsåpe,=såpe,bodylotion,krem,barberhøvel,barberblad,barberskum,=nivea,=dove,sunsilk,hårspray,=lano,fuktighetskrem,solkrem,hårfarge,q-tips,bomull
    Bind og tamponger|🩹|=bind,tampong,tamponger,libresse,truseinnlegg,=ob
    Medisin og plaster|💊|paracet,ibux,ibuprofen,paracetamol,plaster,nesespray,otrivin,=zyrte,allergi,cetirizin,hostesaft,=pinex,strepsils,voltaren,resept,medisin
    Vitaminer|💊|vitamin,vitaminer,tran,omega-3,omega 3,=nycoplus,vitaminbjørner,magnesium,jerntabletter,kosttilskudd,protein pulver,proteinpulver,kreatin
    Sminke og parfyme|💄|mascara,leppestift,foundation,parfyme,neglelakk,concealer,sminke
    Tobakk og snus|🚬|snus,sigaretter,tobakk,=general snus,=marlboro,=prince,nikotin
    # Barn og dyr
    Bleier|👶|bleie,bleier,=pampers,libero,våtservietter,buksebleier
    Barnemat|🍼|barnemat,barnegrøt,=nestle grøt,morsmelkerstatning,=nan,klemmepose,=småfolk,=hipp,sinlac,middagsglass
    Leker|🧸|leke,leker,lego,puslespill,dukke,brettspill,playmobil,pokemon,bamse,=duplo,plastelina
    Dyremat|🐾|hundemat,kattemat,hundefôr,kattefôr,hundefor,kattefor,=whiskas,=pedigree,kattesand,fuglefrø,våtfôr,tørrfôr,=mush,=felix,=purina,royal canin,hundegodbit
    # Trelast og plater
    OSB-plater|🟫|=osb,osb-plate,osb plate,osb-3,osb3,osbplate
    Gipsplater|⬜️|gips,gipsplate,gipsplater,gyproc,=norgips,våtromsgips,robustgips
    Sponplater|🟫|sponplate,sponplater,gulvspon,=spon,undergulv
    Kryssfiner|🟫|kryssfiner,finer,finér,finerplate
    Trefiber- og MDF-plater|🟫|=mdf,mdf-plate,huntonit,trefiber,trefiberplate,forenklet undertak,asfaltplate,vindtett plate
    Våtromsplater|🚿|våtromsplate,våtromsplater,fibo,baderomsplate,baderomsplater,våtromspanel,=litex,=wedi,=jackoboard
    Terrassebord|🪵|terrassebord,terrasse,=cu-imp,royalimpregnert,dekkebord
    Konstruksjonsvirke|🪵|konstruksjonsvirke,=k-virke,stender,=c24,=c16,justert,=36x48,=48x48,=48x98,=48x148,=48x198,=36x98,=36x148,=36x198,=23x48,=30x48,=11x36,=19x98,lekte,lekter,=reglar,=bjelke,limtre,trelast,=gran,=furu,sløyfe,rekke,=sviller,impregnert
    Panel og listverk|🪵|panel,kledning,=list,gulvlist,taklist,gerikt,gerikter,=fotlist,=listverk,skyggepanel,dobbelfals,lister,utforing,kvartstaff,hulkil,tettelist,dørlist
    # Lim, fug og sparkel
    Fugemasse|🧴|fugemasse,fugemass,fugem,=fug,=tec7,=tec 7,=tek7,=tek 7,tec7,tek7,silikon,sanitærsilikon,akryl,akrylfug,=akryl,latexfug,sikaflex,våtromssilikon,=casco multi,=mamut,=ms polymer,=x-trans,byggfug,brannfug,fugemørtel,fugmasse,flisfug
    Lim|🧴|=lim,lim,trelim,montasjelim,flislim,flisfix,superlim,konstruksjonslim,membranlim,=casco,gulvlim,tapetlim,epoxy,kontaktlim,limpistol patroner
    Byggskum|🫧|byggskum,fugeskum,=skum,polyuretanskum,=pu-skum,=illbruck
    Sparkel og mørtel|🪣|sparkel,sparkelmasse,=mørtel,mørtel,avrettingsmasse,gulvavretting,betong,sement,støpemasse,tørrbetong,=weber,puss,=b30,=b20,sand sekk,lettklinker,=leca,lecablokk
    Membran og våtrom|💧|membran,smøremembran,dampsperre,=mansjett,slukmansjett,forseglingsbånd,radonsperre,grunnmursplast,knotteplast,vindsperre,vindtetting,=tyvek,undertaksduk,byggplast,=plastfolie bygg
    Teip|📼|teip,tape,gaffatape,maskeringstape,maskeringsteip,vindsperretape,=t-flex,strips tape,elektrikertape,dobbeltsidig
    # Festemidler
    Skruer|🔩|skrue,skruer,treskrue,treskruer,gipsskrue,gipsskruer,terrasseskrue,terrasseskruer,sponskrue,franskskrue,montasjeskrue,=torx skrue,plateskrue,betongskrue
    Spiker og stift|🔨|spiker,=stift,stifter,dykkert,spikerbånd,pappspiker,=klammer,krampe,kramper
    Bolter og plugger|🔩|=bolt,bolter,=plugg,plugger,mutter,muttere,skive bolt,skiver,ekspansjonsbolt,gjengestang,limanker,nylonplugg,=molly
    Beslag|🔧|beslag,vinkelbeslag,bjelkesko,hengsel,hengsler,dørhåndtak,dørvrider,=lås,hengelås,hullplate,hullbånd,=knott,møbelknott,=krok,kroker,skapskinne,låskasse,sylinder lås
    # Maling
    Maling|🎨|maling,veggmaling,takmaling,=lady,jotun,jotaproff,=butinox,=beckers,grunning,drygolin,visir,=beis,beis,=lakk,gulvlakk,lakk,=sens,supermatt,=optimal,=trebitt,panellakk,terrasseolje,møbelolje,våtromsmaling,kvistlakk,spraymaling,=flügger
    Maleutstyr|🖌️|pensel,malerrull,rull maling,malerbøtte,malekost,malingsrulle,=anza,=jordan pensel,dekkpapp,dekkeplast,=slipepapir,slipepapir,sandpapir,slipeskive,slipesvamp,sparkelspade,malerkar,tynner,white spirit,=lynol,skaft forlenger
    Tapet|🖼️|tapet,strie,glassfiberstrie,=miljøstrie
    # Rør og VVS
    Avløpsrør|🚰|avløpsrør,avløp,=pp-rør,ma-rør,grunnavløp,avløpsbend,=110mm rør,rør 110,rør 110mm,rør 75mm,rør 50mm,rør 32mm,grenrør,=stakeluke,drensrør,=overgang avløp
    Vannrør og koblinger|🚰|=pex,pex-rør,rør-i-rør,=rir,kobberrør,kobling,koblinger,klemring,=nippel,=muffe,kuleventil,=ventil,stoppekran,slangeklemme,=union,pressfitting,tettepakning,=pakning,gjengetape,pakkgarn,flexislange
    Rør|🚰|=rør,rør,=bend
    Sluk og vannlås|🕳️|=sluk,sluk,sluker,slukrist,vannlås,=purus,=blücher,bunnventil
    Bad og armatur|🚿|armatur,servantbatteri,dusjbatteri,kjøkkenbatteri,blandebatteri,dusjsett,dusjvegg,dusjhjørne,dusjkabinett,servant,toalett,=wc,badekar,klosett,sisterne,baderomsmøbel,toalettsete,=grohe,=hansgrohe,=gustavsberg,=oras,varmtvannsbereder,bereder
    # Elektro
    Kabel og ledning|🔌|kabel,=pr,=pfxp,=pn,ledning,skjøteledning,skjøtekabel,=k-rør,forlegning,trekkerør,=flex,hdmi,usb-c,ladekabel,nettverkskabel,kabelkanal,=strips,buntebånd
    Brytere og stikk|🔌|stikkontakt,bryter,dimmer,=elko,koblingsboks,veggboks,stikk,=wago,=schneider,rammer elko,støpsel,grenuttak,jordfeilautomat,automatsikring,=sikring,termostat,koblingsklemme
    Belysning|💡|lampe,lyspære,ledpære,led-pære,=led,pære led,downlight,downlights,spotlight,lysrør,taklampe,=osram,=philips hue,lyslenke,lysslynge,led-stripe,ledstripe,utelampe,=namron,=sg armaturen
    Varme og ventilasjon|🔥|varmekabel,varmekabler,varmefolie,panelovn,varmeovn,varmepumpe,vifte,avtrekksvifte,kjøkkenvifte,ventilasjon,spirorør,=røykvarsler,røykvarsler,brannslukker,brannslukningsapparat,varmematte
    # Gulv og flis
    Gulv|🟨|laminat,parkett,vinylgulv,klikkvinyl,gulvbelegg,=vinyl,heltregulv,=pergo,=tarkett,gulvteppe,laminatgulv,parkettunderlag,=underlag,trinnlyd,trinnlydplate
    Fliser|⬛️|=flis,fliser,flis,gulvflis,veggflis,mosaikk,flisekryss,fliskryss,flislist
    # Isolasjon og tak
    Isolasjon|🧱|isolasjon,=glava,glava,rockwool,=eps,=xps,isopor,isolasjonsmatte,isolasjonsplate,=sundolitt,steinull,glassull,=jackon,innblåsing
    Tak og takrenner|🏠|takstein,takpapp,shingel,takrenne,takrenner,nedløp,nedløpsrør,underlagspapp,takplate,takplater,takbeslag,snøfanger,asfaltpapp,=icopal,=isola
    Dører og vinduer|🚪|dør,innerdør,ytterdør,=vindu,vindu,karm,dørkarm,skyvedør,dørterskel,terskel,dørblad,skyvedørskinne,=swedoor
    Stein og grus|🪨|belegningsstein,støttemur,=grus,pukk,singel,=sand,strøsand,heller,kantstein,=asak
    # Verktøy
    Bor og blad|🪚|=bor,spiralbor,betongbor,sds-bor,hullsag,sagblad,stikksagblad,bajonettsagblad,=bits,bitssett,bits,kappeskive,diamantskive,knivblad,trebor,bitsholder,multiverktøyblad,=blad
    Håndverktøy|🔧|hammer,skrutrekker,tang,skiftenøkkel,umbrakosett,fastnøkkel,pipenøkkel,=sag,håndsag,=vater,tommestokk,målebånd,tapetkniv,brekkjern,verktøysett,fugepistol,=fugepistol,stiftepistol,murskje,sparkel spade,=bahco,=hultafors,=tving,tvinge,skrujern
    Elektroverktøy|🪛|drill,skrumaskin,slagdrill,borhammer,stikksag,sirkelsag,kappsag,bordsag,vinkelsliper,=multiverktøy,pussemaskin,slipemaskin,bajonettsag,høytrykksspyler,=dewalt,=makita,=milwaukee,=ryobi,limpistol,spikerpistol,støvsuger bygg,laser
    Arbeidstøy og vern|🧤|hanske,hansker,arbeidshansker,vernebriller,hørselvern,støvmaske,munnbind,=maske,vernesko,arbeidsbukse,snekkerbukse,=blåkläder,=snickers workwear,knebeskyttere,hjelm,engangshansker,regntøy
    # Hage
    Jord og gjødsel|🪴|jord,plantejord,blomsterjord,gjødsel,=kompost,kalk,plenkalk,=bark,hønsegjødsel,fullgjødsel,torv
    Planter og frø|🌷|blomst,blomster,tulipan,tulipaner,=rose,roser,=frø,plenfrø,frøpose,plante,stemorsblomst,orkidé,bukett,juletre,=busk,hekkplante,krukke,potteplante,=løk tulipan
    Hageredskap|🧑‍🌾|=spade,spade,rive,=rake,hageslange,vannslange,trillebår,hagesaks,greinsaks,gressklipper,snøskuffe,snøfreser,ugressfjerner,kantklipper,vannkanne,motorsag,hekksaks
    # Bil
    Drivstoff|⛽️|bensin,diesel,blyfri,=95,=98,=blyfri 95,drivstoff,=adblue,miles 95,=d,autodiesel,futura
    Lading|🔌|elbillading,=lading,hurtiglading,ladestasjon,=kwh lading
    Bilpleie|🚗|spylervæske,motorolje,bilvask,frostvæske,vindusvisker,viskerblad,bilpleie,=wunder-baum,isskrape,startkabler,bremseskiver,bremseklosser,dekk,vinterdekk,sommerdekk,bilpære,bilsjampo,avfetting
    # Hjem og elektronikk
    Data og telefon|💻|=pc,laptop,=mac,macbook,iphone,ipad,mobil,mobildeksel,deksel,skjermbeskytter,tastatur,=mus,datamus,=ssd,minnekort,minnepenn,=lader,ladere,powerbank,router,skriver,blekkpatron,=toner,skjerm
    Lyd og bilde|🎧|hodetelefon,hodetelefoner,høyttaler,=tv,=airpods,soundbar,ørepropper,chromecast,=sonos,kamera,playstation,=xbox,nintendo
    Hvitevarer|🧺|vaskemaskin,tørketrommel,kjøleskap,fryser,oppvaskmaskin,komfyr,stekeovn,platetopp,mikrobølgeovn,støvsuger,kaffetrakter,vannkoker,brødrister,airfryer,hurtigmikser,stavmikser,=strykejern,kjøkkenmaskin
    Møbler|🛋️|=sofa,sidebord,salongbord,lampebord,=stol,stoler,=bord,skap,kommode,=seng,madrass,overmadrass,hylle,reol,bokhylle,=billy,=kallax,nattbord,spisebord,skrivebord,garderobe,skuff,benkeplate
    Tekstiler|🛏️|sengetøy,=laken,laken,håndkle,håndklær,=dyne,dyne,=pute,puter,gardin,gardiner,pledd,teppe,dørmatte,putevar,duk
    Interiør|🖼️|ramme,=vase,lykt,lysestake,=bilde,speil,kurv,oppbevaringsboks,oppbevaring,julepynt,=pynt,dekor,klokke
    # Klær
    Klær|👕|bukse,=jeans,genser,t-skjorte,tskjorte,skjorte,=topp,jakke,kjole,=skjørt,shorts,sokker,sokk,undertøy,boxer,truse,=bh,strømpebukse,=lue,votter,skjerf,=ull,ullundertøy,pysjamas,regnjakke,=dress,=slips,belte,=caps,parkas
    Sko|👟|=sko,sko,joggesko,støvler,sandaler,tøfler,skolisser,=støvel,vintersko,impregnering sko
    # Fritid
    Sport og friluft|⛷️|=ski,skistaver,staver,skisko,langrennsski,skismøring,=swix,sovepose,=telt,fiske,fiskestang,=sluk fiske,sykkel,sykkelslange,=ball,fotball,treningsmatte,manualer,ryggsekk,sekk,turmat,=gass,primus,drikkeflaske,golfballer,hodelykt
    Bøker og papir|📚|=bok,pocketbok,notatbok,=penn,penner,blyant,avis,magasin,blad,ukeblad,konvolutt,frimerke,frimerker,=porto,julekort,gavepapir,gavekort,kort gratulasjon,tusj,=viskelær,skrivebok,kopipapir
    # Kafé og servering
    Restaurantmat|🍽️|kebab,middag,lunsj,meny,forrett,dessert,pasta carbonara,=wok kylling,frokostbuffet,buffet,=pai,sandwich,=bagel,panini,big mac,cheeseburger,mcfeast,=whopper,pommes
    # Tjenester
    Strøm|⚡️|=strøm,strømforbruk,kraft,kwh,spotpris,=energiledd,nettleie,kapasitetsledd,fastledd,elavgift,strømstøtte,norgespris,påslag
    Kommunale avgifter|🏛️|vannavgift,avløpsgebyr,renovasjon,feiing,eiendomsskatt,vanngebyr,kommunale avgifter,slamtømming,septik
    Mobil og internett|📱|mobilabonnement,bredbånd,internett,fiber,=data gb,abonnement,strømmetjeneste,tv-pakke,telefoni,ruter leie
    Håndverker|👷|arbeid,arbeidstimer,timepris,=timer,montering,montasje,servicebil,rørlegger,elektriker,snekker,maler,arbeidskostnad,tømrer,befaring,=diett,kjøring,=kjøretillegg,installasjon
    Forsikring og gebyr|📄|forsikring,gebyr,fakturagebyr,purregebyr,ekspedisjonsgebyr,=miljøgebyr,medlemskap,kontingent,avgift
    Frakt|📦|frakt,levering,hjemlevering,porto pakke,=bring,=postnord,utkjøring,kranbil,=transport,paller,=pall,eur-pall
    Transport og parkering|🎫|billett,parkering,=buss,=tog,bompenger,ferge,=taxi,månedskort,=fly,togbillett,bussbillett,enkeltbillett
    Leie av utstyr|🏗️|=leie,leie,utleie,stillas,container,=lift,tilhenger,=avfallscontainer
    """

    private static let departmentEmoji: [String: String] = [
        "Meieri og egg": "🥛", "Brød og bakevarer": "🍞", "Kjøtt og pålegg": "🥩", "Fisk": "🐟",
        "Frukt og grønt": "🥦", "Tørrvarer og middag": "🍝", "Snacks og godteri": "🍫", "Drikke": "🥤",
        "Husholdning": "🧽", "Hygiene og helse": "🧴", "Barn og dyr": "🧸", "Trelast og plater": "🪵",
        "Lim, fug og sparkel": "🧴", "Festemidler": "🔩", "Maling": "🎨", "Rør og VVS": "🚰", "Elektro": "🔌",
        "Gulv og flis": "🟨", "Isolasjon og tak": "🏠", "Verktøy": "🛠️", "Hage": "🌷", "Bil": "🚗",
        "Hjem og elektronikk": "🛋️", "Klær": "👕", "Fritid": "⛷️", "Kafé og servering": "🍽️", "Tjenester": "📄",
        "Annet": "📦"
    ]

    struct Keyword { var text: String; var whole: Bool; var phrase: Bool; var group: Int }

    private static let parsed: (groups: [ProductGroup], keywords: [Keyword]) = {
        var groups: [ProductGroup] = []
        var words: [Keyword] = []
        var department = "Annet"
        for lineSub in table.split(separator: "\n") {
            let line = lineSub.trimmingCharacters(in: .whitespaces)
            if line.hasPrefix("#") {
                department = line.dropFirst().trimmingCharacters(in: .whitespaces)
                continue
            }
            let parts = line.split(separator: "|", maxSplits: 2).map(String.init)
            guard parts.count == 3 else { continue }
            groups.append(ProductGroup(name: parts[0], emoji: parts[1], department: department))
            for k in parts[2].split(separator: ",") {
                let whole = k.hasPrefix("=")
                let text = TextTools.normalize(String(whole ? k.dropFirst() : k))
                guard !text.isEmpty else { continue }
                words.append(Keyword(text: text, whole: whole || text.count < 3,
                                     phrase: text.contains(" "), group: groups.count - 1))
            }
        }
        return (groups, words)
    }()

    static var groups: [ProductGroup] { parsed.groups }

    private static let byName: [String: ProductGroup] = {
        var d: [String: ProductGroup] = [:]
        for g in parsed.groups { d[g.name] = g }
        return d
    }()

    static func info(_ name: String) -> ProductGroup {
        byName[name] ?? ProductGroup(name: name, emoji: name == depositGroup ? "♻️" : "📦", department: "Annet")
    }

    static func emoji(department: String) -> String { departmentEmoji[department] ?? "📦" }

    static let departments: [String] = {
        var out: [String] = []
        for g in parsed.groups where !out.contains(g.department) { out.append(g.department) }
        return out + ["Annet"]
    }()

    private static let buildingDepartments: Set<String> = [
        "Trelast og plater", "Lim, fug og sparkel", "Festemidler", "Maling", "Rør og VVS", "Elektro",
        "Gulv og flis", "Isolasjon og tak", "Verktøy"
    ]
    private static let foodDepartments: Set<String> = [
        "Meieri og egg", "Brød og bakevarer", "Kjøtt og pålegg", "Fisk", "Frukt og grønt",
        "Tørrvarer og middag", "Snacks og godteri", "Drikke"
    ]

    /// Finner varegruppen for et varenavn. Returnerer nil hvis ingenting passer godt nok.
    static func classify(_ name: String, store: StoreType? = nil) -> String? {
        let text = TextTools.normalize(TextTools.expand(name))
        let tokens = text.split(separator: " ").map(String.init)
        guard !tokens.isEmpty else { return nil }
        let padded = " " + text + " "
        var best = 0.0
        var bestGroup = -1
        for k in parsed.keywords {
            var score = 0.0
            let len = Double(k.text.count)
            if k.phrase {
                if padded.contains(" " + k.text + " ") { score = len * 3.2 }
                else if !k.whole && padded.contains(" " + k.text) { score = len * 2 }
            } else {
                for t in tokens {
                    var s = 0.0
                    if t == k.text { s = len * 3 + 4 }
                    else if !k.whole && t.count > k.text.count {
                        if t.hasSuffix(k.text) { s = len * 2.6 + 4 }
                        else if k.text.count < 4 { continue }
                        else if t.hasPrefix(k.text) { s = len * 1.6 }
                        else if k.text.count >= 5 && t.contains(k.text) { s = len }
                    } else if k.text.count >= 6 && abs(t.count - k.text.count) <= 1
                                && t.first == k.text.first && TextTools.distance(t, k.text, limit: 1) <= 1 {
                        s = len * 2
                    }
                    if s > score { score = s }
                }
            }
            guard score > 0 else { continue }
            if let store {
                let dep = parsed.groups[k.group].department
                if store == .byggevare || store == .bil {
                    if buildingDepartments.contains(dep) { score *= 1.6 }
                    if foodDepartments.contains(dep) { score *= 0.5 }
                } else if store == .dagligvare || store == .servering || store == .vin {
                    if foodDepartments.contains(dep) { score *= 1.4 }
                    if buildingDepartments.contains(dep) { score *= 0.5 }
                    if store == .servering && dep == "Kafé og servering" { score *= 1.5 }
                } else if store == .drivstoff {
                    if dep == "Bil" { score *= 1.6 }
                } else if store == .tjeneste {
                    if dep == "Tjenester" { score *= 2 }
                }
            }
            if score > best { best = score; bestGroup = k.group }
        }
        return best >= 6 ? parsed.groups[bestGroup].name : nil
    }

    /// Gjetter hvilken type butikk det er ut fra varene, når navnet er ukjent.
    static func storeType(fromGroups names: [String]) -> StoreType {
        var food = 0, build = 0, other: [StoreType: Int] = [:]
        for n in names {
            let d = info(n).department
            if foodDepartments.contains(d) { food += 1 }
            else if buildingDepartments.contains(d) { build += 1 }
            else {
                switch d {
                case "Klær": other[.klaer, default: 0] += 1
                case "Hage": other[.hage, default: 0] += 1
                case "Bil": other[.drivstoff, default: 0] += 1
                case "Tjenester": other[.tjeneste, default: 0] += 1
                case "Kafé og servering": other[.servering, default: 0] += 1
                case "Hjem og elektronikk": other[.interior, default: 0] += 1
                default: break
                }
            }
        }
        let top = other.max { $0.value < $1.value }
        if food == 0 && build == 0 { return top?.key ?? .annet }
        if let top, top.value > max(food, build) { return top.key }
        return build >= food ? .byggevare : .dagligvare
    }
}
