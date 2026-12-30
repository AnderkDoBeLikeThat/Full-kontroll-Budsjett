import Foundation

struct KnownStore { var name: String; var type: StoreType; var keys: [String] }

/// Norske kjeder appen kjenner igjen. Nøkler er normalisert tekst.
enum Stores {
    private static let table: [(StoreType, String)] = [
        (.dagligvare, """
        REMA 1000=rema 1000,rema1000,=rema;KIWI=kiwi minipris,=kiwi;Coop Extra=coop extra,extra coop,=extra;Coop Prix=coop prix,=prix;
        Coop Mega=coop mega;Coop Marked=coop marked;Obs=obs hypermarked,coop obs,=obs;MENY=meny,=meny;SPAR=eurospar,=spar;Joker=joker;
        Bunnpris=bunnpris;Matkroken=matkroken;Nærbutikken=nærbutikken;Oda=oda no,=oda;Holdbart=holdbart;Europris=europris;
        Normal=normal norge,=normal;Rusta=rusta;Nille=nille;Jacobs=jacobs;CC Mat=cc mat;Gigaboks=gigaboks;Snarkjøp=snarkjøp;
        ICA=ica maxi,ica supermarket;Willys=willys;Eurocash=eurocash;Nordby Supermarket=nordby supermarket;Coop=coop
        """),
        (.byggevare, """
        Obs BYGG=obs bygg,coop obs bygg,coop byggmix,=obsbygg,extra bygg;Byggmax=byggmax;MAXBO=maxbo;Byggmakker=byggmakker;Montér=montér,monter;XL-BYGG=xl bygg;
        Byggtorget=byggtorget;Bygger'n=bygger n,byggern;Optimera=optimera;Neumann Bygg=neumann bygg;Gausdal Landhandleri=gausdal landhandleri;
        Flisekompaniet=flisekompaniet;Modena=modena fliser;Megaflis=megaflis;Fargerike=fargerike;Happy Homes=happy homes;Flügger=flügger;
        Bademiljø=bademiljø;VVS Eksperten=vvs eksperten;Comfort=comfort rørlegger;Bauhaus=bauhaus;Byggeriet=byggeriet;Ahlsell=ahlsell;
        Brødrene Dahl=brødrene dahl;Motek=motek;Würth=würth;Elektroimportøren=elektroimportøren;BadogVarme=badogvarme;VVSkupp=vvskupp;
        Bygghjemme=bygghjemme;Staypro=staypro;Parkettpartner=parkettpartner;Golvabia=golvabia;Hornbach=hornbach;Malorama=malorama;Carlsen Fritzøe=carlsen fritzøe
        """),
        (.bil, """
        Biltema=biltema;Jula=jula norge,=jula;Mekonomen=mekonomen;Verktøy AS=verktøy as;Tools=tools as;Dekkmann=dekkmann;Vianor=vianor;Bilxtra=bilxtra;Thansen=thansen;Verktøyhuset=verktøyhuset
        """),
        (.elektronikk, """
        Elkjøp=elkjøp;Power=power norge,=power;Komplett=komplett no,=komplett;NetOnNet=netonnet;Clas Ohlson=clas ohlson,clas ohison;Kjell & Company=kjell company,kjell co;Eplehuset=eplehuset;
        Multicom=multicom;Proshop=proshop;Telenorbutikken=telenorbutikken;Teknikmagasinet=teknikmagasinet;Apple=apple store
        """),
        (.interior, """
        IKEA=ikea;JYSK=jysk;Bohus=bohus;Skeidar=skeidar;Kid=kid interiør,=kid;Princess=princess interiør;Kitch'n=kitch n,kitchn;Tilbords=tilbords;Søstrene Grene=søstrene grene;
        Fagmøbler=fagmøbler;Møbelringen=møbelringen;Hødnebø=hødnebø;Bolia=bolia;Lampehuset=lampehuset;Home & Cottage=home cottage;Christiania Glasmagasin=glasmagasin;Flying Tiger=flying tiger
        """),
        (.klaer, """
        H&M=h m,hennes mauritz;Cubus=cubus;Dressmann=dressmann;Lindex=lindex;KappAhl=kappahl;Zara=zara;BikBok=bikbok,bik bok;Carlings=carlings;Volt=volt;Gina Tricot=gina tricot;Vero Moda=vero moda;
        Eurosko=eurosko;Skoringen=skoringen;DNA=dna sko;Zalando=zalando;Barnas Hus=barnas hus;Name It=name it;Follestad=follestad;Match=match;Sparkjøp=sparkjøp;Ecco=ecco;Uniqlo=uniqlo;Weekday=weekday;Boozt=boozt
        """),
        (.apotek, """
        Apotek 1=apotek 1,apotek1;Vitusapotek=vitusapotek,vitus apotek;Boots apotek=boots apotek,=boots;Farmasiet=farmasiet;Apotera=apotera;Life=life helse;VITA=vita;Kicks=kicks;Specsavers=specsavers;Brilleland=brilleland;Synsam=synsam;Normal Apotek=sykehusapotek
        """),
        (.drivstoff, """
        Circle K=circle k,circlek;Esso=esso;Shell=shell,uno x shell,st1 shell;YX=yx;Uno-X=uno x;St1=st1;Best=best stasjon,best bensin;Tesla Supercharger=tesla supercharger;Recharge=recharge as;Mer=mer norway;Eviny=eviny;Kople=kople;Bunker Oil=bunker oil
        """),
        (.servering, """
        McDonald's=mcdonald s,mcdonalds,mc donald;Burger King=burger king;Espresso House=espresso house;Starbucks=starbucks;Narvesen=narvesen;7-Eleven=7 eleven;Peppes Pizza=peppes;Pizzabakeren=pizzabakeren;Dominos=domino s,dominos;
        Subway=subway;Max Burgers=max burgers,max hamburger;Egon=egon restaurant,=egon;Kaffebrenneriet=kaffebrenneriet;Stockfleths=stockfleths;Backstube=backstube;Godt Brød=godt brød;Baker Hansen=baker hansen;Foodora=foodora;Wolt=wolt;Deli de Luca=deli de luca;Big Horn=big horn;Yo! Sushi=yo sushi;Jafs=jafs;Olivia=olivia
        """),
        (.sport, """
        XXL=xxl sport,=xxl;Sport 1=sport 1;Intersport=intersport;Anton Sport=anton sport;G-MAX=g max;Torshov Sport=torshov sport;Skandinavisk Høyfjellsutstyr=høyfjellsutstyr;SATS=sats;Milrab=milrab;Oslo Sportslager=oslo sportslager;Stadium=stadium
        """),
        (.hage, """
        Plantasjen=plantasjen;Felleskjøpet=felleskjøpet;Hageland=hageland;Mester Grønn=mester grønn;Interflora=interflora;Blomsterringen=blomsterringen;Floriss=floriss;Oslo Hagesenter=hagesenter
        """),
        (.vin, "Vinmonopolet=vinmonopolet,=vinmonopol;Tax Free=tax free,taxfree,avinor duty,travel retail;Systembolaget=systembolaget"),
        (.bok, "Ark=ark bokhandel,=ark;Norli=norli;Notabene=notabene;Bokklubben=bokklubben;Lekia=lekia;Ringo=ringo;Extra Leker=extra leker;Adlibris=adlibris;Panduro=panduro;Outland=outland;Sprell=sprell;Sostrene=lekehuset"),
        (.dyr, "Musti=musti,vetzoo;Dyrekassen=dyrekassen;Buddy=buddy dyrebutikk;Petworld=petworld;Tropehagen Zoo=tropehagen;AniCura=anicura;Evidensia=evidensia"),
        (.netthandel, "Amazon=amazon;eBay=ebay;Temu=temu;AliExpress=aliexpress;CDON=cdon;Finn=finn no;Fyndiq=fyndiq;Ellos=ellos;Blivakker=blivakker;Lyko=lyko;Nelly=nelly;Etsy=etsy;Shein=shein"),
        (.tjeneste, """
        Tibber=tibber;Fjordkraft=fjordkraft;Hafslund=hafslund;Elvia=elvia;Fortum=fortum;NorgesEnergi=norgesenergi;Lyse=lyse energi,lyse tele;Lnett=lnett;BKK=bkk;Tensio=tensio;Glitre Nett=glitre;Å Energi=å energi,agder energi;Ishavskraft=ishavskraft;Gudbrandsdal Energi=gudbrandsdal energi;Kraftriket=kraftriket;Motkraft=motkraft;
        Telenor=telenor;Telia=telia;ice=ice norge,ice communication;Altibox=altibox;OneCall=onecall;Talkmore=talkmore;MyCall=mycall;Chili Mobil=chili mobil;Get=get as;
        Gjensidige=gjensidige;If=if skadeforsikring;Tryg=tryg forsikring;Fremtind=fremtind;Frende=frende;Storebrand=storebrand;Eika=eika forsikring;
        NRK=nrk;Netflix=netflix;Spotify=spotify;Viaplay=viaplay;TV 2=tv 2 play,tv 2 as;Vy=vygruppen,=vy;Ruter=ruter as;Norwegian=norwegian air;SAS=scandinavian airlines;Posten=posten norge,=posten;PostNord=postnord;Fjellinjen=fjellinjen;AutoPASS=autopass,ferde as,vegfinans;EasyPark=easypark;Statens vegvesen=statens vegvesen;Skatteetaten=skatteetaten;Lånekassen=lånekassen;Sector Alarm=sector alarm;Verisure=verisure;OBOS=obos;Boligbyggelag=boligbyggelag;Kommune=kommune;Tannlege=tannlege;Legesenter=legesenter,legekontor
        """)
    ]

    static let all: [KnownStore] = table.flatMap { type, text -> [KnownStore] in
        text.replacingOccurrences(of: "\n", with: " ").split(separator: ";").compactMap { item in
            let p = item.split(separator: "=", maxSplits: 1).map { $0.trimmingCharacters(in: .whitespaces) }
            guard p.count == 2 else { return nil }
            return KnownStore(name: p[0], type: type, keys: p[1].split(separator: ",").map { String($0) })
        }
    }

    /// Leter etter en kjent kjede i de øverste linjene. Tåler én feillest bokstav i lange navn.
    static func detect(in rows: [String], shortNames: Bool = true) -> KnownStore? {
        var best: (score: Double, store: KnownStore)?
        for (i, row) in rows.enumerated() {
            let text = TextTools.normalize(row)
            guard !text.isEmpty else { continue }
            let padded = " " + text + " "
            let tokens = text.split(separator: " ").map(String.init)
            for s in all {
                for raw in s.keys {
                    let exact = raw.hasPrefix("=")
                    if exact && !shortNames { continue }
                    let key = exact ? String(raw.dropFirst()) : raw
                    var score = 0.0
                    if padded.contains(" " + key + " ") {
                        // Korte, tvetydige navn må stå først på linjen eller nesten alene.
                        if exact && (tokens.count > 4 || !text.hasPrefix(key) || (key == "kid" && text.contains(where: \.isNumber))) { continue }
                        score = Double(key.count) + 6
                    } else if !exact && key.count >= 7 && !key.contains(" ") {
                        for t in tokens where t.first == key.first && TextTools.distance(t, key, limit: 1) <= 1 { score = Double(key.count) }
                    }
                    guard score > 0 else { continue }
                    score -= Double(i) * 0.9
                    if best == nil || score > best!.score { best = (score, s) }
                }
            }
        }
        return best?.store
    }

    static func type(of name: String) -> StoreType? {
        let n = TextTools.normalize(name)
        return all.first { TextTools.normalize($0.name) == n }?.type ?? detect(in: [name])?.type
    }
}
