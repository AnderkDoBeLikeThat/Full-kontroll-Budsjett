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
    Rengjøring|🧽|rengjøring,ajax,=jif,grønnsåpe,klorin,universalspray,mopp,svamp,microfiberklut,klut,kluter,støvsugerpose,støvsugerposer,vindusvask,=salmi,skurekrem,avløpsåpner,plumbo,toalettrens,skrubb,feiebrett,langkost,gulvmopp,skurebørste,oppvaskkost,allrent,=lynil,=krystall,kalkfjerner,rørrens,husholdningsklut,wettex,svaberg,nal,=nal,vindusnal
    Poser og folie|🛍️|bærepose,=pose,poser,søppelsekk,søppelsekker,avfallssekk,avfallssekker,avfallspose,fryseposer,plastfolie,aluminiumsfolie,=alufolie,bakepapir,matpapir,bæreposer,brødpose,plastpose,papirpose
    Lys og fyrstikker|🕯️|telys,stearinlys,kubbelys,kronelys,=lys,fyrstikker,lighter,tennbriketter,opptenning,grillkull,briketter,=ved,vedsekk
    Batterier|🔋|batteri,batterier,duracell,=varta,knappcelle
    Kjøkkenutstyr|🍳|stekepanne,kjele,gryte,kniv,skjærebrett,tallerken,tallerkener,kopp,kopper,glass drikke,vinglass,bestikk,matboks,termos,kjøkkenvekt,bakebolle,stekespade,bolle glass,serveringsfat,=fat,asjett,suppeskål,=skål,=skåler,drikkeglass,krus,=kopp,karaffel,mugge,visp,stekebrett,=sleiv,=øse,rivjern,ildfast form,=form,kakeform,muffinsform,brødboks,=kanne,oppbevaringsboks mat,kjøkkenrullholder,sil,durkslag,grytesett,kjelesett,grytelapp
    Andre dagligvarer|🛒|diverse dagligvarer
    # Hygiene og helse
    Tannpleie|🪥|tannkrem,tannbørste,solidox,colgate,zendium,tanntråd,munnskyll,flux,sensodyne
    Hår og kropp|🧴|sjampo,shampoo,balsam,dusjsåpe,dusj,deodorant,=deo,håndsåpe,=såpe,bodylotion,krem,barberhøvel,barberblad,barberskum,=nivea,=dove,sunsilk,hårspray,=lano,fuktighetskrem,solkrem,hårfarge,q-tips,bomull
    Bind og tamponger|🩹|=bind,tampong,tamponger,libresse,truseinnlegg,=ob
    Medisin og plaster|💊|paracet,ibux,ibuprofen,paracetamol,plaster,nesespray,otrivin,=zyrte,allergi,cetirizin,hostesaft,=pinex,strepsils,voltaren,resept,medisin
    Vitaminer|💊|vitamin,vitaminer,=tran,omega-3,omega 3,=nycoplus,vitaminbjørner,magnesium,jerntabletter,kosttilskudd,protein pulver,proteinpulver,kreatin
    Sminke og parfyme|💄|mascara,leppestift,foundation,parfyme,neglelakk,concealer,sminke
    Tobakk og snus|🚬|snus,sigaretter,tobakk,=general snus,=marlboro,=prince,nikotin
    # Barn og dyr
    Bleier|👶|bleie,bleier,=pampers,libero,våtservietter,buksebleier
    Barnemat|🍼|barnemat,barnegrøt,=nestle grøt,morsmelkerstatning,=nan,klemmepose,=småfolk,=hipp,sinlac,middagsglass
    Leker|🧸|leke,leker,lego,puslespill,dukke,brettspill,playmobil,pokemon,bamse,=duplo,plastelina
    Dyremat|🐾|hundemat,kattemat,hundefôr,kattefôr,hundefor,kattefor,=whiskas,=pedigree,kattesand,fuglefrø,våtfôr,tørrfôr,=mush,=felix,=purina,royal canin,hundegodbit
    # Trelast og plater
    OSB-plater|🟫|=osb,osb-plate,osb plate,osb-3,osb3,osbplate,osb 3,=osb 12mm,osb gulv
    Gipsplater|⬜️|gips,gipsplate,gipsplater,gyproc,=norgips,våtromsgips,robustgips,=gips,=gn13,=gn 13,standardgips,normalgips,=glasroc,=knauf,=habito,utvendig gips,gu-x,=gu 9,fibergips,=fermacell,branngips,hardgips,gipsplank,renoveringsgips,=gn12,=gu9,=gf15,taksgips,x-board
    Sponplater|🟫|sponplate,sponplater,gulvspon,=spon,undergulv,sponpl,gulvsponplate,=spongulv,takess,veggspon,=gulvspon 22,himlingsplate spon,møbelplate,hylleplate,melaminplate,melamin hylle
    Kryssfiner|🟫|kryssfiner,finer,finér,finerplate,formfiner,forskalingsfiner,bjørkefiner,=poppel,vannfast finer
    Trefiber- og MDF-plater|🟫|=mdf,mdf-plate,huntonit,trefiber,trefiberplate,forenklet undertak,asfaltplate,vindtett plate,hunton,huntonit skygge,vindtettplate,porøs plate,=hdf,hardboard,takplate huntonit,takessplate,walls4you,veggplate,=ukaliptus,limtreplate,himlingsplate,takess,=tak-ess,skyggeplate,hulltavle,=masonite,=isorel,brannplate,sementplate,=cembrit,=minerit,fasadeplate,=steni
    Våtromsplater|🚿|våtromsplate,våtromsplater,fibo,baderomsplate,baderomsplater,våtromspanel,=litex,=wedi,=jackoboard,=fibo-trespo,kjøkkenplate,kitchen board,=berry alloc,baderomspanel,sokkellist fibo,fiboplate
    Terrassebord|🪵|terrassebord,terrasse,=cu-imp,royalimpregnert,dekkebord,28x120,28x145,dekkbord,terrassegulv,=komposittbord,kompositt terrasse,=royal 28x120,terrassebjelke,terrassefliser,terrassefot,terrassesko,justerbar fot,=thermowood,=møre royal,=kebony
    Konstruksjonsvirke|🪵|konstruksjonsvirke,=k-virke,stender,=c24,=c16,justert,=36x48,=48x48,=48x98,=48x148,=48x198,=36x98,=36x148,=36x198,=23x48,=30x48,=11x36,=19x98,lekte,lekter,=reglar,=bjelke,limtre,trelast,=gran,=furu,sløyfe,rekke,=sviller,impregnert,=virke,=reisverk,skurlast,=c14,=c30,k-bjelke,i-bjelke,=kerto,limtrebjelke,=48x73,=48x123,=48x173,=48x223,=36x73,=36x123,=36x173,=73x73,=98x98,=148x148,=23x36,=23x98,=30x36,=36x36,stolpe,stolper,=stolpe,justert gran,trykkimpregnert,=lekt,=cu 48x98,rettholt,plank,=bord ubehandlet,forskaling,forskalingsbord,rupanel bord,gjerdestolpe,gjerdebord,rekkverksstolpe,rekkverk,villmarksbord,taklekt,sløyfelekt,=krysslekt,påforing,svill,toppsvill,bunnsvill,losholt,losholter,stendere,taksperre,sperre,sperrer,gulvbjelke,bjelkelag,limtredrager,drager,=hunton i-bjelke,fingerskjøtt,høvellast,høvlet,=glattkant,glattkantbord,juster,=impr,strø,=strø,jernbanesville,hagesville,levegg,leveggbord,gjerde,gjerdeelement,lektetak,trapp vange,trappevange,trappetrinn
    Kledning og panel|🪵|panel,kledning,kledningsbord,skyggepanel,dobbelfals,dobbelfalset,villmarkspanel,tømmermannspanel,tømmermannskledning,royalkledning,ytterkledning,utvendig kledning,utvendig panel,faspanel,perlestaffpanel,smartpanel,takpanel,veggpanel,panelbord,rupanel,=rekkeverksbord,spilepanel,mdf panel,=weatherboard,underpanel,overpanel,=underligger,=overligger,vekselpanel,weatherboard,=lektekledning,spilekledning,dobbelfalset kledning,enkelfals,enkelfalset,=d-fals,låvepanel,=barokkpanel,låsepanel,=v-fuge,rettkantbord,klemlist,tømmermannsbord,hjørnebord,hjørnekasse,=staffpanel,sprekkpanel,himlingspanel,takbord,=malt panel,furupanel,granpanel,pipekledning,musbånd,museband,fasadebord
    Lister og foringer|🪵|=list,gulvlist,taklist,gerikt,gerikter,=fotlist,fotlist,=listverk,lister,utforing,foring,kvartstaff,hulkil,tettelist,dørlist,hjørnelist,dekklist,skyggelist,feielist,karmlist,vannbrett,vannbord,musebånd,overgangslist,terskellist,aluminiumslist,brystningslist,hjørneforing,vindusforing,dørforing,vinduslist,taklister,gulvlister,ferdiggjerikt,sokkellist,avslutningslist,glasslist,halvstaff,rundstaff,rundstokk,håndlist,håndløper,=sålbenk,vindusbrett,vinduskarmlist,smyglist,=smyg,utforingsbord,listepakke,led-list aluminium
    # Lim, fug og sparkel
    Fugemasse|🧴|fugemasse,fugemass,fugem,=fug,=tec7,=tec 7,=tek7,=tek 7,tec7,tek7,silikon,sanitærsilikon,akryl,akrylfug,=akryl,latexfug,sikaflex,våtromssilikon,=casco multi,=mamut,=ms polymer,=x-trans,byggfug,brannfug,fugemørtel,fugmasse,flisfug,fugetetting,bygg og fug,polymerfug,akrylmasse,fugesilikon,=msp,=m1,taktetting,takkitt,=soudal fix,bad silikon,=dana seal,=dowsil,vindusfug,blikkenslagerfug,takfug,rennefug,=würth fug,limfug,tettemasse,sanitærfug,=bostik fug,glassfug,=casco aquaseal,akvariesilikon,høytemperatur silikon,fugebånd,bunnfylling
    Lim|🧴|=lim,lim,trelim,montasjelim,flislim,flisfix,superlim,konstruksjonslim,membranlim,=casco,gulvlim,tapetlim,epoxy,kontaktlim,limpistol patroner,=pl400,=pl 400,limtube,monteringslim,konstruksjonslim,=karlssons,=gorilla,listelim,rennelim,pvc-lim,pvc lim,renne lim,tappelim,parkettlim,skumlim,spraylim,tekstillim,limspray,=tec7 lim,=super attak,tolim,isolasjonslim,limskum,plastlim,rørlim
    Byggskum|🫧|byggskum,fugeskum,=skum,polyuretanskum,=pu-skum,=illbruck,pistolskum,isolerskum,vindusskum,=soudafoam,fugeskum pistol,skumrens
    Sparkel og mørtel|🪣|sparkel,sparkelmasse,=mørtel,mørtel,avrettingsmasse,gulvavretting,betong,sement,støpemasse,tørrbetong,=weber,puss,=b30,=b20,sand sekk,lettklinker,=leca,lecablokk,murmørtel,=mur,flytsparkel,selvutjevnende,=proplan,=ardex,b45 betong,støpebetong,plastbetong,=fiberpuss,murpuss,betongblokk,lettklinkerblokk,murblokk,=multiblokk,hurtigbetong,hurtigsement,stolpebetong,avretting,gulvsparkel,veggsparkel,finsparkel,grovsparkel,lettsparkel,helsparkel,=gyproc sparkel,pussmørtel,fasadepuss,=rappemørtel,rapp,=b25,=b35,=b45,støpemørtel,ekspanderende mørtel,armeringsnett,armeringsjern,armeringsmatte,armering,=kamstål,kamjern,forskalingsblokk,ringmurselement,ringmur,søylerør,papprør,støperør,=thermomur,=sonotube,lettbetong,=siporex,=ytong,treforsterker,plastsparkel,tresparkel,sementbasert
    Membran og våtrom|💧|membran,smøremembran,dampsperre,=mansjett,slukmansjett,forseglingsbånd,radonsperre,grunnmursplast,knotteplast,vindsperre,vindtetting,=tyvek,undertaksduk,byggplast,=plastfolie bygg,vannmembran,våtromsmembran,primer våtrom,membranduk,våtromsduk,=wetroom,vindduk,vindsperreduk,dampsperreduk,grunnmurspapp,grunnmursplate,plastfolie 0.2,byggfolie,=isola tyvek,=halotex,fuktsperre,svillemembran,svillepapp,rørmansjett,kabelmansjett,vindtettduk,radonmembran,radonduk,fiberduk,=duk,=markduk,vinddukteip,=isola platon,platon,=platonplate,=delta ms,membranplate,fallelement,slukmembran,tettemembran,=nautilus,gulvpapp,=forhudningspapp,ullpapp,diffusjonssperre,=intello,smart dampsperre,mansjetter,tettemansjett,gjennomføring
    Teip|📼|teip,tape,gaffatape,maskeringstape,maskeringsteip,vindsperretape,=t-flex,strips tape,elektrikertape,dobbeltsidig,=t-flex tape,byggtape,byggteip,skjøtetape,dampsperretape,dampsperreteip,papirtape,armeringstape,armeringsbånd,aluminiumstape,butyltape,butylbånd,tettebånd,=norgipsstrimmel,papirstrimmel,duct tape,malertape,malerteip,isolasjonstape,reparasjonsteip,reparasjonstape,=isola teip,taktape,fleecebånd,vindusteip,ekspanderende bånd,=foamband,varselteip,varseltape,sperrebånd,isolasjonsteip,=el-tape,eltape,butylteip,=tesa tape,=tyvek tape,gulvtape,teppetape,anti-skli tape
    # Festemidler
    Skruer|🔩|skrue,skruer,treskrue,treskruer,gipsskrue,gipsskruer,terrasseskrue,terrasseskruer,sponskrue,franskskrue,montasjeskrue,=torx skrue,plateskrue,betongskrue,byggeskrue,treskr,selvborende,selvborende skrue,utvendig skrue,panelskrue,listskrue,gulvskrue,vinkelbeslagskrue,beslagskrue,limtreskrue,konstruksjonsskrue,tømmerskrue,karmskrue,maskinskrue,farmerskrue,takskrue,skruesett,=tx20,=tx25,=c4 skrue,sponplateskrue,=essdrive,dekkskrue,bjelkeskrue,universalskrue,stendeskrue,stenderskrue,trebjelkeskrue,=heco,=spax,=jcp,=grabber,takplateskrue,=a4 skrue,syrefast skrue,=montasjeskr,kledningsskrue,gulvsponskrue,veggskrue,båndet skrue,skruer båndet,skruepakke,glideskrue,=øyeskrue,øyeskrue,krokskrue,=skr,brystskrue,=fransk treskrue,rekkverksskrue,innfestingsskrue,isolasjonsskrue,sandwichskrue,murskrue,trapesskrue
    Spiker og stift|🔨|spiker,=stift,stifter,dykkert,spikerbånd,pappspiker,=klammer,krampe,kramper,pappstift,takpappspiker,takpappstift,rundspiker,firkantspiker,listspiker,kamspiker,beslagspiker,ankerspiker,=dykker,trådstift,=ankerstift,båndet spiker,spikerpatron,spikerkveil,papirspiker,coilspiker,kobberspiker,kledningsspiker,gulvspiker,tråkkspiker,=nk spiker,blindstift,stifter 10mm,=stift 14mm,=d-spiker,ringspiker,blåspiker,forsenket stift,stålspiker,=spik
    Bolter og plugger|🔩|=bolt,bolter,=plugg,plugger,mutter,muttere,skive bolt,skiver,ekspansjonsbolt,gjengestang,limanker,nylonplugg,=molly,gipsplugg,isolasjonsplugg,slaganker,betonganker,murplugg,spikerplugg,=anker,kjemisk anker,unbrakobolt,låsebolt,=skive,stoppskive,låsemutter,vingemutter,=wirelås,=sjakkel,maskinbolt,sekskantbolt,universalplugg,rammeplugg,karmhylse,=duopower,=fischer,tykkelsesskive,tetningsskive,karosseriskive,gjengeinnsats,=øyebolt,klemøye,kjetting,wire,=wire,karabin,karabinkrok,strekkfisk wire,=tau,taljetau,lastestropp,=stropp,stropper,jekkestropp,popnagle,blindnagle,nagler
    Beslag|🔧|beslag,vinkelbeslag,bjelkesko,hengsel,hengsler,dørhåndtak,dørvrider,=lås,hengelås,hullplate,hullbånd,=knott,møbelknott,=krok,kroker,skapskinne,låskasse,sylinder lås,=vinkel,hjørnebeslag,stolpesko,stolpefeste,spikerplate,strekkfisk,gangjern,hullbeslag,sperrefot,sperreanker,møbelhjul,dørstopper,dørpumpe,=skåte,vrider,nøkkelboks,postkasse beslag,hyllebærer,hyllekonsoll,konsoll,hylleknekt,=knekt,vindkroker,gavlanker,bjelkesko innvendig,forbindelsesbeslag,=simpson,søylesko,søylefot,rekkverksbeslag,rekkverksfeste,stolpebeslag,jordspyd,stolpespyd,bakkeanker,jordskrue,=fundamentskrue,dørlukker,dørbeslag,vindusbeslag,vindushengsel,sluttstykke,låsesylinder,=sylinder,=sluttstykke,=låsbolt,skyvedørbeslag,møbelgrep,=håndtak,håndtak,knagg,knagger,knaggrekke,garderobekrok,hylleskinne,=hyllevinkel,gardinbeslag,hjørnejern,flattjern,vinkeljern,hullprofil,u-profil,l-profil,aluprofil,aluminiumsprofil,trappebeslag,portbeslag,portlås,=haspe,stabelhengsel,vindavstiver,montasjebånd,patentbånd,=lydbøyle,lydbøyle,gipsprofil,stålstender,stålprofil,skinne gips,ståltråd,bindetråd
    # Maling
    Maling|🎨|maling,veggmaling,takmaling,=lady,jotun,jotaproff,=butinox,=beckers,grunning,drygolin,visir,=beis,beis,=lakk,gulvlakk,lakk,=sens,supermatt,=optimal,=trebitt,panellakk,terrasseolje,møbelolje,våtromsmaling,kvistlakk,spraymaling,=flügger,husmaling,oljedekkbeis,dekkbeis,grunnolje,=visir,terrassebeis,gulvmaling,murmaling,metallmaling,rustmaling,=demidekk,=tyrilin,=trestjerner,=trestjernes,interiørmaling,takmaling,sperregrunning,heftgrunn,=kvistsperre,trebeskyttelse,=owatrol,=pure color,=supreme finish,hvitmaling,møbelmaling,=rubbol,fasademaling,trefarge,=trevare,mursealer,impregnering,murimpregnering,betongmaling,garasjegulvmaling,takstensmaling,plastmaling,=quick bengalack,=bengalack,=qd,hammerlakk,sprayboks,blokkerende grunning,sinkspray,sinkmaling,primer,=grunner,klarlakk,båtlakk,vinduslakk,vindusmaling,dørmaling,listmaling,panelmaling,tjære,tretjære,=tjærebeis,royalolje,vedlikeholdsolje,terrasserens,husrens,=jotun husvask,=jernvitriol,=trefasade,=treolje,linolje,treolje
    Maleutstyr|🖌️|pensel,malerrull,rull maling,malerbøtte,malekost,malingsrulle,=anza,=jordan pensel,dekkpapp,dekkeplast,=slipepapir,slipepapir,sandpapir,slipeskive,slipesvamp,sparkelspade,malerkar,tynner,white spirit,hvit spirit,=lynol,skaft forlenger,=rull,malerull,malingsrull,malerpensel,rullesett,malesett,malerkost,rørepinne,malerspann,dekkfolie,dekkpapir,malerplast,maskeringsplast,maskeringspapir,malingsvask,husvask,=slipekloss,=slipenett,rondell,sliperondell,stålull,teleskopskaft,forlengerskaft,terpentin,=rødsprit,aceton,malerbrett,malingsbrett,malebrett,rulleskaft,rullestang,minirull,radiatorrull,fugepensel,flatpensel,rundpensel,limkost,spartel,=sparkelsett,sandpapirskive,slipepad,slipeblokk,=slipesvamp,dekkfilt,malerfilt,tildekking,maskeringsfolie,afdekk,malingsfjerner,lakkfjerner,=kludar,filler,pussefiller,tørkefiller bygg,penselrens,malerfille,=rengjøring malerkost
    Tapet|🖼️|tapet,strie,glassfiberstrie,=miljøstrie,fototapet,strukturtapet,maletapet,renoveringsfilt,=filt vegg,glassfiberduk
    # Rør og VVS
    Avløpsrør|🚰|avløpsrør,avløp,=pp-rør,ma-rør,grunnavløp,avløpsbend,=110mm rør,rør 110,rør 110mm,rør 75mm,rør 50mm,rør 32mm,grenrør,=stakeluke,drensrør,=overgang avløp,pvc-rør,avløpsgren,avløpsdeler,grunnavløpsrør,grenrør 110,110mm,=pp avløp,=ma avløp,=staksats,stakekum,drenering,=drens,overvannsrør,kabelrør dren,avløpsmuffe,avløpsrens,rørbend,dobbelmuffe,=skjøtemuffe,skyvemuffe,rensekum,sandfang,kumlokk,kumring,infiltrasjonsrør,pvc bend,=pvc 110,spillvann,takvannsrør,septiktank,stakeluke,lufterør,vakuumventil,gummimansjett,gummimuffe
    Vannrør og koblinger|🚰|=pex,pex-rør,rør-i-rør,=rir,kobberrør,kobling,koblinger,klemring,=nippel,=muffe,kuleventil,=ventil,stoppekran,slangeklemme,=union,pressfitting,tettepakning,=pakning,gjengetape,pakkgarn,flexislange,=alupex,rørdeler,skjøtekobling,vinkelkobling,t-kobling,=t-stykke,reduksjon,endepropp,=propp,vannkran,utekran,=kran,hagekran,ballventil,tilbakeslagsventil,trykkslange,koblingsslange,rørfeste,rørklips,fordelerskap,rørkobling,messingkobling,overgangsnippel,forskruing,=innstikk,=innstikkskobling,=john guest,vannslange kobling,rørstuss,albue,=albu,vannmåler,trykkreduksjonsventil,blandeventil,shuntventil,kobberbend,pexrør,=kobbermuffe,vannfilter,vannpumpe,lensepumpe,grunnvannspumpe,tappekran,frostfri kran,=radiatorventil,sirkulasjonspumpe,=slangekran,varekobling,rørbånd,rørklammer 15mm,rørkutter kobber
    Rør|🚰|=rør,rør,=bend
    Sluk og vannlås|🕳️|=sluk,sluk,sluker,slukrist,vannlås,=purus,=blücher,bunnventil,slukkjeller,renneslisk,=slukrenne,dusjrenne,vannlåser,=servantsluk,hjelpesluk,=sandfangsluk,gulvsluk,taksluk,=gårdssluk,=aco drain,avløpsrenne,linjeavløp,slukforhøyer,slukring,bunnpropp,=strainer
    Bad og armatur|🚿|armatur,servantbatteri,dusjbatteri,kjøkkenbatteri,blandebatteri,dusjsett,dusjvegg,dusjhjørne,dusjkabinett,servant,toalett,=wc,badekar,klosett,sisterne,baderomsmøbel,toalettsete,=grohe,=hansgrohe,=gustavsberg,=oras,varmtvannsbereder,bereder,blandebatteri kjøkken,dusjgarnityr,dusjhode,hånddusj,dusjslange,dusjdør,dusjnisje,servantskap,vask rustfri,kjøkkenvask,utslagsvask,=vask bad,baderomsskap,baderomsspeil,toalettskål,vegghengt toalett,=ifø,=porsgrund,=damixa,=mora,=tapwell,spyleknapp,innbyggingssisterne,toalettrullholder,håndklestang,håndkletørker,=wc-sete,wc sete,servantbenk,speilskap,dusjforheng,dusjskinne,dusjstang,toalettbørste,dusjstol,badekarkar,wc-skål,=wc skål,vaskekum,=kum,skyllekar,oppvaskkum,=benkbeslag kum,badstue,badstuovn,dusjrist,=laufen,=duravit,flottør,flottørventil
    # Elektro
    Kabel og ledning|🔌|kabel,=pr,=pfxp,=pn,ledning,skjøteledning,skjøtekabel,=k-rør,forlegning,trekkerør,=flex,hdmi,usb-c,ladekabel,nettverkskabel,kabelkanal,=strips,buntebånd,skjøtekontakt,kabelrull,kabeltrommel,skjøtesnor,installasjonskabel,kabelklammer,kabelstripe,varmekabel ledning,=pfsp,=pfxp 3g2.5,grenkabel,jordkabel,panzerkabel,mantelkabel,nettkabel,høyttalerkabel,koaksialkabel,antennekabel,strømkabel,=ex kabel,=r-kabel,rørkabel,flexirør,kabelrør,plastrør 16mm,=k-rør 16,k-rør 20,kabelstrømpe,kabelsko,kabelgjennomføring,kabelnippel,krympeslange,krympestrømpe,krympfiks,trekkefjær,=trekketråd,strekkavlaster
    Brytere og stikk|🔌|stikkontakt,bryter,dimmer,=elko,koblingsboks,veggboks,stikk,=wago,=schneider,rammer elko,støpsel,grenuttak,jordfeilautomat,automatsikring,=sikring,termostat,koblingsklemme,=stikk,trippelstikk,dobbeltstikk,utelampe bryter,jordfeilbryter,sikringsskap,sikring,=kobling el,fjernkontroll lys,bevegelsessensor,tidsur,smartplugg,ladeboks,veggkontakt,dobbel stikk,innfelt boks,påvegg stikk,koblingsstykke,sukkerbit,=sukkerbiter,rekkeklemme,sikringsautomat,astrorelé,fotocelle,jordingsklemme,ringeklokke,dørklokke,=dørcalling,strømmåler,spenningstester,multimeter,=taklampekontakt,lampekontakt,=dcl,lampeledning,startbatteri
    Belysning|💡|lampe,lyspære,ledpære,led-pære,=led,pære led,downlight,downlights,spotlight,lysrør,taklampe,=osram,=philips hue,lyslenke,lysslynge,led-stripe,ledstripe,utelampe,=namron,=sg armaturen,pendel,taklys,vegglampe,bordlampe,gulvlampe,arbeidslampe,arbeidslys,lyskaster,lyspanel,led panel,=gu10,=e27,=e14,lommelykt,=spot,spotter,plafond,solcellelampe,=downlight,spotskinne,skinnespot,lyskilde,=led-rør,led pære,byggelampe,=byggelys,hagelampe,pullert,lysskilt,nødlys,=t8,=t5,garasjelys,benkbelysning,=benklys,speillampe
    Varme og ventilasjon|🔥|varmekabel,varmekabler,varmefolie,panelovn,varmeovn,varmepumpe,vifte,avtrekksvifte,kjøkkenvifte,ventilasjon,spirorør,=røykvarsler,røykvarsler,brannslukker,brannslukningsapparat,varmematte,vedovn,peisovn,=peis,gassovn,terrassevarmer,vifteovn,oljeovn,ventil vegg,veggventil,lufteventil,friskluftsventil,ventilasjonsrør,avtrekk,=flexit,luftavfukter,avfukter,røykrør,pipe,elementpipe,brannteppe,=heatit,gulvvarme,varmekabelsett,=folie varme,stråleovn,gjennomstrømningsovn,kanalvifte,baderomsvifte,badevifte,=spiro,flexslange,=ventilrist,ventilasjonsrist,museband ventil,lufterist,lufteventil raft,raftekasse,raftelufting,=raft,ventilasjonshette,takhette,=takgjennomføring,takgjennomføring,avtrekkshette,fyringsved,=ved,vedsekk,briketter,pellets,peisvifte,askebøtte,feiekost pipe,=ildfast,ildfast,=fyrsikker,tennbriketter,opptenning,pipehatt,pipelokk,brannmur,brannplate ovn,gulvplate ovn,feieluke,=sotluke,co-varsler,brannvarsler,komfyrvakt
    # Gulv og flis
    Gulv|🟨|laminat,parkett,vinylgulv,klikkvinyl,gulvbelegg,=vinyl,heltregulv,=pergo,=tarkett,gulvteppe,laminatgulv,parkettunderlag,=underlag,trinnlyd,trinnlydplate,=klikkgulv,eikeparkett,laminat eik,=spc,designgulv,gulvunderlag,parkettunderlag,=silent,kork gulv,=quick-step,gulvlister sett,inngangsmatte,kjøkkengulv,klikkgulv,fiskebeinsparkett,laminatunderlag,gulvunderlagsfolie,=lydunderlag,gulvolje,gulvpleie,gulvrens,korkunderlag,gummigulv,garasjegulv,=lvt,=vinylflis,vinylplank,sisalteppe,kunstgress,gressteppe,=entrematte,skrapematte,slitelag
    Fliser|⬛️|=flis,fliser,flis,gulvflis,veggflis,mosaikk,flisekryss,fliskryss,flislist,flisekryss,flisekiler,veggfliser,gulvfliser,=marmor,flisprofil,flisvinkel,keramisk flis,klinker,=porselensflis,glassmosaikk,mosaikkflis,fliseklips,flisavretting,flisekile,skiferflis,baderomsflis,kjøkkenflis,terrassefliser stein,sokkelflis,murfliser,=metroflis
    # Isolasjon og tak
    Isolasjon|🧱|isolasjon,=glava,glava,rockwool,=eps,=xps,isopor,isolasjonsmatte,isolasjonsplate,=sundolitt,steinull,glassull,=jackon,innblåsing,=glassvatt,glassvatt,=isover,=hunton nativo,trefiberisolasjon,markisolasjon,markplate,=eps s80,=xps 300,trykkfast,isolasjonsrull,rørisolasjon,rørskål,polystyren,=polyuretanplate,=proff 35,=plate 35,steinullplate,dyttestrimmel,=dytt,dytteremse,bunnfyllingslist,glavaplate,lydisolasjon,brannisolasjon,isolasjonsstrimler,remseisolasjon,=stenderrull,takisolasjon,gulvisolasjon,veggisolasjon,=papirisolasjon,celluloseisolasjon,=sundolitt s80,=ecoprim,=climate,=kingspan,=pir-plate,pir plate,=foamglas,rørmatte,isolasjonsstrømpe,=armaflex,cellegummi,=flex 140,trefibermatte,lydplate,rockwool lydplate,akustikkplate,=drivhusplate isolasjon
    Takpapp og underlag|🏠|takpapp,=papp,selvbygg,shingel,takshingel,underlagspapp,underlagsbelegg,asfaltpapp,overlagspapp,sveisepapp,bunnpapp,takbelegg,takunderlag,undertak,takfolie,papptak,=icopal,=isola,=mestertekk,=isokraft,=powertekk,=katepal,takprimer,asfaltlim,asfaltklister,takpappspiker papp,selvbygger,overlag,=overlagsbelegg,=underlag tak,=shingelplate,=mestertak,startpapp,shingelspiker,ryggpapp,møneruller,=kilrennebelegg,=epdm,takduk,takmembran,=torvtak,knasteplast,torvtaksmembran,papplim,=pappsveis,reparasjonsbelegg,takreparasjon,taktjære
    Takrenner og nedløp|🏠|takrenne,takrenner,=renne,rennekrok,rennekroker,renneskjøt,rennebend,rennevinkel,rennesystem,tappestykke,skjøtestykke,endestykke,endebunn,endelokk,endegavl,nedløp,nedløpsrør,nedløpsbend,nedløpsklammer,nedløpskum,rørklammer,rørsvep,utkaster,utkast,svanehals,løvsil,løvrist,løvfanger,omkast,vinkel renne,renne hjørne,grenrør nedløp,=plastmo,=lindab,nedløpssett,takrennesett,renneløp,rennebeslag,renneskjøter,rennestykke,rennestøtte,rennebærer,=rennegavl,rennegavl,renneende,renneutløp,=tapp,=tappestykker,skjøtestykker,=endestk,nedløpsrister,nedløpskrok,nedløpsfeste,rørholder nedløp,=nedløpsutkast,vannutkaster,vannspyer,regnvannstønne,vanntønne,=vattentunna,bladsil,løvnett,takrennenett,=vipperist,=siba
    Takstein og takplater|🏠|takstein,takplate,takplater,takbeslag,snøfanger,snøfangere,mønestein,mønebeslag,mønebånd,møneplate,vindski,vindskibeslag,vindskibord,takfotbeslag,takfot,pipebeslag,trapesplate,stålplate,ståltak,platetak,kanalplate,takvindu,takstige,gradrenne,=skarpnes,=zanda,=benders,=monier,plasttak,bordtak,bordtaksbeslag,mønekam,møneklemme,takfotbord,takfotbånd,fuglebånd,fuglelist,=fotbeslag,fotbeslag,veggbeslag tak,overgangsbeslag,=beslag sort 2m,kilrenne,kilrennebeslag,renndal,feierplate,feierplatå,takbru,taksikring,stigetrinn,stigesikring,takluke,pipekrave,=krave,pipeplate,rygglist tak,polykarbonat,=polykarbonatplate,=onduline,bølgeplate,bølgeplater,plastplate tak,pvc-plate,=lexan,=decra,=lettak,betongtakstein,=platetak,ståltakplate,=lysplate
    Dører og vinduer|🚪|=dør,innerdør,ytterdør,inngangsdør,boddør,terrassedør,balkongdør,garasjeport,=vindu,vindu,kjellervindu,karm,dørkarm,skyvedør,dørterskel,terskel,dørblad,skyvedørskinne,=swedoor,=nordan,=norgesvinduet,=jeld-wen,=gilje,karmhylse,karmskrue hylse,foldedør,vindusglass,isolerglass,pakningslist,=tetningslist vindu,dørpakning,dørsett,dørramme,=dørpakke,garasjeportåpner,portåpner,=velux,=fakro,luke,krypkjellerluke,loftsluke,loftstrapp,=loftstige,markise,persienner vindu,myggnetting,insektnett,utvendig solskjerming,foldevegg,=dørsparkeplate
    Stein og grus|🪨|belegningsstein,støttemur,=grus,pukk,singel,=sand,strøsand,heller,kantstein,=asak,hageheller,skifer,betongheller,singelsekk,=pukk sekk,asfalt,kaldasfalt,strøsalt,veisalt,fugesand,settesand,=granittkantstein,murstein,=teglstein,kantsteiner,belegningsheller,helle,trappestein,mursteiner,=benders,=aaltvedt,=støttemurblokk,=muro,fugesand polymersand,=polymersand,elvestein,dekorstein,=marmorgrus,=drenspukk,=subbus,bærelag,=grus 0-16,singel 8-16,natursteinsheller,brostein,gatestein,forstøtningsmur,gabion,steinkurv
    # Andre byggevarer
    Andre byggevarer|🧰|byggevare diverse
    # Verktøy
    Bor og blad|🪚|=bor,spiralbor,betongbor,sds-bor,hullsag,sagblad,stikksagblad,bajonettsagblad,=bits,bitssett,bits,kappeskive,diamantskive,knivblad,trebor,bitsholder,multiverktøyblad,=blad,=borsett,borkrone,koppbor,stjernebor,murbor,metallbor,flisbor,kutteskive,slipeskive metall,fresestål,jigsawblad,=sds plus,sirkelsagblad,skrubits,=bitsett,=bit,=forsenker,forsenkerbor,plankebor,flatbor,=vingebor,bitsholder magnetisk,magnetholder bits,slipeskiver,lamellskive,segmentskive,trådbørste drill,=tx-bits,=torxbits,hulltagning,kjernebor,bajonettblad,sagklinge,=sagkjede,sagkjede,flisborsett,=glassbor
    Håndverktøy|🔧|hammer,skrutrekker,tang,skiftenøkkel,umbrakosett,fastnøkkel,pipenøkkel,=sag,håndsag,=vater,tommestokk,målebånd,tapetkniv,brekkjern,verktøysett,fugepistol,=fugepistol,stiftepistol,murskje,sparkel spade,=bahco,=hultafors,=tving,tvinge,skrujern,kubein,vinkelhake,vater,=lodd,snorslager,meterstokk,tommestokk,øks,meisel,tapetsaks,blikksaks,fugesett,flisekutter,murerskje,sparkel stål,pusssebrett,pussebrett,stålbrett,avbiter,polygriptang,rørtang,skrustikke,blyant snekker,snekkerblyant,verktøykasse,verktøykoffert,kniv snekker,=morakniv,brekkblad,=stanley,=irwin,=knipex,limklemme,blandevisp,murbøtte,=bøtte,=bøtter,=balje,stikksag hånd,gipskniv,gipsrasp,gipsheis,gardintrapp,=stige,stige,arbeidsbukk,sagbukk,=bukk,trappestige,anleggsstige,=laservater,krittsnor,=snor,=slagsnor,merkeblyant,merkepenn,tømrerblyant,=hoggjern,stemjern,huggjern,=høvel,høvel,filer,=fil,rasp,sikkerhetskniv,=reserveblad,knivblader,arbeidskniv,torxnøkkel,unbrako,bitstrekker,isolert skrutrekker,=baufil,baufil,=klubbe,gummiklubbe,slegge,=spett,jernspett,spikerhammer,=spikertrekker,platekutter,sugekopp,murhammer,fugeskje,fugebrett,flislodd,tannsparkel,limspreder,gipssag,isolasjonskniv,glavakniv,takpappkniv,=sekk avfall,avfallssekk bygg,byggsekk,byggavfallssekk,big bag,=storsekk,presenning,=presenninger,arbeidsbord,verktøybelte,sorteringsboks
    Elektroverktøy|🪛|drill,skrumaskin,slagdrill,borhammer,stikksag,sirkelsag,kappsag,bordsag,vinkelsliper,=multiverktøy,pussemaskin,slipemaskin,bajonettsag,høytrykksspyler,=dewalt,=makita,=milwaukee,=ryobi,limpistol,spikerpistol,støvsuger bygg,laser,kompressor,batteridrill,skrutrekker batteri,=batteripakke 18v,dykkertpistol,eksentersliper,båndsliper,gjæringssag,multikutter,varmluftspistol,meiselmaskin,blandemaskin,overfres,=hikoki,=festool,=bosch,aggregat,byggtørker,byggvifte,batteri 18v,verktøybatteri,batterilader 18v,=lader 18v,=einhell,=black+decker,=metabo,bordsirkelsag,dypsag,flisesag,=skrutrekkersett batteri,muttertrekker,slagskrutrekker,spikermaskin,stiftemaskin elektrisk,vinkelkutter,støvavsug,våtsuger,byggstøvsuger,grovstøvsuger,=karcher,=kärcher,=nilfisk,betongblander,sementblander,gulvsliper,veggsliper,=dremel,loddebolt,gassbrenner,brenner,takbrenner,propanbrenner,strømaggregat,krysslaser,avstandsmåler,håndlaser,stolpedriver,jordbor,platevibrator,vedkløyver,flishugger
    Arbeidstøy og vern|🧤|hanske,hansker,arbeidshansker,vernebriller,hørselvern,støvmaske,munnbind,=maske,vernesko,arbeidsbukse,snekkerbukse,=blåkläder,=snickers workwear,knebeskyttere,hjelm,engangshansker,regntøy,arbeidshanske,vernehansker,=ffp2,=ffp3,=ffp3 maske,støvmasker,øreklokker,ørepropp vern,=ørepropper vern,vernebrille,vernehjelm,arbeidsjakke,refleksvest,kjeledress,knebeskytter,malerdress,førstehjelp,monteringshanske,montørhansker,skinnhansker,gummihansker,nitrilhansker,engangsdress,visir vern,åndedrettsvern,halvmaske,=p3 filter,filter maske,=p2 maske,arbeidssko,vernestøvler,regnbukse,arbeidsshorts,håndverkerbukse,arbeidsvest,varselvest,fallsikring,sikkerhetssele,=sele tak,hørselvernpropper,førstehjelpsskrin,øyeskyll,hodelykt arbeid
    # Hage
    Jord og gjødsel|🪴|jord,plantejord,blomsterjord,gjødsel,=kompost,kalk,plenkalk,=bark,hønsegjødsel,fullgjødsel,torv,=mold,=muld,dekkbark,såjord,kattejord,gress gjødsel,blomstergjødsel
    Planter og frø|🌷|blomst,blomster,tulipan,tulipaner,=rose,roser,=frø,plenfrø,frøpose,plante,stemorsblomst,orkidé,bukett,juletre,=busk,hekkplante,krukke,potteplante,=løk tulipan
    Hageredskap|🧑‍🌾|=spade,spade,rive,=rake,hageslange,vannslange,trillebår,hagesaks,greinsaks,gressklipper,snøskuffe,snøfreser,ugressfjerner,kantklipper,vannkanne,motorsag,hekksaks,hageslangeholder,slangekobling hage,slangetrommel,snøskyver,snøskyffel,=skuffe,=koste,feiekost,gressaks,=greip,=krafse,sprinkler,plentilskudd,robotklipper,løvrake,hagehansker
    # Bil
    Drivstoff|⛽️|bensin,diesel,blyfri,=95,=98,=blyfri 95,drivstoff,=adblue,miles 95,=d,autodiesel,futura
    Lading|🔌|elbillading,=lading,hurtiglading,ladestasjon,=kwh lading
    Bilpleie|🚗|spylervæske,motorolje,bilvask,frostvæske,vindusvisker,viskerblad,bilpleie,=wunder-baum,isskrape,startkabler,bremseskiver,bremseklosser,dekk,vinterdekk,sommerdekk,bilpære,bilsjampo,avfetting
    # Hjem og elektronikk
    Data og telefon|💻|=pc,laptop,=mac,macbook,iphone,ipad,mobil,mobildeksel,deksel,skjermbeskytter,tastatur,=mus,datamus,=ssd,minnekort,minnepenn,=lader,ladere,powerbank,router,skriver,blekkpatron,=toner,skjerm,ladekabel telefon,=usb,usb-lader,hurtiglader,trådløs lader,webkamera,headset,=chromebook,nettbrett,smartklokke,harddisk
    Lyd og bilde|🎧|hodetelefon,hodetelefoner,høyttaler,=tv,=airpods,soundbar,ørepropper,chromecast,=sonos,kamera,playstation,=xbox,nintendo
    Hvitevarer|🧺|vaskemaskin,tørketrommel,kjøleskap,fryser,oppvaskmaskin,komfyr,stekeovn,platetopp,mikrobølgeovn,støvsuger,kaffetrakter,vannkoker,brødrister,airfryer,hurtigmikser,stavmikser,=strykejern,kjøkkenmaskin
    Møbler|🛋️|=sofa,sidebord,salongbord,lampebord,=stol,stoler,=bord,skap,kommode,=seng,madrass,overmadrass,hylle,reol,bokhylle,=billy,=kallax,nattbord,spisebord,skrivebord,garderobe,skuff,benkeplate,benkbord,benkebord,kjøkkenbord,stuebord,=benk,benk,krakk,barkrakk,lenestol,kontorstol,spisestol,spisestoler,spisegruppe,hagemøbler,hagemøbel,hagestol,hagebord,hagegruppe,loungegruppe,solseng,parasoll,hynge,sofa,hjørnesofa,sovesofa,sengeramme,kontinentalseng,rammemadrass,sengebunn,sengegavl,tv-benk,tv benk,mediabenk,skjenk,vitrineskap,klesskap,klesstativ,klesstang,skohylle,skoskap,entrehylle,veggboks,vegghylle,=skap,skrivepult,=puff,sittepuff,=pax,=malm,=hemnes,=lack,=ektorp,=besta,=poäng,skapdør,kommoder,oppbevaringsbenk
    Tekstiler|🛏️|sengetøy,=laken,laken,håndkle,håndklær,=dyne,dyne,=pute,puter,gardin,gardiner,pledd,teppe,dørmatte,putevar,duk,dynetrekk,putetrekk,dynesett,sengesett,vinterdyne,sommerdyne,fiberdyne,dundyne,hodepute,sofapute,pyntepute,putefyll,badehåndkle,gulvteppe rye,=rye,ryer,ullteppe,rullegardin,plisségardin,persienne,lystett gardin,gardinstang,gardinskinne,=matte,badematte,=voksduk,kjøkkenhåndkle,stolpute,hagepute,=hynde
    Interiør|🖼️|ramme,=vase,lykt,lysestake,=bilde,speil,kurv,oppbevaringsboks,oppbevaring,julepynt,=pynt,dekor,klokke,bilderamme,fotoramme,blomsterpotte,=potte,urtepotte,lysholder,telysholder,=krans,kunstig blomst,kunstplante,veggklokke,vekkerklokke,kasse oppbevaring,plastboks,eske,skittentøyskurv,søppelbøtte,papirkurv,duftlys,plakat,=poster,krukke pynt,juletrepynt,julekule,=magnet
    Annet til hjemmet|🏡|diverse til hjemmet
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
    Leie av utstyr|🏗️|=leie,leie,utleie,stillas,container,=lift,tilhenger,=avfallscontainer,=tilhengerleie,maskinleie,minigraver
    """

    private static let departmentEmoji: [String: String] = [
        "Meieri og egg": "🥛", "Brød og bakevarer": "🍞", "Kjøtt og pålegg": "🥩", "Fisk": "🐟",
        "Frukt og grønt": "🥦", "Tørrvarer og middag": "🍝", "Snacks og godteri": "🍫", "Drikke": "🥤",
        "Husholdning": "🧽", "Hygiene og helse": "🧴", "Barn og dyr": "🧸", "Trelast og plater": "🪵",
        "Lim, fug og sparkel": "🧴", "Festemidler": "🔩", "Maling": "🎨", "Rør og VVS": "🚰", "Elektro": "🔌",
        "Gulv og flis": "🟨", "Isolasjon og tak": "🏠", "Andre byggevarer": "🧰", "Verktøy": "🛠️", "Hage": "🌷", "Bil": "🚗",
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
    /// Alle ordene appen kjenner. Brukes til å rette bokstaver som er lest feil.
    static var vocabulary: String { parsed.keywords.map(\.text).joined(separator: "\n") + "\n" + parsed.groups.map(\.name).joined(separator: "\n") }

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
        "Gulv og flis", "Isolasjon og tak", "Verktøy", "Andre byggevarer"
    ]
    private static let foodDepartments: Set<String> = [
        "Meieri og egg", "Brød og bakevarer", "Kjøtt og pålegg", "Fisk", "Frukt og grønt",
        "Tørrvarer og middag", "Snacks og godteri", "Drikke"
    ]

    /// De store mappene øverst i Varer.
    enum Area: String, CaseIterable, Identifiable {
        case food = "Mat og drikke", building = "Byggevarehandel", home = "Hus og hjem", person = "Klær og helse", leisure = "Fritid og transport", services = "Tjenester og regninger", other = "Annet"
        var id: String { rawValue }
        var symbol: String {
            switch self {
            case .food: return "cart.fill"
            case .building: return "hammer.fill"
            case .home: return "house.fill"
            case .person: return "tshirt.fill"
            case .leisure: return "figure.run"
            case .services: return "doc.text.fill"
            case .other: return "shippingbox.fill"
            }
        }
        var color: Int {
            switch self {
            case .food: return 0
            case .building: return 1
            case .home: return 6
            case .person: return 7
            case .leisure: return 2
            case .services: return 3
            case .other: return 11
            }
        }
    }
    static func area(department d: String) -> Area {
        if foodDepartments.contains(d) || d == "Kafé og servering" { return .food }
        if buildingDepartments.contains(d) { return .building }
        switch d {
        case "Husholdning", "Hjem og elektronikk", "Hage", "Barn og dyr": return .home
        case "Klær", "Hygiene og helse": return .person
        case "Fritid", "Bil": return .leisure
        case "Tjenester": return .services
        default: return .other
        }
    }

    /// Gruppene varer havner i når appen ikke vet hva de er. Bedre enn å gjette feil.
    static let looseGroups: Set<String> = [otherGroup, "Andre byggevarer", "Andre dagligvarer", "Annet til hjemmet"]
    static func fallback(_ store: StoreType) -> String {
        switch store {
        case .byggevare: return "Andre byggevarer"
        case .dagligvare: return "Andre dagligvarer"
        case .interior: return "Annet til hjemmet"
        case .klaer: return "Klær"
        case .servering: return "Restaurantmat"
        default: return otherGroup
        }
    }
    /// Grupper som har fått nytt navn.
    static let renamed = ["Panel og listverk": "Kledning og panel", "Tak og takrenner": "Takrenner og nedløp"]

    /// Finner varegruppen for et varenavn. Returnerer nil hvis ingenting passer godt nok.
    static func classify(_ name: String, store: StoreType? = nil) -> String? {
        let text = TextTools.normalize(TextTools.expand(name))
        let tokens = text.split(separator: " ").map(String.init)
        guard !tokens.isEmpty else { return nil }
        // «Benkbord med oppbevaring» er et benkbord. Det som står etter «med», er bare tilbehør.
        if let i = tokens.firstIndex(of: "med"), i > 0, let head = classify(tokens[..<i].joined(separator: " "), store: store) { return head }
        // «LIM 150ML PLASTMO»: første ord sier hva det er.
        if tokens[0] == "lim", tokens.count > 1, store != .dagligvare { return "Lim" }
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
                        else if t.hasPrefix(k.text) { s = len * (k.text.count == 4 ? 1.4 : 1.6) }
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
                if store == .interior || store == .elektronikk {
                    if dep == "Hjem og elektronikk" || dep == "Husholdning" { score *= 1.5 }
                    if foodDepartments.contains(dep) { score *= 0.4 }
                } else if store == .byggevare || store == .bil {
                    if buildingDepartments.contains(dep) { score *= 1.6 }
                    if foodDepartments.contains(dep) { score *= 0.35 }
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
        guard best >= 6 else { return store == .dagligvare || store == .interior ? nil : timber(text) }
        let group = parsed.groups[bestGroup].name
        // 19x148 er kledning, selv om kvitteringen kaller det konstruksjonsvirke. Bjelker og lekter er tykkere eller smalere.
        if group == "Konstruksjonsvirke", let m = Rx.first(#"(?<![\d.])(\d{2})\s?x\s?(\d{2,3})(?![\dx])"#, in: text), let t = Int(m[1]), let w = Int(m[2]),
           (12...22).contains(t), (95...250).contains(w) { return "Kledning og panel" }
        return group
    }

    /// «48x68 hvit» er trelast, selv om det ikke står noe annet.
    private static func timber(_ text: String) -> String? {
        guard let m = Rx.first(#"(?<![\dx.])(\d{2})\s?x\s?(\d{2,3})(?!\d|\s?x|\s?(?:cm|ml|cl|stk|pk))"#, in: text), let t = Int(m[1]), let w = Int(m[2]),
              [11, 12, 13, 14, 15, 16, 18, 19, 21, 22, 23, 25, 28, 30, 36, 48, 73, 98, 123, 148].contains(t),
              [36, 45, 48, 58, 68, 70, 73, 95, 98, 110, 120, 121, 123, 145, 148, 173, 195, 198, 223, 248].contains(w) else { return nil }
        return (12...22).contains(t) && w >= 95 ? "Kledning og panel" : "Konstruksjonsvirke"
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
