import Foundation

/// Oppskriftene som følger med appen. Skrevet for denne appen, alle mengder gjelder fire personer.
///
/// @id|navn|ikon|type
/// #utgave|minutter            «Hjemmelaget» eller «Med ferdigprodukt»
/// - vare|mengde|kan byttes med
/// + valgfritt tilbehør|mengde|kan byttes med
/// * basisvare de fleste har|mengde
/// > ett steg
enum RecipeText {
    static let all = pasta + mince + chicken + fish + soup + stew + taco + sweet + veggie + classic + light

    static let pasta = """
    @carbonara|Pasta carbonara|🍝|Pasta
    #Hjemmelaget|25
    - Spaghetti|400 g|Linguine,Tagliatelle,Penne
    - Bacon|200 g|Pancetta,Skinke
    - Egg|4 stk
    - Parmesan|100 g|Grana Padano,Pecorino
    + Purreløk|0.5 stk
    + Hvitløk|1 fedd
    + Persille|1 potte
    * Pepper|
    * Salt|
    > Kok spagettien i godt saltet vann etter tiden på pakken. Ta vare på 2 dl av pastavannet.
    > Skjær baconet i biter og stek det sprøtt på middels varme, 6–8 minutter. Har du purreløk eller hvitløk, steker du det med de siste 2 minuttene.
    > Visp sammen 2 hele egg, 2 eggeplommer, revet parmesan og mye pepper.
    > Ta pannen av varmen. Vend inn den varme spagettien og 1 dl pastavann, og vent i et halvt minutt.
    > Rør inn eggeblandingen til sausen er blank og kremet. Spe med mer pastavann om den er tykk. Pannen må ikke stå på varmen, da blir det eggerøre.
    > Server med en gang, med mer parmesan, pepper og gjerne persille.
    #Med ferdigprodukt|20
    - Spaghetti|400 g|Linguine,Tagliatelle,Penne
    - Carbonarasaus|1 glass|Carbonarasaus pose
    - Bacon|150 g|Skinke
    + Purreløk|0.5 stk
    + Parmesan|50 g|Revet ost
    * Pepper|
    * Salt|
    > Kok spagettien i saltet vann etter tiden på pakken.
    > Stek baconet sprøtt, gjerne med purreløk i skiver.
    > Varm carbonarasausen forsiktig. Bruker du pose, følger du mengdene på posen.
    > Vend sammen spagetti, saus og bacon. Topp med pepper og parmesan.

    @bolognese|Spagetti bolognese|🍝|Pasta
    #Hjemmelaget|45
    - Spaghetti|400 g|Tagliatelle,Penne,Fullkornspasta
    - Kjøttdeig|400 g|Karbonadedeig,Kyllingdeig,Vegetardeig
    - Hakkede tomater|2 boks
    - Løk|1 stk
    - Hvitløk|2 fedd
    - Gulrot|2 stk
    - Tomatpuré|2 ss
    + Stangselleri|2 stk
    + Parmesan|50 g|Revet ost
    + Basilikum|1 potte
    * Olje|1 ss
    * Oregano|1 ts
    * Salt|
    * Pepper|
    > Finhakk løk, hvitløk, gulrot og eventuelt selleri. Fres det mykt i olje, omtrent 5 minutter.
    > Skru opp varmen og brun kjøttdeigen til den er gjennomstekt og smuldrer.
    > Rør inn tomatpuré og oregano. Hell i hakkede tomater og 1 dl vann.
    > La sausen småkoke i 25 minutter. Smak til med salt og pepper.
    > Kok spagettien mens sausen trekker. Server med parmesan og basilikum.
    #Med ferdigprodukt|25
    - Spaghetti|400 g|Tagliatelle,Penne,Fullkornspasta
    - Kjøttdeig|400 g|Karbonadedeig,Kyllingdeig,Vegetardeig
    - Bolognesesaus|1 glass|Bolognesesaus pose
    + Løk|1 stk
    + Gulrot|1 stk
    + Parmesan|50 g|Revet ost
    * Olje|1 ss
    * Salt|
    > Kok spagettien i saltet vann etter tiden på pakken.
    > Brun kjøttdeigen i olje til den er gjennomstekt. Stek gjerne med hakket løk og revet gulrot.
    > Hell over bolognesesausen og la det småkoke i 10 minutter. Bruker du pose, følger du mengden vann på posen.
    > Server over spagettien, gjerne med parmesan.

    @lasagne|Lasagne|🍝|Pasta
    #Hjemmelaget|80
    - Kjøttdeig|500 g|Karbonadedeig,Vegetardeig
    - Lasagneplater|250 g|Fullkorn lasagneplater
    - Hakkede tomater|2 boks
    - Løk|1 stk
    - Hvitløk|2 fedd
    - Tomatpuré|2 ss
    - Smør|50 g
    - Hvetemel|4 ss
    - Melk|7 dl
    - Revet ost|200 g|Mozzarella
    + Gulrot|2 stk
    + Spinat|100 g
    + Salat|1 pose
    * Olje|1 ss
    * Oregano|2 ts
    * Muskat|
    * Salt|
    * Pepper|
    > Fres hakket løk, hvitløk og eventuelt revet gulrot i olje. Brun kjøttdeigen sammen med det.
    > Tilsett tomatpuré, hakkede tomater og oregano. Småkok i 15 minutter og smak til med salt og pepper.
    > Smelt smør i en kjele, rør inn hvetemel og spe med melk litt om gangen under omrøring. La den hvite sausen koke i 5 minutter. Smak til med salt og litt muskat.
    > Sett ovnen på 200 grader.
    > Legg lagvis i en ildfast form: kjøttsaus, lasagneplater, hvit saus. Har du spinat, legger du den i midten. Avslutt med hvit saus og revet ost.
    > Stek midt i ovnen i 35–40 minutter. La lasagnen hvile i 10 minutter før du skjærer i den. Server gjerne med salat.
    #Med ferdigprodukt|55
    - Lasagne middagspakke|1 pk
    - Kjøttdeig|400 g|Karbonadedeig,Vegetardeig
    - Revet ost|150 g|Mozzarella
    + Melk|3 dl
    + Gulrot|2 stk
    + Salat|1 pose
    * Olje|1 ss
    > Sett ovnen på temperaturen som står på pakken, vanligvis 200 grader. Sjekk også om pakken skal ha melk.
    > Brun kjøttdeigen i olje til den er gjennomstekt, gjerne med revet gulrot.
    > Lag sausene slik det står på pakken, og legg lagvis i en ildfast form.
    > Strø over revet ost og stek til lasagnen er gyllen, omtrent 30 minutter. Server gjerne med salat.

    @kremetkyllingpasta|Kremet kyllingpasta|🍝|Pasta
    #Hjemmelaget|30
    - Penne|400 g|Fusilli,Tagliatelle,Fullkornspasta
    - Kyllingfilet|500 g|Kyllinglår uten bein,Strimlet kylling
    - Matfløte|3 dl|Crème fraîche
    - Hvitløk|2 fedd
    - Parmesan|60 g|Revet ost
    - Spinat|100 g|Ruccola
    + Soltørkede tomater|1 glass
    + Sjampinjong|250 g
    * Olje|1 ss
    * Salt|
    * Pepper|
    > Kok pennen i saltet vann etter tiden på pakken. Ta vare på litt av vannet.
    > Skjær kyllingfiletene i strimler, krydre med salt og pepper, og stek dem i olje til de er helt gjennomstekt, 6–8 minutter. Stek gjerne med sjampinjong.
    > Tilsett finhakket hvitløk, og soltørkede tomater om du bruker det. Stek i 1 minutt.
    > Hell i matfløte og la det koke i 4 minutter. Rør inn parmesan og spinat til spinaten faller sammen.
    > Vend inn pastaen, og spe med pastavann om sausen er tykk.
    #Med ferdigprodukt|20
    - Penne|400 g|Fusilli,Tagliatelle,Fullkornspasta
    - Kyllingfilet|500 g|Strimlet kylling,Ferdigstekt kylling
    - Pastasaus med fløte|1 glass|Alfredosaus,Pastasaus pose
    + Spinat|100 g
    + Parmesan|50 g|Revet ost
    * Olje|1 ss
    * Salt|
    > Kok pennen i saltet vann etter tiden på pakken.
    > Skjær kyllingfiletene i strimler og stek dem i olje til de er helt gjennomstekt, 6–8 minutter.
    > Hell i pastasausen og varm den opp. Vend inn spinat og pasta, og topp med parmesan.

    @pestopasta|Pasta med pesto|🍝|Pasta
    #Hjemmelaget|20
    - Fusilli|400 g|Spaghetti,Penne,Fullkornspasta
    - Basilikum|2 potte
    - Pinjekjerner|50 g|Cashewnøtter,Mandler
    - Parmesan|60 g|Grana Padano
    - Hvitløk|1 fedd
    - Olivenolje|1 dl
    + Cherrytomater|250 g
    + Mozzarella|125 g
    + Kyllingfilet|400 g|Ferdigstekt kylling
    * Salt|
    > Kok fusilli i saltet vann etter tiden på pakken. Skal du ha kylling til, steker du den i strimler til den er helt gjennomstekt.
    > Rist pinjekjernene lett i en tørr panne.
    > Kjør basilikum, pinjekjerner, parmesan, hvitløk og olivenolje til pesto. Smak til med salt.
    > Vend pastaen med pesto og litt pastavann. Topp gjerne med tomater og mozzarella.
    #Med ferdigprodukt|15
    - Fusilli|400 g|Spaghetti,Penne,Fullkornspasta
    - Grønn pesto|1 glass|Rød pesto
    + Cherrytomater|250 g
    + Mozzarella|125 g
    + Parmesan|40 g
    + Kyllingfilet|400 g|Ferdigstekt kylling
    * Salt|
    > Kok fusilli i saltet vann etter tiden på pakken. Skal du ha kylling til, steker du den i strimler til den er helt gjennomstekt.
    > Hell av vannet, men spar en halv desiliter.
    > Vend inn pesto og pastavann. Topp gjerne med tomater, mozzarella og parmesan.

    @makaroniogost|Makaroni med ostesaus|🧀|Pasta
    #Hjemmelaget|40
    - Makaroni|400 g|Penne
    - Smør|50 g
    - Hvetemel|4 ss
    - Melk|8 dl
    - Cheddar|200 g|Revet ost,Norvegia
    + Bacon|150 g
    + Brokkoli|1 stk
    + Griljermel|3 ss
    * Sennep|1 ts
    * Salt|
    * Pepper|
    > Kok makaronien 2 minutter kortere enn det står på pakken. Kok gjerne brokkoli i buketter med de siste minuttene.
    > Smelt smør, rør inn hvetemel og spe med melk under omrøring. La sausen koke i 5 minutter.
    > Ta kjelen av varmen og rør inn revet cheddar og sennep. Smak til med salt og pepper.
    > Bland med makaronien og ha det i en ildfast form. Strø over griljermel og stekt bacon om du bruker det.
    > Stek på 220 grader i 15 minutter, til toppen er gyllen.
    #Med ferdigprodukt|15
    - Mac and cheese|2 pk
    + Brokkoli|1 stk
    + Bacon|150 g|Skinke
    * Smør|2 ss
    * Melk|1 dl
    > Kok makaronien etter tiden på pakken, gjerne med brokkoli i buketter de siste 3 minuttene.
    > Hell av vannet og rør inn osteblandingen sammen med smør og melk, etter mengdene på pakken.
    > Topp gjerne med sprøstekt bacon.

    @pastatomat|Pasta med tomatsaus|🍅|Pasta
    #Hjemmelaget|30
    - Spaghetti|400 g|Penne,Fullkornspasta
    - Hakkede tomater|2 boks
    - Løk|1 stk
    - Hvitløk|3 fedd
    - Tomatpuré|2 ss
    + Basilikum|1 potte
    + Mozzarella|125 g|Burrata
    + Parmesan|40 g
    + Oliven|0.5 glass
    * Olje|2 ss
    * Sukker|1 ts
    * Salt|
    * Pepper|
    > Fres finhakket løk i olje på svak varme i 6–7 minutter. Tilsett hvitløk det siste minuttet.
    > Rør inn tomatpuré, hakkede tomater og sukker. Småkok i 15–20 minutter. Smak til med salt og pepper.
    > Kok spagettien i saltet vann.
    > Vend sammen, og topp gjerne med basilikum, ost og oliven.
    #Med ferdigprodukt|15
    - Spaghetti|400 g|Penne,Fullkornspasta
    - Tomatsaus|1 glass|Arrabbiatasaus
    + Basilikum|1 potte
    + Mozzarella|125 g
    + Parmesan|40 g
    * Salt|
    > Kok spagettien i saltet vann etter tiden på pakken.
    > Varm tomatsausen og vend sammen. Topp gjerne med basilikum og ost.

    @scampipasta|Pasta med scampi|🍤|Pasta
    #Hjemmelaget|25
    - Linguine|400 g|Spaghetti,Tagliatelle
    - Scampi|400 g|Reker
    - Hvitløk|4 fedd
    - Chili|1 stk
    - Sitron|1 stk
    - Smør|50 g
    + Persille|1 potte
    + Cherrytomater|250 g
    * Olje|2 ss
    * Salt|
    > Tin scampien og tørk den godt med kjøkkenpapir.
    > Kok linguinen i saltet vann. Ta vare på 1 dl pastavann.
    > Stek scampien i olje på sterk varme, 1–2 minutter på hver side, til den er rosa. Ta den ut av pannen.
    > Smelt smør på middels varme og fres hvitløk og chili i 1 minutt. Ha gjerne i tomater.
    > Ha i pastavann, saft av sitron, pasta og scampi. Vend godt, smak til med salt og topp med persille.

    """
    static let mince = """
    @kjottkaker|Kjøttkaker i brun saus|🍽️|Kjøtt
    #Hjemmelaget|60
    - Kjøttdeig|500 g|Karbonadedeig
    - Poteter|900 g
    - Gulrot|4 stk|Brokkoli,Kålrot
    - Løk|1 stk
    - Egg|1 stk
    - Melk|1.5 dl
    - Potetmel|2 ss
    - Smør|60 g
    - Hvetemel|4 ss
    - Oksebuljong|2 terning
    + Tyttebærsyltetøy|1 glass
    + Erter|200 g|Ertestuing
    * Ingefær malt|0.5 ts
    * Muskat|0.5 ts
    * Salt|1.5 ts
    * Pepper|
    > Rør kjøttdeig og salt seigt. Arbeid inn potetmel, egg, krydder og finrevet løk, og spe med melk.
    > Form kaker med en skje og brun dem i halvparten av smøret.
    > Kok poteter og gulrot møre, omtrent 20 minutter.
    > Smelt resten av smøret i en kjele og rør inn hvetemel. La det bli nøttebrunt under omrøring. Spe med 8 dl vann og buljong, og la sausen koke i 5 minutter.
    > Legg kjøttkakene i sausen og la dem trekke i 10–15 minutter, til de er gjennomstekt.
    > Server med poteter, grønnsaker og gjerne tyttebærsyltetøy.
    #Med ferdigprodukt|30
    - Kjøttkaker|800 g|Karbonader,Kyllingkjøttkaker,Vegetarkaker
    - Brun saus|1 pose
    - Poteter|900 g|Potetmos pulver
    - Gulrot|4 stk|Brokkoli,Frossen grønnsaksblanding
    + Tyttebærsyltetøy|1 glass
    + Ertestuing|1 pose|Erter
    * Salt|
    > Kok poteter og gulrot møre, omtrent 20 minutter.
    > Lag den brune sausen etter mengden vann på posen.
    > Legg kjøttkakene i sausen og varm dem godt gjennom, omtrent 10 minutter.
    > Server med poteter, gulrot og gjerne tyttebærsyltetøy.

    @karbonader|Karbonader med løk|🥩|Kjøtt
    #Hjemmelaget|40
    - Karbonadedeig|600 g|Kjøttdeig
    - Løk|3 stk
    - Poteter|900 g
    - Gulrot|4 stk|Brokkoli,Blomkål
    - Smør|40 g
    + Egg|4 stk
    + Rødbeter|1 glass
    * Salt|1 ts
    * Pepper|
    > Kok poteter og gulrot møre, omtrent 20 minutter.
    > Del karbonadedeigen i 8 og form flate kaker. Krydre med salt og pepper.
    > Stek løk i skiver gyllen i halvparten av smøret på svak varme, omtrent 12 minutter.
    > Stek karbonadene i resten av smøret, 3–4 minutter på hver side, til de er gjennomstekt.
    > Server med løken på toppen, og gjerne speilegg og rødbeter.

    @hamburger|Hamburger|🍔|Kjøtt
    #Hjemmelaget|30
    - Kjøttdeig|600 g|Karbonadedeig,Kyllingdeig,Vegetardeig
    - Hamburgerbrød|4 stk|Briochebrød
    - Salat|1 stk
    - Tomat|2 stk
    - Rødløk|1 stk|Løk
    + Cheddar|4 skive|Norvegia
    + Bacon|150 g
    + Sylteagurk|1 glass
    + Hamburgerdressing|1 flaske
    + Pommes frites|700 g|Båtpoteter
    * Ketchup|
    * Salt|
    * Pepper|
    * Olje|1 ss
    > Sett pommes frites i ovnen etter tiden på pakken, om du skal ha det til.
    > Del kjøttdeigen i 4 og form flate burgere som er litt større enn brødene. Lag en liten grop i midten.
    > Krydre med salt og pepper rett før steking. Stek i olje på sterk varme, 3–4 minutter på hver side. Burgere av kjøttdeig skal være gjennomstekt.
    > Legg på cheddar det siste minuttet. Varm hamburgerbrødene.
    > Bygg burgerne med salat, tomat, løk, ketchup og det du ellers vil ha.
    #Med ferdigprodukt|20
    - Hamburgere|4 stk|Kyllingburgere,Vegetarburgere
    - Hamburgerbrød|4 stk|Briochebrød
    - Salat|1 stk
    - Tomat|2 stk
    + Cheddar|4 skive|Norvegia
    + Løk|1 stk
    + Hamburgerdressing|1 flaske
    + Pommes frites|700 g|Båtpoteter
    * Ketchup|
    > Sett pommes frites i ovnen etter tiden på pakken, om du skal ha det til.
    > Stek hamburgerne gjennom etter tiden på pakken. Legg på cheddar det siste minuttet.
    > Varm hamburgerbrødene og fyll med salat, tomat, ketchup og det du ellers vil ha.

    @kjottboller|Kjøttboller i tomatsaus|🍅|Kjøtt
    #Hjemmelaget|45
    - Kjøttdeig|500 g|Karbonadedeig,Kyllingdeig
    - Spaghetti|400 g|Ris,Fullkornspasta
    - Hakkede tomater|2 boks
    - Løk|1 stk
    - Hvitløk|2 fedd
    - Egg|1 stk
    - Griljermel|4 ss
    - Tomatpuré|2 ss
    + Parmesan|50 g|Revet ost
    + Basilikum|1 potte
    * Olje|2 ss
    * Salt|
    * Pepper|
    > Bland kjøttdeig, egg, griljermel, halvparten av den finhakkede løken, salt og pepper. Form små boller.
    > Brun kjøttbollene i olje og ta dem ut av pannen.
    > Fres resten av løken og hvitløken, tilsett tomatpuré og hakkede tomater, og la det småkoke i 10 minutter.
    > Legg bollene i sausen og la dem trekke i 10 minutter, til de er gjennomstekt.
    > Kok spagettien, og server gjerne med parmesan og basilikum.
    #Med ferdigprodukt|20
    - Kjøttboller|600 g|Vegetarboller
    - Tomatsaus|1 glass
    - Spaghetti|400 g|Ris,Fullkornspasta
    + Parmesan|50 g|Revet ost
    * Salt|
    > Kok spagettien i saltet vann etter tiden på pakken.
    > Varm kjøttbollene i tomatsausen i 10 minutter, til de er varme tvers gjennom.
    > Server gjerne med parmesan.

    @biffmedpoteter|Biff med ovnsbakte poteter|🥩|Kjøtt
    #Hjemmelaget|50
    - Biff|700 g|Entrecôte,Flatbiff,Ytrefilet
    - Poteter|900 g|Søtpotet
    - Brokkoli|1 stk|Aspargesbønner,Sukkererter
    - Smør|40 g
    + Bearnaisesaus|1 pk|Peppersaus
    + Sjampinjong|250 g
    + Hvitløk|2 fedd
    * Olje|3 ss
    * Salt|
    * Pepper|
    > Ta biffene ut av kjøleskapet en halvtime før steking. Sett ovnen på 220 grader.
    > Del potetene i båter, vend dem med olje og salt, og stek dem i ovnen i 35–40 minutter.
    > Tørk biffene, krydre med salt og pepper, og stek dem på sterk varme i 2–3 minutter på hver side. Ha i smøret og gjerne hvitløk mot slutten, og øs over.
    > La biffene hvile i 5–8 minutter. Kjernetemperatur 55–57 grader gir rosa kjøtt.
    > Kok brokkolien i 3 minutter. Server med sausen du liker.

    @koteletter|Svinekoteletter med poteter|🍖|Kjøtt
    #Hjemmelaget|35
    - Svinekoteletter|4 stk|Nakkekoteletter,Kyllingfilet
    - Poteter|900 g
    - Gulrot|4 stk|Brokkoli,Blomkål
    - Smør|40 g
    - Matfløte|2 dl|Crème fraîche
    + Sjampinjong|250 g
    + Løk|1 stk
    * Salt|
    * Pepper|
    * Soyasaus|1 ss
    > Kok poteter og gulrot møre, omtrent 20 minutter.
    > Krydre kotelettene med salt og pepper. Stek dem i smør på middels høy varme, 4–5 minutter på hver side, til de er gjennomstekt. Ta dem ut av pannen.
    > Stek gjerne sjampinjong og løk i samme panne.
    > Hell i matfløte og soyasaus, og la det koke i 3–4 minutter. Legg kotelettene tilbake i sausen.
    #Med ferdigprodukt|30
    - Svinekoteletter|4 stk|Nakkekoteletter,Kyllingfilet
    - Poteter|900 g|Ferdigkokte poteter
    - Fløtesaus|1 pose|Peppersaus,Soppsaus
    - Frossen grønnsaksblanding|500 g|Gulrot
    * Smør|1 ss
    * Melk|
    * Salt|
    * Pepper|
    > Kok potetene møre, omtrent 20 minutter.
    > Krydre kotelettene og stek dem i smør, 4–5 minutter på hver side, til de er gjennomstekt.
    > Lag fløtesausen etter mengdene på posen, og kok grønnsakene.

    @polseogpotetmos|Pølser med potetmos|🌭|Kjøtt
    #Hjemmelaget|35
    - Pølser|8 stk|Kjøttpølse,Kyllingpølse,Vegetarpølse
    - Poteter|1000 g
    - Melk|2 dl
    - Smør|50 g
    + Gulrot|4 stk|Erter
    + Løk|1 stk
    * Ketchup|
    * Sennep|
    * Muskat|
    * Salt|
    > Skrell potetene, del dem i biter og kok dem møre, omtrent 15 minutter. Hell av vannet og la dem dampe av seg.
    > Mos potetene med smør og varm melk. Smak til med salt og litt muskat.
    > Stek pølsene, eller la dem trekke i varmt vann. De skal ikke koke.
    > Server med ketchup, sennep og gjerne grønnsaker og stekt løk.
    #Med ferdigprodukt|15
    - Pølser|8 stk|Kjøttpølse,Kyllingpølse,Vegetarpølse
    - Potetmos pulver|1 pk|Ferdig potetmos
    + Erter|300 g|Frossen grønnsaksblanding
    * Ketchup|
    * Sennep|
    * Melk|
    > La pølsene trekke i varmt vann i 8–10 minutter, eller stek dem.
    > Lag potetmosen etter pakken, ofte med litt melk.
    > Varm gjerne erter, og server med ketchup og sennep.

    @medister|Medisterkaker med surkål|🍽️|Kjøtt
    #Med ferdigprodukt|35
    - Medisterkaker|800 g
    - Poteter|900 g
    - Surkål|1 pk|Rødkål
    - Brun saus|1 pose
    + Tyttebærsyltetøy|1 glass
    * Smør|1 ss
    * Salt|
    > Kok potetene møre, omtrent 20 minutter.
    > Stek medisterkakene i smør på middels varme til de er varme og gyldne.
    > Varm surkålen, og lag den brune sausen etter posen.
    > Server med poteter og gjerne tyttebærsyltetøy.

    """
    static let chicken = """
    @tandoori|Kylling tandoori|🍛|Kylling
    #Hjemmelaget|50
    - Kyllingfilet|600 g|Kyllinglår uten bein
    - Yoghurt naturell|3 dl|Gresk yoghurt
    - Ris|4 dl|Basmatiris,Fullkornsris
    - Hvitløk|3 fedd
    - Ingefær|1 bit
    - Sitron|1 stk|Lime
    - Garam masala|1 ss|Tandoorikrydder
    - Paprika|1 stk
    + Naan|4 stk
    + Agurk|0.5 stk
    + Koriander|1 potte
    + Mangochutney|1 glass
    * Paprikapulver|1 ss
    * Spisskummen|1 ts
    * Gurkemeie|1 ts
    * Chilipulver|0.5 ts
    * Olje|1 ss
    * Salt|1 ts
    > Rør sammen halvparten av yoghurten, revet hvitløk og ingefær, sitronsaft, alt krydderet, salt og olje.
    > Del kyllingen i store biter og vend dem i marinaden. La det stå i minst 20 minutter, gjerne over natten i kjøleskap.
    > Sett ovnen på 225 grader. Legg kylling og paprika på et stekebrett og stek i 18–20 minutter, til kyllingen er helt gjennomstekt.
    > Kok risen etter pakken.
    > Rør gjerne revet agurk i resten av yoghurten. Server med naan, koriander og mangochutney om du vil.
    #Med ferdigprodukt|25
    - Kyllingfilet|600 g|Kyllinglår uten bein,Strimlet kylling
    - Tandoorisaus|1 glass|Tikka masala saus
    - Ris|4 dl|Basmatiris,Fullkornsris
    + Paprika|1 stk
    + Naan|4 stk
    + Yoghurt naturell|2 dl
    + Mangochutney|1 glass
    * Olje|1 ss
    * Salt|
    > Kok risen etter pakken.
    > Skjær kyllingen i biter og stek den i olje i 5–6 minutter. Ta gjerne med paprika i strimler.
    > Hell over tandoorisausen og la det småkoke i 10 minutter, til kyllingen er helt gjennomkokt.
    > Server med ris, og gjerne naan, yoghurt og mangochutney.

    @tikkamasala|Kylling tikka masala|🍛|Kylling
    #Hjemmelaget|45
    - Kyllingfilet|600 g|Kyllinglår uten bein
    - Ris|4 dl|Basmatiris,Fullkornsris
    - Hakkede tomater|1 boks
    - Matfløte|2 dl|Kokosmelk
    - Yoghurt naturell|1 dl
    - Løk|1 stk
    - Hvitløk|3 fedd
    - Ingefær|1 bit
    - Tomatpuré|2 ss
    - Garam masala|1.5 ss
    + Naan|4 stk
    + Koriander|1 potte
    + Raita|1 beger
    * Paprikapulver|2 ts
    * Spisskummen|1 ts
    * Chilipulver|0.5 ts
    * Olje|2 ss
    * Salt|
    > Skjær kyllingen i biter og vend den med yoghurt, halvparten av krydderet og salt. La den stå mens du gjør klar resten.
    > Kok risen etter pakken.
    > Stek kyllingen i olje på sterk varme til den har fått farge. Ta den ut.
    > Fres løk, hvitløk og ingefær mykt. Rør inn resten av krydderet og tomatpuréen, og stek i 1 minutt.
    > Tilsett hakkede tomater og matfløte, og la det småkoke i 10 minutter. Legg kyllingen i og la den trekke i 8 minutter, til den er helt gjennomkokt.
    > Server med ris, og gjerne naan, koriander og raita.
    #Med ferdigprodukt|25
    - Kyllingfilet|600 g|Kyllinglår uten bein,Strimlet kylling
    - Tikka masala saus|1 glass|Korma saus,Butter chicken saus
    - Ris|4 dl|Basmatiris,Fullkornsris
    + Løk|1 stk
    + Naan|4 stk
    + Koriander|1 potte
    * Olje|1 ss
    > Kok risen etter pakken.
    > Skjær kyllingen i biter og stek den i olje i 5–6 minutter, gjerne med løk.
    > Hell over sausen og la det småkoke i 10 minutter, til kyllingen er helt gjennomkokt. Server med ris, og gjerne naan.

    @helkylling|Ovnsbakt kylling med grønnsaker|🍗|Kylling
    #Hjemmelaget|85
    - Hel kylling|1 stk|Kyllinglår
    - Poteter|800 g|Søtpotet
    - Gulrot|4 stk
    - Rødløk|2 stk|Løk
    - Sitron|1 stk
    - Smør|50 g
    + Timian|1 potte|Rosmarin
    + Hvitløk|1 stk
    + Brun saus|1 pose
    * Olje|2 ss
    * Salt|
    * Pepper|
    > Sett ovnen på 200 grader. Tørk kyllingen og gni den inn med mykt smør, salt og pepper. Legg en halv sitron inni, og gjerne timian og hvitløk.
    > Del poteter, gulrot og løk i store biter, og vend dem med olje og salt i en langpanne.
    > Legg kyllingen oppå og stek i omtrent 70 minutter. Kyllingen er ferdig når kjernetemperaturen i låret er minst 75 grader og kraften er klar.
    > La kyllingen hvile i 10 minutter. Server gjerne med saus og en skvis sitron.
    #Med ferdigprodukt|30
    - Grillet kylling|1 stk
    - Båtpoteter|800 g|Pommes frites
    - Salat|1 pose|Coleslaw
    + Bearnaisesaus|1 pk|Aioli
    + Maiskolber|4 stk
    > Stek båtpotetene i ovnen etter tiden på pakken.
    > Varm den grillede kyllingen i ovnen de siste 10–15 minuttene om den er blitt kald. Den skal være rykende varm.
    > Server med salat, og gjerne saus og mais.

    @kyllingwok|Wok med kylling og nudler|🥢|Kylling
    #Hjemmelaget|25
    - Kyllingfilet|500 g|Strimlet kylling,Scampi,Tofu
    - Eggnudler|250 g|Risnudler,Ris
    - Paprika|1 stk
    - Brokkoli|1 stk|Sukkererter
    - Gulrot|2 stk
    - Vårløk|1 bunt|Løk
    - Hvitløk|2 fedd
    - Ingefær|1 bit
    - Soyasaus|4 ss
    + Søt chilisaus|3 ss
    + Peanøtter|50 g|Cashewnøtter
    + Lime|1 stk
    * Olje|2 ss
    * Maisenna|1 ts
    * Sukker|1 ts
    > Kok nudlene etter pakken og skyll dem i kaldt vann.
    > Rør sammen soyasaus, sukker, maisenna og 1 dl vann.
    > Skjær kylling og grønnsaker i strimler. Stek kyllingen i olje på sterk varme til den er helt gjennomstekt, 5–6 minutter. Ta den ut.
    > Stek gulrot, brokkoli og paprika i 3–4 minutter. Tilsett hvitløk, ingefær og vårløk i 1 minutt.
    > Ha i nudler, kylling og saus, og vend til sausen er blank. Topp gjerne med peanøtter, chilisaus og lime.
    #Med ferdigprodukt|20
    - Kyllingfilet|500 g|Strimlet kylling,Scampi
    - Wokgrønnsaker|600 g
    - Woksaus|1 glass|Teriyakisaus
    - Eggnudler|250 g|Ris
    + Cashewnøtter|50 g|Peanøtter
    * Olje|2 ss
    > Kok nudlene etter pakken.
    > Stek kyllingen i strimler i olje til den er helt gjennomstekt, 5–6 minutter.
    > Ha i wokgrønnsakene og stek i 4 minutter på sterk varme.
    > Hell over woksausen, vend inn nudlene og server gjerne med nøtter.

    @kyllinggrateng|Kylling i form med ris|🥘|Kylling
    #Hjemmelaget|50
    - Kyllingfilet|600 g|Kyllinglår uten bein
    - Ris|3 dl|Fullkornsris
    - Crème fraîche|3 dl|Matfløte
    - Purreløk|1 stk|Løk
    - Paprika|1 stk
    - Revet ost|100 g
    + Bacon|150 g
    + Sjampinjong|250 g
    + Mais|1 boks
    * Kyllingbuljong|1 terning
    * Karri|2 ts
    * Olje|1 ss
    * Salt|
    * Pepper|
    > Sett ovnen på 200 grader. Kok risen etter pakken.
    > Brun kyllingen i biter i olje sammen med karri, salt og pepper.
    > Fres purreløk og paprika, og gjerne bacon og sjampinjong, i samme panne.
    > Rør inn crème fraîche, 1 dl vann og buljong.
    > Ha risen i en ildfast form, og kylling og saus over. Strø på revet ost og stek i 20–25 minutter, til kyllingen er helt gjennomstekt.

    @kyllingsalat|Kyllingsalat|🥗|Kylling
    #Hjemmelaget|25
    - Kyllingfilet|400 g|Ferdigstekt kylling
    - Salat|1 stk|Ruccola,Salatmix
    - Agurk|1 stk
    - Cherrytomater|250 g
    - Mais|1 boks
    - Pasta|200 g|Couscous,Krutonger
    + Fetaost|150 g|Mozzarella
    + Avokado|1 stk
    + Rødløk|1 stk
    + Bacon|150 g
    + Dressing|1 flaske
    + Baguette|1 stk
    * Olje|2 ss
    * Salt|
    * Pepper|
    > Kok pastaen og skyll den kald.
    > Krydre kyllingen med salt og pepper og stek den i olje til den er helt gjennomstekt, 6–8 minutter på hver side. La den hvile og skjær den i skiver.
    > Skjær salat, agurk og cherrytomater, og bland med pasta og mais.
    > Legg kyllingen på toppen, og bruk gjerne fetaost, avokado og dressing.

    @chickennuggets|Kyllingnuggets|🍗|Kylling
    #Hjemmelaget|40
    - Kyllingfilet|600 g
    - Egg|2 stk
    - Hvetemel|1 dl
    - Cornflakes|4 dl|Griljermel,Panko
    - Poteter|800 g|Pommes frites
    + Agurk|1 stk
    + Gulrot|3 stk
    + Søt chilisaus|1 flaske
    * Paprikapulver|1 ts
    * Ketchup|
    * Olje|3 ss
    * Salt|
    > Sett ovnen på 220 grader. Skjær poteter i staver, vend dem med olje og salt, og stek dem i 30 minutter.
    > Del kyllingen i biter. Knus cornflakes og bland med paprikapulver og salt.
    > Vend kyllingbitene i hvetemel, så i sammenvispet egg, og til slutt i cornflakes.
    > Legg dem på bakepapir, drypp over olje og stek i 15–18 minutter, til de er helt gjennomstekt.
    > Server med ketchup og gjerne grønnsaksstaver.
    #Med ferdigprodukt|25
    - Kyllingnuggets|600 g|Vegetarnuggets
    - Pommes frites|700 g|Båtpoteter
    + Agurk|1 stk
    + Gulrot|3 stk
    + Søt chilisaus|1 flaske
    * Ketchup|
    > Stek pommes frites og nuggets i ovnen etter tiden på pakkene.
    > Server med ketchup og gjerne grønnsaksstaver.

    @fajitas|Kyllingfajitas|🌯|Kylling
    #Hjemmelaget|30
    - Kyllingfilet|500 g|Strimlet kylling,Biff
    - Tortillalefser|8 stk|Fullkornstortilla
    - Paprika|2 stk
    - Løk|1 stk|Rødløk
    - Rømme|3 dl|Crème fraîche,Gresk yoghurt
    - Lime|1 stk
    + Avokado|2 stk|Guacamole
    + Salsa|1 glass
    + Revet ost|100 g
    + Koriander|1 potte
    * Spisskummen|2 ts
    * Paprikapulver|2 ts
    * Chilipulver|0.5 ts
    * Olje|2 ss
    * Salt|1 ts
    > Skjær kylling, paprika og løk i strimler.
    > Stek kyllingen i olje med alt krydderet til den er helt gjennomstekt, 6–8 minutter. Ta den ut.
    > Stek paprika og løk på sterk varme i 4 minutter. Vend kyllingen inn igjen og press over limesaft.
    > Varm tortillalefsene og server med rømme og det du ellers vil ha.
    #Med ferdigprodukt|20
    - Kyllingfilet|500 g|Strimlet kylling
    - Fajitapakke|1 pk|Fajitakrydder
    - Paprika|2 stk
    - Løk|1 stk
    + Rømme|3 dl
    + Revet ost|100 g
    + Guacamole|1 pk|Avokado
    * Olje|1 ss
    > Stek kyllingen i strimler i olje til den er helt gjennomstekt. Tilsett paprika og løk og stek i 4 minutter.
    > Rør inn krydderet fra fajitapakken. Bruker du bare krydder, trenger du også tortillalefser.
    > Varm lefsene og fyll dem med det du vil ha.

    """
    static let fish = """
    @laksovn|Ovnsbakt laks|🐟|Fisk
    #Hjemmelaget|35
    - Laksefilet|600 g|Ørretfilet,Torskefilet
    - Poteter|800 g|Ris
    - Brokkoli|1 stk|Asparges,Sukkererter
    - Rømme|3 dl|Crème fraîche,Gresk yoghurt
    - Sitron|1 stk
    + Agurk|1 stk
    + Dill|1 potte|Gressløk
    * Smør|2 ss
    * Salt|
    * Pepper|
    > Kok potetene møre, omtrent 20 minutter. Sett ovnen på 180 grader.
    > Legg laksen i en smurt form og krydre med salt og pepper. Legg på smør og skiver av sitron.
    > Stek midt i ovnen i 12–15 minutter, til laksen så vidt deler seg i flak.
    > Kok brokkolien i 3 minutter.
    > Rør rømme med litt sitronsaft, og gjerne dill. Server med agurksalat om du vil.
    #Med ferdigprodukt|25
    - Laks i porsjoner|4 stk|Marinert laks
    - Ferdigkokte poteter|800 g|Ris
    - Frossen grønnsaksblanding|500 g|Brokkoli
    - Hollandaisesaus|1 pose|Hvit saus
    + Sitron|1 stk
    * Smør|
    * Melk|
    * Salt|
    > Tin laksen etter pakken. Legg den i en form, krydre med salt og stek på 180 grader i 12–15 minutter.
    > Varm potetene og kok grønnsakene.
    > Lag hollandaisesausen etter mengdene på posen.

    @fiskekaker|Fiskekaker med råkost|🐟|Fisk
    #Hjemmelaget|45
    - Hysefilet|600 g|Seifilet,Torskefilet
    - Poteter|800 g
    - Gulrot|5 stk
    - Melk|2 dl
    - Egg|1 stk
    - Potetmel|2 ss
    - Løk|0.5 stk
    + Gressløk|1 potte
    + Remulade|1 flaske
    + Eple|1 stk
    * Smør|2 ss
    * Salt|1.5 ts
    * Pepper|
    > Fisken må være kald. Kjør hyse og salt til en seig farse i en foodprosessor.
    > Ha i potetmel, egg og løk, og spe med kald melk. Krydre med pepper.
    > Kok potetene møre.
    > Form kaker med en våt skje og stek dem i smør på middels varme, 4 minutter på hver side.
    > Riv gulrøttene til råkost, gjerne med eple. Server med remulade om du vil.
    #Med ferdigprodukt|25
    - Fiskekaker|800 g|Fiskeburgere,Seikaker
    - Poteter|800 g|Potetmos pulver
    - Gulrot|4 stk
    - Hvit saus|1 pose|Brun saus
    + Remulade|1 flaske
    + Bacon|150 g
    * Smør|1 ss
    * Melk|
    * Salt|
    > Kok potetene møre, omtrent 20 minutter.
    > Stek fiskekakene i smør til de er varme og gyldne.
    > Lag sausen etter mengdene på posen, og riv gulrøttene til råkost.

    @fiskegrateng|Fiskegrateng|🥘|Fisk
    #Hjemmelaget|65
    - Torskefilet|500 g|Seifilet,Hysefilet
    - Makaroni|200 g
    - Smør|50 g
    - Hvetemel|5 ss
    - Melk|6 dl
    - Egg|3 stk
    - Griljermel|3 ss
    - Poteter|600 g
    + Gulrot|4 stk
    + Revet ost|100 g
    * Muskat|0.25 ts
    * Salt|1 ts
    * Pepper|
    > Kok makaronien. La torsken trekke i saltet vann i 5–6 minutter og del den i biter. Sett ovnen på 200 grader.
    > Smelt smør, rør inn hvetemel og spe med melk. Kok sausen i 5 minutter og smak til med salt, pepper og muskat.
    > Avkjøl sausen litt og rør inn eggeplommene. Vend inn makaroni og fisk.
    > Pisk eggehvitene stive og vend dem forsiktig inn. Ha alt i en smurt form og strø på griljermel, og gjerne ost.
    > Stek nederst i ovnen i 35–40 minutter. Server med kokte poteter og gjerne revet gulrot.
    #Med ferdigprodukt|55
    - Fiskegrateng|1 pk
    - Poteter|600 g
    - Gulrot|4 stk
    + Smeltet smør|50 g
    > Stek fiskegratengen i ovnen etter tiden på pakken.
    > Kok poteter og riv gulrøttene. Server gjerne med smeltet smør.

    @fiskepinner|Fiskepinner med potetmos|🐟|Fisk
    #Med ferdigprodukt|30
    - Fiskepinner|500 g|Panert fisk
    - Poteter|900 g|Potetmos pulver,Ferdigkokte poteter
    - Gulrot|4 stk|Erter
    + Remulade|1 flaske
    + Sitron|1 stk
    * Smør|2 ss
    * Melk|1.5 dl
    * Salt|
    > Kok potetene møre og mos dem med smør og varm melk. Smak til med salt.
    > Stek fiskepinnene i ovn eller panne etter tiden på pakken.
    > Kok eller riv gulrøttene. Server gjerne med remulade og sitron.

    @torskmedbacon|Torsk med bacon|🐟|Fisk
    #Hjemmelaget|40
    - Torskefilet|700 g|Seifilet,Hysefilet
    - Bacon|200 g
    - Poteter|800 g
    - Gulrot|4 stk
    - Smør|75 g
    + Erter|300 g|Ertestuing
    + Egg|2 stk
    + Persille|1 potte
    * Salt|
    * Pepper|
    > Kok poteter og gulrot møre. Hardkok gjerne egg.
    > Stek bacon i terninger sprøtt.
    > Krydre torsken med salt og pepper, legg den i en smurt form og stek på 180 grader i 12–15 minutter, til den deler seg i flak.
    > Smelt smøret, og rør gjerne inn hakket egg og persille.
    > Server torsken med bacon og smør over.

    @laksepasta|Laksepasta|🍝|Fisk
    #Hjemmelaget|25
    - Laksefilet|400 g|Røkelaks,Ørretfilet
    - Tagliatelle|400 g|Spaghetti,Penne
    - Crème fraîche|3 dl|Matfløte
    - Purreløk|1 stk
    - Sitron|0.5 stk
    + Spinat|100 g|Erter
    + Dill|1 potte
    * Smør|1 ss
    * Salt|
    * Pepper|
    > Kok tagliatellen i saltet vann. Ta vare på litt av vannet.
    > Fres purreløk i smør i 3 minutter. Legg i laks i terninger og stek i 3–4 minutter.
    > Rør forsiktig inn crème fraîche og sitronsaft, og gjerne spinat. La det bli varmt.
    > Vend inn pastaen og smak til med salt og pepper. Topp gjerne med dill.

    @fiskesuppe|Fiskesuppe|🍲|Supper
    #Hjemmelaget|40
    - Torskefilet|300 g|Seifilet
    - Laksefilet|300 g|Ørretfilet
    - Gulrot|3 stk
    - Poteter|400 g
    - Purreløk|1 stk
    - Matfløte|3 dl|Kremfløte
    - Fiskebuljong|2 terning
    - Smør|40 g
    - Hvetemel|3 ss
    + Reker|200 g
    + Gressløk|1 potte|Dill
    + Brød|1 stk|Baguette
    * Salt|
    * Pepper|
    > Smelt smør i en gryte og rør inn hvetemel. Spe med 1 liter vann og buljong under omrøring.
    > Ha i gulrot og poteter i små terninger og kok i 12 minutter. Tilsett purreløk og matfløte og kok i 3 minutter.
    > Legg torsk og laks i biter i suppen og la den trekke i 5 minutter. Suppen skal ikke koke nå.
    > Smak til med salt og pepper. Ha gjerne i reker og gressløk til slutt, og server med brød.
    #Med ferdigprodukt|25
    - Fiskesuppe|2 pose
    - Torskefilet|400 g|Laksefilet,Seifilet
    - Gulrot|2 stk
    + Purreløk|0.5 stk
    + Reker|200 g
    + Matfløte|1 dl
    + Brød|1 stk|Baguette
    * Melk|
    > Lag suppen etter mengdene på posen. Kok gulrot i små terninger i suppen i 8 minutter.
    > Legg torsken i biter i suppen og la den trekke i 5 minutter uten å koke.
    > Ha gjerne i fløte og reker til slutt, og server med brød.

    """
    static let soup = """
    @tomatsuppe|Tomatsuppe med egg og makaroni|🍅|Supper
    #Hjemmelaget|35
    - Hakkede tomater|2 boks
    - Løk|1 stk
    - Hvitløk|2 fedd
    - Gulrot|1 stk
    - Matfløte|1.5 dl|Crème fraîche,Kokosmelk
    - Egg|4 stk
    - Makaroni|200 g
    - Tomatpuré|2 ss
    + Basilikum|1 potte
    + Parmesan|40 g
    + Brød|1 stk|Baguette
    * Grønnsaksbuljong|1 terning
    * Olje|1 ss
    * Sukker|1 ts
    * Salt|
    * Pepper|
    > Fres hakket løk, hvitløk og gulrot i olje i 5 minutter. Rør inn tomatpuré.
    > Ha i hakkede tomater, 6 dl vann, buljong og sukker. La det småkoke i 15 minutter.
    > Kok makaroni for seg, og hardkok eggene i 9 minutter.
    > Kjør suppen glatt med stavmikser. Rør inn matfløte og smak til med salt og pepper.
    > Server med makaroni og egg, og gjerne basilikum og brød.
    #Med ferdigprodukt|15
    - Tomatsuppe|1 pose|Tomatsuppe på kartong
    - Egg|4 stk
    - Makaroni|200 g
    + Matfløte|1 dl|Melk
    + Brød|1 stk|Baguette
    > Lag tomatsuppen etter mengdene på posen.
    > Kok makaroni, og hardkok eggene i 9 minutter.
    > Ha gjerne en skvett fløte i suppen. Server med makaroni, egg og brød.

    @blomkalsuppe|Blomkålsuppe|🥣|Supper
    #Hjemmelaget|30
    - Blomkål|1 stk|Brokkoli
    - Poteter|200 g
    - Løk|1 stk
    - Matfløte|2 dl|Melk
    - Grønnsaksbuljong|2 terning
    + Bacon|150 g
    + Brød|1 stk|Baguette
    + Gressløk|1 potte
    * Smør|1 ss
    * Salt|
    * Pepper|
    > Fres løk i smør i 3 minutter. Ha i blomkål og poteter i biter, 1 liter vann og buljong.
    > Kok i 15 minutter, til alt er mørt.
    > Kjør suppen glatt med stavmikser og rør inn matfløte. Smak til med salt og pepper.
    > Topp gjerne med sprøstekt bacon og gressløk, og server med brød.
    #Med ferdigprodukt|15
    - Blomkålsuppe|1 pose
    + Blomkål|0.5 stk
    + Bacon|150 g
    + Brød|1 stk|Baguette
    * Melk|
    > Lag suppen etter mengdene på posen. Kok gjerne små blomkålbuketter i suppen de siste 5 minuttene.
    > Topp gjerne med sprøstekt bacon, og server med brød.

    @kjottsuppe|Kjøttsuppe|🍲|Supper
    #Hjemmelaget|120
    - Oksekjøtt i terninger|600 g|Grytekjøtt,Lammekjøtt
    - Gulrot|4 stk
    - Kålrot|0.5 stk
    - Poteter|500 g
    - Purreløk|1 stk
    - Oksebuljong|3 terning
    + Hodekål|0.25 stk
    + Persille|1 potte
    + Flatbrød|1 pk|Brød
    * Salt|
    * Pepperkorn|1 ts
    > Legg kjøttet i 2 liter kaldt vann og kok opp. Skum av.
    > Ha i buljong og pepperkorn, og la det småkoke i 75–90 minutter, til kjøttet er mørt.
    > Tilsett gulrot, kålrot og poteter i terninger, og gjerne kål. Kok i 15 minutter.
    > Ha i purreløk de siste 5 minuttene. Smak til med salt, og server gjerne med persille og flatbrød.
    #Med ferdigprodukt|25
    - Kjøttsuppe|2 pose|Kjøttsuppe på boks
    - Gulrot|2 stk
    + Pølser|4 stk|Kjøttboller
    + Poteter|300 g
    + Flatbrød|1 pk|Brød
    > Lag suppen etter mengdene på posen.
    > Kok gulrot, og gjerne poteter, i små terninger i suppen i 12 minutter.
    > Ha gjerne i pølser i skiver og varm dem gjennom. Server med flatbrød.

    @linsesuppe|Linsesuppe|🍲|Supper
    #Hjemmelaget|35
    - Røde linser|3 dl
    - Gulrot|3 stk
    - Løk|1 stk
    - Hvitløk|3 fedd
    - Hakkede tomater|1 boks
    - Kokosmelk|1 boks|Matfløte
    - Grønnsaksbuljong|2 terning
    + Lime|1 stk|Sitron
    + Koriander|1 potte
    + Naan|4 stk|Brød
    * Karri|1 ss
    * Spisskummen|1 ts
    * Olje|1 ss
    * Salt|
    > Fres løk, hvitløk og gulrot i olje i 5 minutter. Rør inn karri og spisskummen.
    > Skyll linsene og ha dem i sammen med hakkede tomater, 1 liter vann og buljong. Kok i 18–20 minutter.
    > Rør inn kokosmelk. Mos gjerne suppen litt, og smak til med salt og lime.
    > Server gjerne med koriander og naan.

    @meksikansk|Meksikansk kyllingsuppe|🌶️|Supper
    #Hjemmelaget|35
    - Kyllingfilet|400 g|Kjøttdeig,Ferdigstekt kylling
    - Hakkede tomater|2 boks
    - Mais|1 boks
    - Kidneybønner|1 boks|Svarte bønner
    - Paprika|1 stk
    - Løk|1 stk
    - Hvitløk|2 fedd
    - Kyllingbuljong|2 terning
    - Tacokrydder|1 pose
    + Rømme|2 dl
    + Nachochips|1 pose
    + Revet ost|100 g
    + Avokado|1 stk
    * Olje|1 ss
    * Salt|
    > Fres løk, hvitløk og paprika i olje. Rør inn tacokrydder.
    > Ha i hakkede tomater, 6 dl vann og buljong. Legg i kyllingen hel og la den småkoke i 15–18 minutter, til den er helt gjennomkokt.
    > Ta ut kyllingen og riv den i strimler. Ha den tilbake sammen med mais og skylte kidneybønner, og varm opp.
    > Smak til med salt, og server gjerne med rømme, nachochips, ost og avokado.
    #Med ferdigprodukt|20
    - Meksikansk suppe|2 pose|Meksikansk suppe på kartong
    - Ferdigstekt kylling|300 g|Kyllingfilet
    - Mais|1 boks
    + Rømme|2 dl
    + Nachochips|1 pose
    + Revet ost|100 g
    > Lag suppen etter mengdene på posen.
    > Ha i mais og kylling i biter, og varm det godt gjennom. Rå kylling må stekes helt gjennom først.
    > Server gjerne med rømme, nachochips og ost.

    @ertesuppe|Gul ertesuppe|🍲|Supper
    #Med ferdigprodukt|30
    - Gul ertesuppe|2 pose|Gul ertesuppe på boks
    - Kokt skinke|200 g|Bacon,Salt kjøtt
    - Gulrot|2 stk
    + Poteter|300 g
    + Flatbrød|1 pk|Pannekaker
    > Lag suppen etter mengdene på posen.
    > Kok gulrot, og gjerne poteter, i små terninger i suppen i 12 minutter.
    > Ha i skinke i terninger og varm opp. Server gjerne med flatbrød.

    """
    static let stew = """
    @chiliconcarne|Chili con carne|🌶️|Gryter
    #Hjemmelaget|50
    - Kjøttdeig|500 g|Karbonadedeig,Vegetardeig
    - Kidneybønner|2 boks|Svarte bønner
    - Hakkede tomater|2 boks
    - Paprika|1 stk
    - Løk|1 stk
    - Hvitløk|3 fedd
    - Chili|1 stk
    - Tomatpuré|2 ss
    - Ris|4 dl|Fullkornsris
    + Rømme|2 dl|Gresk yoghurt
    + Mørk sjokolade|20 g
    + Nachochips|1 pose
    * Spisskummen|2 ts
    * Paprikapulver|2 ts
    * Olje|1 ss
    * Salt|
    > Brun kjøttdeigen i olje til den er gjennomstekt. Ha i løk, paprika, hvitløk og chili og fres i 4 minutter.
    > Rør inn krydder og tomatpuré. Tilsett hakkede tomater og 1 dl vann.
    > La det småkoke i 25 minutter. Ha i skylte kidneybønner de siste 10 minuttene, og gjerne litt mørk sjokolade.
    > Kok risen. Smak til gryten med salt, og server gjerne med rømme og nachochips.
    #Med ferdigprodukt|25
    - Kjøttdeig|400 g|Karbonadedeig,Vegetardeig
    - Chili con carne gryte|1 pose
    - Kidneybønner|1 boks
    - Ris|4 dl|Fullkornsris
    + Paprika|1 stk
    + Rømme|2 dl
    * Olje|1 ss
    > Kok risen etter pakken.
    > Brun kjøttdeigen i olje til den er gjennomstekt, gjerne med paprika.
    > Ha i chiligryten fra posen og mengden vann som står på den. Tilsett skylte kidneybønner, og la det småkoke så lenge det står på posen.

    @lapskaus|Lapskaus|🥘|Gryter
    #Hjemmelaget|110
    - Oksekjøtt i terninger|500 g|Grytekjøtt,Svinekjøtt
    - Poteter|1000 g
    - Gulrot|4 stk
    - Kålrot|0.5 stk
    - Løk|1 stk|Purreløk
    - Oksebuljong|2 terning
    + Flatbrød|1 pk
    + Tyttebærsyltetøy|1 glass
    + Persille|1 potte
    * Smør|1 ss
    * Salt|
    * Pepper|
    > Brun kjøttet i smør i en stor gryte. Ha i løk, 1 liter vann og buljong.
    > La det småkoke under lokk i 60–75 minutter, til kjøttet er mørt.
    > Tilsett poteter, gulrot og kålrot i terninger og kok i 20–25 minutter, til noe av poteten koker ut og jevner gryten.
    > Smak til med salt og pepper. Server gjerne med flatbrød og tyttebærsyltetøy.
    #Med ferdigprodukt|20
    - Lapskaus på boks|2 boks|Frossen lapskaus
    + Flatbrød|1 pk
    + Tyttebærsyltetøy|1 glass
    > Varm lapskausen forsiktig under omrøring til den er rykende varm.
    > Server gjerne med flatbrød og tyttebærsyltetøy.

    @biffstroganoff|Biff stroganoff|🥘|Gryter
    #Hjemmelaget|35
    - Strimlet biff|600 g|Svinefilet,Kyllingfilet
    - Sjampinjong|250 g
    - Løk|1 stk
    - Crème fraîche|3 dl|Rømme,Matfløte
    - Tomatpuré|2 ss
    - Oksebuljong|1 terning
    - Ris|4 dl|Poteter,Potetmos pulver
    + Sylteagurk|1 glass
    + Persille|1 potte
    * Sennep|1 ts
    * Paprikapulver|1 ts
    * Smør|2 ss
    * Salt|
    * Pepper|
    > Kok risen etter pakken.
    > Brun biffstrimlene raskt i smør på sterk varme, litt om gangen. Ta dem ut.
    > Stek løk og sjampinjong i samme panne. Rør inn tomatpuré, sennep og paprikapulver.
    > Ha i 2 dl vann, buljong og crème fraîche, og kok i 5 minutter. Vend inn kjøttet og varm det gjennom.
    > Smak til med salt og pepper. Server gjerne med sylteagurk.
    #Med ferdigprodukt|25
    - Strimlet biff|500 g|Svinefilet,Kyllingfilet,Kjøttdeig
    - Stroganoff gryte|1 pose
    - Ris|4 dl|Poteter
    + Sjampinjong|250 g
    + Crème fraîche|1 dl
    * Smør|1 ss
    * Melk|
    > Kok risen etter pakken.
    > Brun biffstrimlene i smør, gjerne med sjampinjong.
    > Ha i stroganoffgryten fra posen og væsken som står på den. La det småkoke så lenge det står på posen.

    @karigryte|Kylling i karri|🍛|Gryter
    #Hjemmelaget|35
    - Kyllingfilet|600 g|Kyllinglår uten bein
    - Kokosmelk|1 boks|Matfløte
    - Ris|4 dl|Fullkornsris
    - Løk|1 stk
    - Eple|1 stk
    - Gulrot|2 stk
    - Hvitløk|2 fedd
    + Ananas|1 boks
    + Peanøtter|50 g
    * Karri|2 ss
    * Kyllingbuljong|1 terning
    * Olje|1 ss
    * Salt|
    > Kok risen etter pakken.
    > Stek kyllingen i biter i olje til den har fått farge. Tilsett løk, hvitløk, gulrot og eple i terninger.
    > Rør inn karri og la det frese i 1 minutt.
    > Hell i kokosmelk, 1 dl vann og buljong. Småkok i 12 minutter, til kyllingen er helt gjennomkokt.
    > Smak til med salt, og server gjerne med ananas og peanøtter.
    #Med ferdigprodukt|25
    - Kyllingfilet|600 g|Strimlet kylling
    - Karrisaus|1 pose|Karrisaus glass
    - Ris|4 dl|Fullkornsris
    + Paprika|1 stk
    + Ananas|1 boks
    * Olje|1 ss
    * Melk|
    > Kok risen etter pakken.
    > Stek kyllingen i biter i olje i 5–6 minutter, gjerne med paprika.
    > Lag karrisausen etter mengdene på posen, hell den over og småkok i 10 minutter, til kyllingen er helt gjennomkokt.

    @thaicurry|Rød thaicurry|🍛|Gryter
    #Hjemmelaget|30
    - Kyllingfilet|500 g|Scampi,Tofu,Strimlet biff
    - Rød currypaste|3 ss|Grønn currypaste
    - Kokosmelk|2 boks
    - Paprika|1 stk
    - Brokkoli|1 stk|Sukkererter
    - Ris|4 dl|Jasminris,Risnudler
    - Lime|1 stk
    + Koriander|1 potte|Basilikum
    + Peanøtter|50 g
    + Chili|1 stk
    * Fiskesaus|2 ss
    * Sukker|1 ss
    * Olje|1 ss
    > Kok risen etter pakken.
    > Fres currypasten i olje i 1 minutt. Rør inn halvparten av kokosmelken.
    > Ha i kyllingen i strimler og la den småkoke i 6 minutter. Hell i resten av kokosmelken.
    > Tilsett paprika og brokkoli og kok i 4–5 minutter, til kyllingen er helt gjennomkokt.
    > Smak til med fiskesaus, sukker og limesaft. Server gjerne med koriander og peanøtter.

    @grytemedsvin|Svinegryte med sopp|🥘|Gryter
    #Hjemmelaget|40
    - Svinefilet|600 g|Svinekjøtt i strimler,Kyllingfilet
    - Sjampinjong|250 g
    - Løk|1 stk
    - Matfløte|3 dl|Crème fraîche
    - Poteter|800 g|Ris
    - Oksebuljong|1 terning
    + Bacon|150 g
    + Timian|1 potte
    * Smør|2 ss
    * Salt|
    * Pepper|
    > Kok potetene møre, omtrent 20 minutter.
    > Skjær svinefileten i skiver, krydre med salt og pepper og brun dem i smør. Ta dem ut.
    > Stek løk og sjampinjong, og gjerne bacon, i samme panne.
    > Hell i matfløte, 1 dl vann og buljong, og kok i 5 minutter. Legg kjøttet i og la det trekke i 5 minutter, til det er gjennomstekt.
    #Med ferdigprodukt|30
    - Svinekjøtt i strimler|500 g|Kyllingfilet
    - Soppgryte|1 pose|Jegergryte
    - Ris|4 dl|Poteter
    + Sjampinjong|250 g
    * Smør|1 ss
    * Melk|
    > Kok risen etter pakken.
    > Brun kjøttet i smør til det er gjennomstekt, gjerne med sjampinjong.
    > Ha i soppgryten fra posen og væsken som står på den, og la det småkoke så lenge det står.

    @finnbiff|Finnbiff|🦌|Gryter
    #Hjemmelaget|40
    - Reinskav|500 g|Elgskav,Lammeskav
    - Sjampinjong|250 g|Kantarell
    - Løk|1 stk
    - Rømme|3 dl|Matfløte
    - Poteter|800 g|Potetmos pulver
    - Brunost|30 g
    + Tyttebærsyltetøy|1 glass
    + Bacon|150 g
    + Brokkoli|1 stk
    * Einebær|5 stk
    * Smør|2 ss
    * Salt|
    * Pepper|
    > Kok potetene møre, eller lag dem til mos.
    > Brun reinskavet i smør, litt om gangen, og ta det ut. Stek sjampinjong og løk, og gjerne bacon.
    > Ha kjøttet tilbake, hell i 3 dl vann og knuste einebær, og småkok i 15 minutter.
    > Rør inn rømme og brunost. Smak til med salt og pepper, og server gjerne med tyttebærsyltetøy.

    """
    static let taco = """
    @taco|Taco|🌮|Taco og pizza
    #Hjemmelaget|30
    - Kjøttdeig|500 g|Karbonadedeig,Kyllingdeig,Vegetardeig
    - Tortillalefser|8 stk|Tacoskjell,Fullkornstortilla
    - Salat|1 stk|Hjertesalat
    - Tomat|2 stk|Cherrytomater
    - Agurk|1 stk
    - Mais|1 boks
    - Rømme|3 dl|Crème fraîche
    - Revet ost|200 g
    - Salsa|1 glass|Tacosaus
    + Paprika|1 stk
    + Avokado|2 stk|Guacamole
    + Rødløk|1 stk
    + Jalapeño|1 glass
    + Ananas|1 boks
    + Nachochips|1 pose
    * Spisskummen|2 ts
    * Paprikapulver|2 ts
    * Chilipulver|0.5 ts
    * Hvitløkspulver|1 ts
    * Olje|1 ss
    * Salt|1 ts
    > Brun kjøttdeigen i olje til den er gjennomstekt.
    > Rør inn alt krydderet, salt og 1,5 dl vann. La det småkoke til det meste av vannet er borte, omtrent 5 minutter.
    > Kutt salat, tomat, agurk og det du ellers vil ha.
    > Varm tortillalefsene, og sett alt på bordet med mais, rømme, ost og salsa.
    #Med ferdigprodukt|25
    - Kjøttdeig|500 g|Karbonadedeig,Kyllingdeig,Vegetardeig
    - Tacokrydder|1 pose
    - Tortillalefser|8 stk|Tacoskjell,Fullkornstortilla
    - Tacosaus|1 glass|Salsa
    - Salat|1 stk|Hjertesalat
    - Agurk|1 stk
    - Mais|1 boks
    - Rømme|3 dl|Crème fraîche
    - Revet ost|200 g
    + Tomat|2 stk
    + Paprika|1 stk
    + Guacamole|1 pk|Avokado
    + Jalapeño|1 glass
    + Ananas|1 boks
    + Nachochips|1 pose
    * Olje|1 ss
    > Brun kjøttdeigen i olje til den er gjennomstekt. Tilsett tacokrydder og vann etter posen, og la det koke inn.
    > Kutt grønnsakene og varm tortillalefsene.
    > Sett alt på bordet med mais, rømme, revet ost og tacosaus.

    @pizza|Hjemmelaget pizza|🍕|Taco og pizza
    #Hjemmelaget|75
    - Hvetemel|500 g|Tipo 00 mel
    - Tørrgjær|1 pose|Fersk gjær
    - Hakkede tomater|1 boks|Pizzasaus
    - Revet ost|250 g|Mozzarella
    - Kjøttdeig|300 g|Skinke,Pepperoni,Kylling
    - Løk|1 stk
    + Paprika|1 stk
    + Sjampinjong|150 g
    + Oliven|0.5 glass
    + Ananas|1 boks
    + Ruccola|1 pose
    * Olje|3 ss
    * Oregano|2 ts
    * Salt|1.5 ts
    * Sukker|1 ts
    > Bland hvetemel, tørrgjær og salt. Ha i 3 dl lunkent vann og 2 ss olje, og elt deigen i 8 minutter. La den heve i 45 minutter.
    > Kok hakkede tomater med oregano, sukker og litt salt i 10 minutter.
    > Brun kjøttdeigen til den er gjennomstekt. Sett ovnen på 250 grader.
    > Kjevle deigen ut på et stekebrett. Smør på tomatsausen og fordel kjøttdeig, løk, ost og det du ellers vil ha.
    > Stek midt i ovnen i 10–13 minutter, til bunnen er sprø og osten gyllen.
    #Med ferdigprodukt|25
    - Pizzabunn|1 pk|Pizzadeig
    - Pizzasaus|1 boks
    - Revet ost|250 g|Mozzarella
    - Skinke|150 g|Pepperoni,Kjøttdeig,Kylling
    + Paprika|1 stk
    + Løk|1 stk
    + Sjampinjong|150 g
    + Ananas|1 boks
    + Ruccola|1 pose
    > Sett ovnen på temperaturen som står på pizzabunnen.
    > Smør på pizzasaus og fordel skinke, ost og det du ellers vil ha. Kjøttdeig og rå kylling må være gjennomstekt først.
    > Stek etter tiden på pakken, til osten er gyllen.

    @frossenpizza|Frossenpizza|🍕|Taco og pizza
    #Med ferdigprodukt|20
    - Frossenpizza|2 stk
    + Revet ost|100 g
    + Paprika|1 stk
    + Salat|1 pose
    + Hvitløksdressing|1 flaske|Rømmedressing
    > Varm ovnen til temperaturen på pakken. Ta pizzaen ut av fryseren, og legg gjerne på ekstra ost og paprika.
    > Stek etter tiden på pakken, og server gjerne med salat og dressing.

    @nachos|Nachos i ovn|🧀|Taco og pizza
    #Hjemmelaget|30
    - Nachochips|2 pose
    - Kjøttdeig|400 g|Kyllingfilet,Vegetardeig
    - Tacokrydder|1 pose
    - Revet ost|250 g|Cheddar
    - Salsa|1 glass
    - Rømme|2 dl
    + Kidneybønner|1 boks|Svarte bønner
    + Mais|1 boks
    + Jalapeño|1 glass
    + Guacamole|1 pk|Avokado
    * Olje|1 ss
    > Sett ovnen på 200 grader. Brun kjøttdeigen i olje til den er gjennomstekt, og tilsett tacokrydder og vann etter posen.
    > Legg nachochips, kjøtt, ost og gjerne bønner og mais lagvis på et stekebrett.
    > Stek i 8–10 minutter, til osten er smeltet. Server med salsa og rømme.

    @burrito|Burrito i form|🌯|Taco og pizza
    #Hjemmelaget|45
    - Kjøttdeig|400 g|Kyllingfilet,Vegetardeig
    - Tortillalefser|8 stk|Fullkornstortilla
    - Ris|2 dl|Fullkornsris
    - Svarte bønner|1 boks|Kidneybønner
    - Mais|1 boks
    - Salsa|1 glass|Tacosaus
    - Revet ost|200 g
    - Tacokrydder|1 pose
    + Rømme|2 dl
    + Salat|1 stk
    + Avokado|1 stk
    * Olje|1 ss
    > Kok risen etter pakken. Sett ovnen på 200 grader.
    > Brun kjøttdeigen i olje til den er gjennomstekt. Tilsett tacokrydder og vann etter posen.
    > Bland kjøtt, ris, skylte bønner, mais og halvparten av salsaen.
    > Fyll tortillalefsene, rull dem sammen og legg dem tett i en form. Ha over resten av salsaen og osten.
    > Stek i 15 minutter. Server gjerne med rømme og salat.

    """
    static let sweet = """
    @pannekaker|Pannekaker|🥞|Pannekaker og grøt
    #Hjemmelaget|40
    - Egg|4 stk
    - Melk|8 dl|Laktosefri melk,Havredrikk
    - Hvetemel|4 dl|Siktet spelt,Glutenfritt mel
    - Smør|50 g
    + Blåbærsyltetøy|1 glass|Jordbærsyltetøy
    + Bacon|150 g
    + Banan|2 stk
    + Blåbær|125 g
    * Sukker|1 ss
    * Salt|0.5 ts
    > Visp hvetemel, salt og halvparten av melken til en glatt røre. Ha i resten av melken og egg.
    > La røren svelle i 20–30 minutter.
    > Smelt smøret i stekepannen og rør det inn i røren.
    > Stek tynne pannekaker på middels varme, omtrent 1 minutt på hver side.
    > Server med sukker, og gjerne syltetøy, bacon eller bær.
    #Med ferdigprodukt|25
    - Pannekakemiks|1 pose|Ferdige pannekaker
    - Melk|7 dl|Laktosefri melk
    + Egg|2 stk
    + Blåbærsyltetøy|1 glass|Jordbærsyltetøy
    + Bacon|150 g
    * Smør|2 ss
    > Visp pannekakemiksen med melk etter mengdene på posen. Noen mikser skal også ha egg, så sjekk posen.
    > Stek tynne pannekaker i smør på middels varme.
    > Server gjerne med syltetøy eller bacon.

    @risgrot|Risgrøt|🍚|Pannekaker og grøt
    #Hjemmelaget|55
    - Grøtris|3 dl
    - Melk|15 dl|Laktosefri melk,Havredrikk
    + Rosiner|50 g
    + Spekeskinke|150 g
    + Saft|1 flaske
    * Smør|2 ss
    * Sukker|
    * Kanel|
    * Salt|1 ts
    > Kok risen i 6 dl vann under lokk i 10 minutter, til vannet nesten er borte.
    > Hell i melken, kok opp under omrøring, og la grøten trekke på svak varme i 35–40 minutter. Rør ofte, så den ikke svir seg.
    > Smak til med salt. Server med smør, sukker og kanel.
    #Med ferdigprodukt|10
    - Ferdig risgrøt|2 pk|Risgrøt pose
    + Saft|1 flaske
    + Spekeskinke|150 g
    * Smør|2 ss
    * Sukker|
    * Kanel|
    > Varm risgrøten etter pakken. Spe med litt melk om den er tykk.
    > Server med smør, sukker og kanel.

    @havregrot|Havregrøt|🥣|Pannekaker og grøt
    #Hjemmelaget|10
    - Havregryn|4 dl
    - Melk|5 dl|Havredrikk,Laktosefri melk
    + Banan|2 stk
    + Blåbær|125 g|Eple
    + Mandler|50 g|Valnøtter
    * Sukker||Honning
    * Kanel|
    * Salt|0.5 ts
    > Kok opp havregryn, melk og 5 dl vann under omrøring.
    > La grøten småkoke i 4–5 minutter. Smak til med salt.
    > Topp med sukker og kanel, og gjerne banan, bær eller nøtter.

    @rommegrot|Rømmegrøt|🥣|Pannekaker og grøt
    #Hjemmelaget|35
    - Seterrømme|5 dl
    - Hvetemel|2 dl
    - Melk|7 dl
    + Spekeskinke|200 g|Fenalår
    + Flatbrød|1 pk
    + Saft|1 flaske
    * Sukker|
    * Kanel|
    * Salt|0.5 ts
    > La seterrømmen koke under lokk i 10 minutter. Bruk rømme med minst 35 % fett.
    > Sikt inn en tredel av hvetemelet og rør på svak varme til smøret skiller seg ut. Øs det av.
    > Rør inn resten av melet og spe med kokende melk. La grøten småkoke i 10 minutter.
    > Smak til med salt. Server med smøret, sukker og kanel, og gjerne spekemat.
    #Med ferdigprodukt|15
    - Rømmegrøt pose|2 pose|Ferdig rømmegrøt
    - Melk|10 dl
    + Spekeskinke|200 g|Fenalår
    + Flatbrød|1 pk
    * Smør|3 ss
    * Sukker|
    * Kanel|
    > Lag grøten med melk etter mengdene på posen.
    > Server med smør, sukker og kanel, og gjerne spekemat og flatbrød.

    @vafler|Vafler|🧇|Pannekaker og grøt
    #Hjemmelaget|40
    - Egg|4 stk
    - Melk|6 dl|Kulturmelk,Laktosefri melk
    - Hvetemel|6 dl|Glutenfritt mel
    - Smør|125 g
    + Jordbærsyltetøy|1 glass
    + Rømme|3 dl
    + Brunost|1 stk
    * Sukker|1 dl
    * Bakepulver|1 ts
    * Kardemomme|1 ts
    * Salt|
    > Visp egg og sukker lett. Rør inn hvetemel, bakepulver, kardemomme og salt vekselvis med melken.
    > Smelt smøret og rør det inn. La røren svelle i 20 minutter.
    > Stek vaflene gylne i vaffeljern. Server gjerne med syltetøy og rømme eller brunost.
    #Med ferdigprodukt|20
    - Vaffelmiks|1 pose
    + Jordbærsyltetøy|1 glass
    + Rømme|3 dl
    + Brunost|1 stk
    * Smør|50 g
    > Rør ut vaffelmiksen med vann eller melk etter mengdene på posen, og rør gjerne inn smeltet smør.
    > Stek vaflene gylne, og server gjerne med syltetøy og rømme.

    """
    static let veggie = """
    @vegetarcurry|Kikertgryte med kokos|🌱|Vegetar
    #Hjemmelaget|30
    - Kikerter|2 boks
    - Kokosmelk|1 boks
    - Hakkede tomater|1 boks
    - Spinat|200 g
    - Løk|1 stk
    - Hvitløk|3 fedd
    - Ingefær|1 bit
    - Ris|4 dl|Fullkornsris
    + Naan|4 stk
    + Koriander|1 potte
    + Lime|1 stk
    * Karri|1 ss
    * Spisskummen|1 ts
    * Olje|1 ss
    * Salt|
    > Kok risen etter pakken.
    > Fres løk, hvitløk og ingefær i olje i 4 minutter. Rør inn karri og spisskummen.
    > Ha i hakkede tomater, kokosmelk og skylte kikerter, og småkok i 15 minutter.
    > Vend inn spinaten til den faller sammen. Smak til med salt, og server gjerne med naan og lime.

    @omelett|Omelett med ost og grønnsaker|🍳|Vegetar
    #Hjemmelaget|20
    - Egg|8 stk
    - Revet ost|100 g|Fetaost
    - Paprika|1 stk
    - Løk|1 stk|Vårløk
    + Skinke|150 g|Bacon
    + Sjampinjong|150 g
    + Tomat|2 stk
    + Brød|1 stk
    * Melk|1 dl
    * Smør|1 ss
    * Salt|
    * Pepper|
    > Stek løk og paprika i smør i 4 minutter. Ta gjerne med skinke og sjampinjong.
    > Visp sammen egg, melk, salt og pepper, og hell det over.
    > Stek på svak varme til omeletten nesten har satt seg. Strø på osten og legg på lokk i 2 minutter.
    > Server gjerne med tomat og brød.

    @vegetarburger|Bønneburger|🍔|Vegetar
    #Hjemmelaget|35
    - Svarte bønner|2 boks|Kidneybønner
    - Hamburgerbrød|4 stk
    - Løk|1 stk
    - Egg|1 stk
    - Havregryn|1.5 dl|Griljermel
    - Salat|1 stk
    - Tomat|2 stk
    + Cheddar|4 skive
    + Avokado|1 stk
    + Hamburgerdressing|1 flaske
    + Søtpotet|800 g|Pommes frites
    * Spisskummen|1 ts
    * Paprikapulver|1 ts
    * Olje|3 ss
    * Salt|1 ts
    > Skyll bønnene og la dem renne godt av. Mos dem grovt med en gaffel.
    > Bland inn finhakket løk, egg, havregryn, krydder og salt. La det hvile i 10 minutter.
    > Form 4 burgere og stek dem i olje på middels varme, 4–5 minutter på hver side.
    > Server i varme hamburgerbrød med salat og tomat, og gjerne ovnsbakt søtpotet.
    #Med ferdigprodukt|20
    - Vegetarburgere|4 stk
    - Hamburgerbrød|4 stk
    - Salat|1 stk
    - Tomat|2 stk
    + Cheddar|4 skive
    + Hamburgerdressing|1 flaske
    + Pommes frites|700 g|Båtpoteter
    * Olje|1 ss
    > Stek vegetarburgerne i olje etter tiden på pakken.
    > Varm hamburgerbrødene og fyll med salat, tomat og det du ellers vil ha.

    @soppriosotto|Risotto med sopp|🍄|Vegetar
    #Hjemmelaget|40
    - Risottoris|3.5 dl
    - Sjampinjong|400 g|Aromasopp,Kantarell
    - Løk|1 stk
    - Hvitløk|2 fedd
    - Parmesan|80 g
    - Grønnsaksbuljong|2 terning|Kyllingbuljong
    - Smør|50 g
    + Hvitvin|1 dl
    + Persille|1 potte
    + Bacon|150 g
    * Olje|1 ss
    * Salt|
    * Pepper|
    > Kok opp 1,2 liter vann med buljong og hold det varmt.
    > Stek sjampinjongen gyllen i halvparten av smøret. Ta den ut.
    > Fres løk og hvitløk i olje. Ha i risen og rør i 1 minutt. Hell gjerne i hvitvin og la den koke inn.
    > Spe med varm buljong, en øse om gangen, og rør til risen er kremet, men fast i midten. Det tar 18–20 minutter.
    > Rør inn resten av smøret, parmesan og sopp. Smak til med salt og pepper.
    #Med ferdigprodukt|25
    - Risotto pose|2 pose
    - Sjampinjong|250 g
    - Parmesan|50 g
    * Smør|1 ss
    > Lag risottoen etter mengdene på posen.
    > Stek sjampinjongen gyllen i smør og vend den inn sammen med parmesan.

    @gronnsaksform|Ovnsbakte grønnsaker med fetaost|🥕|Vegetar
    #Hjemmelaget|45
    - Søtpotet|500 g|Poteter
    - Brokkoli|1 stk|Blomkål
    - Paprika|2 stk
    - Rødløk|2 stk
    - Kikerter|1 boks
    - Fetaost|200 g|Halloumi
    + Hummus|1 beger
    + Ruccola|1 pose
    + Couscous|3 dl
    * Olje|4 ss
    * Oregano|1 ts
    * Salt|
    * Pepper|
    > Sett ovnen på 220 grader. Skjær grønnsakene i biter og skyll kikertene.
    > Vend alt utenom brokkolien med olje, oregano, salt og pepper på et stekebrett. Stek i 20 minutter.
    > Ha på brokkoli og smuldret fetaost og stek i 12–15 minutter til.
    > Server gjerne med hummus, ruccola og couscous.

    """
    static let classic = """
    @farikal|Fårikål|🐑|Norsk tradisjon
    #Hjemmelaget|165
    - Fårikålkjøtt|1500 g|Lammekjøtt
    - Hodekål|1500 g
    - Poteter|1000 g
    + Flatbrød|1 pk
    + Tyttebærsyltetøy|1 glass
    * Pepperkorn|4 ts
    * Salt|2 ts
    > Del kålen i båter. Legg fårikålkjøtt og kål lagvis i en stor gryte, med fettsiden ned i bunnen.
    > Strø salt og hel pepper mellom lagene. Hell på 3 dl vann.
    > Kok opp og la det trekke på svak varme under lokk i omtrent 2,5 time, til kjøttet løsner fra beinet.
    > Server rykende varmt med kokte poteter, og gjerne flatbrød.

    @ribbe|Ribbe|🍖|Norsk tradisjon
    #Hjemmelaget|240
    - Ribbe|2000 g
    - Poteter|1000 g
    - Surkål|1 pk|Rødkål
    - Medisterkaker|400 g
    - Julepølser|4 stk
    - Brun saus|1 pose
    + Tyttebærsyltetøy|1 glass
    + Svisker|1 pose
    * Salt|4 ts
    * Pepper|2 ts
    > Rut opp svoren og gni ribben inn med salt og pepper. La den ligge i kjøleskapet i 1–3 døgn.
    > Sett ovnen på 230 grader. Legg ribben med svoren opp, over en omvendt tallerken i en langpanne, og hell i 2 dl vann. Dekk med folie og stek i 45 minutter.
    > Ta av folien, skru ned til 160 grader og stek i 1,5–2 timer.
    > Er ikke svoren sprø, skrur du opp til 240 grader eller bruker grill de siste minuttene. Følg med hele tiden.
    > La ribben hvile i 20 minutter. Stek medisterkaker og julepølser, og kok potetene. Varm surkålen og lag sausen etter posen, gjerne med kraft fra langpannen.

    @pinnekjott|Pinnekjøtt|🐑|Norsk tradisjon
    #Hjemmelaget|210
    - Pinnekjøtt|1600 g
    - Kålrot|1200 g
    - Poteter|1000 g
    - Smør|50 g
    - Matfløte|1 dl|Kremfløte
    + Gulrot|2 stk
    + Vossakorv|4 stk
    * Muskat|
    * Salt|
    * Pepper|
    > Legg pinnekjøttet i rikelig med kaldt vann i omtrent 30 timer. Skift vann underveis. Dette må du starte med dagen før.
    > Legg bjørkepinner eller en rist i bunnen av en gryte, hell på vann opp til risten, og legg kjøttet oppå.
    > Damp under tett lokk på svak varme i 2,5–3 timer. Etterfyll vann, så det ikke koker tørt.
    > Kok kålrot, og gjerne gulrot, mør i usaltet vann. Mos med smør og matfløte, og smak til med salt, pepper og muskat.
    > Kok potetene og server med kraften fra gryten.

    @raspeballer|Raspeballer|🥔|Norsk tradisjon
    #Hjemmelaget|90
    - Poteter|1500 g
    - Byggmel|3 dl
    - Salt kjøtt|600 g|Salt lammekjøtt
    - Kålrot|0.5 stk
    - Bacon|200 g
    + Pølser|4 stk|Vossakorv
    + Gulrot|4 stk
    + Smør|50 g
    * Hvetemel|1 dl
    * Salt|1 ts
    > Kok det salte kjøttet i usaltet vann til det er mørt, omtrent 60 minutter. Ta vare på kraften.
    > Kok en tredel av potetene og mos dem. Riv resten rå og press ut det meste av vannet.
    > Bland potetene med byggmel, hvetemel og salt, og form baller på størrelse med en neve.
    > La ballene trekke i kraften i 40–45 minutter. Den skal bare så vidt småkoke.
    > Kok kålrot mør og stek baconet sprøtt. Server med fettet fra baconet.
    #Med ferdigprodukt|45
    - Ferdige raspeballer|8 stk|Raspeballmiks
    - Salt kjøtt|500 g|Pølser
    - Kålrot|0.5 stk
    - Bacon|200 g
    + Gulrot|4 stk
    > Kok kjøttet etter pakken, og kok kålrot mør.
    > Varm raspeballene i vann som så vidt småkoker, etter tiden på pakken.
    > Stek baconet sprøtt og server med fettet over.

    @plukkfisk|Plukkfisk|🐟|Norsk tradisjon
    #Hjemmelaget|40
    - Torskefilet|600 g|Klippfisk utvannet,Seifilet
    - Poteter|800 g
    - Melk|4 dl
    - Smør|50 g
    - Hvetemel|3 ss
    - Løk|1 stk|Purreløk
    + Bacon|150 g
    + Gressløk|1 potte
    + Flatbrød|1 pk
    * Salt|
    * Pepper|
    > Kok potetene møre. La torsken trekke i saltet vann i 6–8 minutter og del den i biter.
    > Fres løk i smør, rør inn hvetemel og spe med melk. Kok sausen i 5 minutter.
    > Mos potetene grovt og vend dem inn sammen med fisken. Smak til med salt og pepper.
    > Topp gjerne med sprøstekt bacon og gressløk.
    #Med ferdigprodukt|20
    - Ferdig plukkfisk|800 g
    + Bacon|150 g
    + Gressløk|1 potte
    + Flatbrød|1 pk
    > Varm plukkfisken forsiktig under omrøring til den er rykende varm.
    > Topp gjerne med sprøstekt bacon og gressløk.

    @elggryte|Viltgryte|🫎|Norsk tradisjon
    #Hjemmelaget|150
    - Viltkjøtt i terninger|800 g|Elgkjøtt,Grytekjøtt
    - Bacon|150 g
    - Sjampinjong|250 g|Kantarell
    - Gulrot|3 stk
    - Løk|2 stk
    - Viltbuljong|2 terning|Oksebuljong
    - Rømme|2 dl|Matfløte
    - Poteter|1000 g|Potetmos pulver
    + Tyttebærsyltetøy|1 glass
    + Rødvin|2 dl
    * Einebær|8 stk
    * Hvetemel|2 ss
    * Smør|2 ss
    * Salt|
    * Pepper|
    > Brun kjøttet i smør, litt om gangen. Stek bacon, løk og sjampinjong i samme gryte.
    > Strø over hvetemel og rør. Hell i 7 dl vann, buljong og knuste einebær, og gjerne rødvin.
    > La det småkoke under lokk i 1,5–2 timer, til kjøttet er mørt. Ha i gulrot de siste 20 minuttene.
    > Kok potetene. Rør rømme i gryten og smak til med salt og pepper. Server gjerne med tyttebærsyltetøy.

    """
    static let light = """
    @caesarsalat|Cæsarsalat|🥗|Salat og lett
    #Hjemmelaget|30
    - Kyllingfilet|500 g|Ferdigstekt kylling,Scampi
    - Romanosalat|2 stk|Salat
    - Parmesan|60 g
    - Brød|4 skive|Krutonger
    - Majones|1 dl
    - Sitron|0.5 stk
    - Hvitløk|1 fedd
    + Bacon|150 g
    + Ansjos|1 boks
    + Cherrytomater|250 g
    * Sennep|1 ts
    * Olje|3 ss
    * Salt|
    * Pepper|
    > Sett ovnen på 200 grader. Vend brødet i terninger med olje og salt, og stek det i 8–10 minutter til det er sprøtt.
    > Krydre kyllingen og stek den til den er helt gjennomstekt, 6–8 minutter på hver side. La den hvile.
    > Rør sammen majones, sitronsaft, revet hvitløk, sennep og halvparten av parmesanen, og gjerne finhakket ansjos.
    > Vend salaten i dressingen. Topp med kylling, krutonger og parmesan.
    #Med ferdigprodukt|15
    - Ferdigstekt kylling|400 g
    - Romanosalat|2 stk|Salat
    - Cæsardressing|1 flaske
    - Krutonger|1 pose
    - Parmesan|40 g
    + Bacon|150 g
    + Cherrytomater|250 g
    > Skjær salaten grovt og vend den i cæsardressingen.
    > Topp med kylling, krutonger og parmesan, og gjerne sprøstekt bacon.

    @wraps|Wraps med kylling|🌯|Salat og lett
    #Hjemmelaget|25
    - Tortillalefser|8 stk|Fullkornstortilla
    - Kyllingfilet|400 g|Ferdigstekt kylling,Skinke,Falafel
    - Salat|1 stk|Spinat
    - Agurk|1 stk
    - Paprika|1 stk
    - Crème fraîche|2 dl|Kremost,Hummus
    + Avokado|1 stk
    + Søt chilisaus|3 ss
    + Fetaost|100 g|Revet ost
    * Olje|1 ss
    * Paprikapulver|1 ts
    * Salt|
    > Skjær kyllingen i strimler, krydre med paprikapulver og salt, og stek den i olje til den er helt gjennomstekt.
    > Skjær salat, agurk og paprika i strimler.
    > Smør crème fraîche på tortillalefsene, fyll med kylling og grønnsaker, og rull dem stramt sammen.

    @pokebowl|Poke bowl med laks|🍣|Salat og lett
    #Hjemmelaget|35
    - Laksefilet|500 g|Scampi,Ferdigstekt kylling,Tofu
    - Sushiris|4 dl|Ris
    - Agurk|1 stk
    - Avokado|2 stk
    - Gulrot|2 stk
    - Edamamebønner|200 g|Sukkererter
    - Soyasaus|4 ss
    - Lime|1 stk
    + Mango|1 stk
    + Vårløk|1 bunt
    + Chilimajones|1 flaske
    + Sesamfrø|2 ss
    * Eddik|2 ss
    * Sukker|1 ss
    > Kok risen etter pakken. Vend inn eddik og sukker, og la den bli lunken.
    > Skal laksen spises rå, må du kjøpe laks som er merket for det. Ellers steker du den i terninger i 3–4 minutter.
    > Vend laksen i soyasaus og limesaft.
    > Kok edamamebønnene, og skjær agurk, avokado og gulrot.
    > Fordel risen i boller og legg alt oppå. Topp gjerne med mango, vårløk og chilimajones.

    @ostesmorbrod|Varme toast|🥪|Salat og lett
    #Hjemmelaget|15
    - Toastbrød|8 skive|Brød
    - Gulost|8 skive|Cheddar
    - Skinke|8 skive|Salami,Tomat
    + Ananas|1 boks
    + Tomat|1 stk
    + Salat|1 pose
    * Smør|2 ss
    * Ketchup|
    > Legg ost og skinke på halvparten av brødskivene, og gjerne ananas eller tomat. Legg resten av skivene oppå.
    > Smør utsiden med smør og stek i toastjern eller panne til osten er smeltet.
    > Server med ketchup og gjerne salat.

    @bakepotet|Bakt potet med fyll|🥔|Salat og lett
    #Hjemmelaget|70
    - Bakepoteter|4 stk|Søtpotet
    - Bacon|200 g|Skinke,Ferdigstekt kylling
    - Revet ost|150 g
    - Rømme|3 dl|Crème fraîche
    - Mais|1 boks
    + Vårløk|1 bunt|Gressløk
    + Salat|1 pose
    * Smør|2 ss
    * Salt|
    * Pepper|
    > Sett ovnen på 200 grader. Prikk bakepotetene med en gaffel og stek dem i 60 minutter, til de er myke.
    > Stek baconet sprøtt.
    > Skjær et kryss i potetene, klem dem opp, og ha i smør, salt og pepper.
    > Fyll med ost, bacon, mais og rømme, og gjerne vårløk.

    @bagetter|Fylte bagetter i ovn|🥖|Salat og lett
    #Hjemmelaget|25
    - Baguette|4 stk|Halvstekte baguetter
    - Skinke|200 g|Ferdigstekt kylling,Kjøttdeig
    - Revet ost|150 g
    - Crème fraîche|2 dl|Kremost
    - Paprika|1 stk
    + Purreløk|0.5 stk
    + Mais|1 boks
    + Salat|1 pose
    * Salt|
    * Pepper|
    > Sett ovnen på 200 grader. Del baguettene på langs.
    > Bland skinke, paprika i terninger, crème fraîche og halvparten av osten. Krydre med salt og pepper. Kjøttdeig må være gjennomstekt først.
    > Fordel fyllet på baguettene, strø over resten av osten og stek i 10–12 minutter.
    """
}
