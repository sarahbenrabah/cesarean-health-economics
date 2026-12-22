/*====================================================================
  PROJET UNIVERSITAIRE - ECONOMIE DE LA SANTE
  Universite Paris 1 Pantheon-Sorbonne | M1 Econometrie et Statistiques

  SUJET : A etat de sante comparable, la probabilite d'une cesarienne
          depend-elle du calendrier et du mode de couverture ?

  DONNEES : NCHS - Natality Public Use File 2025
            Fichier texte a largeur fixe, LRECL = 1330
  SOURCE  : https://www.cdc.gov/nchs/data_access/vitalstatsonline.htm

  STRUCTURE
    0. Configuration
    1. Importation des donnees
    2. Description avant nettoyage
    3. Nettoyage, recodage et traitement des valeurs manquantes
    4. Echantillon a faible risque et tableau d'attrition
    5. Statistiques descriptives et graphiques
    6. Regressions logistiques : modeles 1 a 4
    7. Analyses complementaires et robustesse

  REPRODUCTION
    - Telecharger les donnees officielles du NCHS.
    - Adapter les deux chemins dans la section 0.
    - Executer le programme dans SAS avec SAS/STAT.
    - Ne pas publier les donnees brutes ni les tables SAS generees.

  Les analyses portent sur des associations et non des effets causaux.
====================================================================*/

/*====================================================================
  0. CONFIGURATION
  Adapter les deux chemins a l'environnement local.
====================================================================*/
%let dossier_projet = C:\chemin\vers\projet;
%let fichier_nchs   = C:\chemin\vers\cesariennes.txt;

libname proj "&dossier_projet";
options fmtsearch=(proj work);

/*====================================================================
  1. IMPORTATION
====================================================================*/
data proj.Brut;
    infile "&fichier_nchs" lrecl=1330 truncover;
    input
        /* Variable expliquee */
        @408 cesarienne 1.       /* DMETH_REC : 1 = voie basse, 2 = cesarienne, 9 = inconnu */
        @403 essai_travail $1.   /* ME_TRIAL : Y/N, X = voie basse, U = inconnu */

        /* Couverture et calendrier */
        @435 payeur 1.           /* PAY : 1 = Medicaid, 2 = privee, 3 = direct, 4-8 = autres, 9 = inconnu */
        @23 jour 1.             /* DOB_WK : 1 = dimanche ... 7 = samedi */

        /* Caracteristiques de la mere */
        @75 age 2.              /* MAGER : age */
        @124 educ 1.            /* MEDUC : 1-8, 9 = inconnu */
        @107 origine 1.         /* MRACE6 : 1 = blanche ... 6 = plusieurs */
        @115 hispanique 1.      /* MHISP_R : 0 = non, 1-5 = hispanique, 9 = inconnu */
        @120 marie 1.           /* DMAR : 1 = mariee, 2 = non, 9 = inconnu */

        /* Caracteristiques medicales */
        @287 imc_classe 1.      /* BMI_R : 1-6, 9 = inconnu */
        @313 diabete_avant $1.  /* RF_PDIAB : Y/N/U */
        @314 diabete_gest $1.   /* RF_GDIAB : Y/N/U */
        @315 hta_avant $1.      /* RF_PHYPE : Y/N/U */
        @316 hta_gest $1.       /* RF_GHYPE : Y/N/U */
        @331 cesar_ant $1.      /* RF_CESAR : Y/N/U */
        @325 infertilite $1.    /* RF_INFTR : Y/N/U */
        @269 tabac $1.          /* CIG_REC : Y/N/U */

        /* Criteres de faible risque */
        @50 hopital 1.          /* BFACIL3 : 1 = hopital, 2 = hors hopital, 3 = inconnu */
        @179 rang_vivant 1.     /* LBO_REC : 1 = premier enfant, 9 = inconnu */
        @454 grossesse_multiple 1. /* DPLURAL : 1 = simple, 2-4 = multiple */
        @499 semaines 2.        /* OEGest_Comb : semaines, 99 = inconnu */
        @401 presentation 1.    /* ME_PRES : 1 = tete en bas, 2 = siege, 3 = autre, 9 = inconnu */

        /* Description seulement */
        @238 nb_visites 2.      /* PREVIS : 99 = inconnu */
    ;
run;

/* Verification : 3 619 990 naissances attendues selon le guide. */
title "Import : nombre de naissances lues";
proc sql;
    select count(*) as nb_lignes format=comma12. from proj.Brut;
quit;

/*====================================================================
  2. DESCRIPTION AVANT NETTOYAGE
====================================================================*/
title "Avant nettoyage : variables categorielles";
proc freq data=proj.Brut;
    tables cesarienne essai_travail payeur jour educ origine hispanique marie
           imc_classe diabete_avant diabete_gest hta_avant hta_gest cesar_ant
           infertilite tabac hopital rang_vivant grossesse_multiple presentation
           / missing nocum;
run;

title "Avant nettoyage : variables numeriques";
proc means data=proj.Brut n nmiss min mean max maxdec=1;
    var age semaines nb_visites;
run;
title;

/*====================================================================
  3. NETTOYAGE
  Regle des 5 % :
    - Moins de 5 % de manquants : suppression des observations.
    - A partir de 5 % : conservation dans la modalite 99.
  Les valeurs manquantes de cesarienne et age sont toujours exclues.
  Hors regle : essai_travail, travail_commence, semaines, nb_visites.
====================================================================*/

/* 3.1 Formats */
proc format library=proj;
    value f_voie 0='Voie basse' 1='Césarienne';
    value f_nonoui 0='Non' 1='Oui' 99='Non renseigné';
    value f_payeur 1='Assurance privée' 2='Medicaid' 3='Paiement direct'
                   4='Autre' 99='Non renseigné';
    value f_jour 1='Lundi' 2='Mardi' 3='Mercredi' 4='Jeudi'
                 5='Vendredi' 6='Samedi' 7='Dimanche';
    value f_we 0='Semaine' 1='Week-end';
    value f_educ 1='Inférieur au bac' 2='Bac ou équivalent'
                 3='Supérieur sans diplôme' 4='Licence ou équivalent'
                 5='Master ou plus' 99='Non renseigné';
    value f_origine 1='Blanche' 2='Noire' 3='Asiatique'
                    4='Hispanique' 5='Autres origines' 99='Non renseigné';
    value f_marie 0='Non mariée' 1='Mariée' 99='Non renseigné';
    value f_imc 1='Insuffisant (<18,5)' 2='Normal (18,5-24,9)'
                3='Surpoids (25-29,9)' 4='Obésité I (30-34,9)'
                5='Obésité II (35-39,9)' 6='Obésité III (>=40)'
                99='Non renseigné';
    value f_rang 1='Premier enfant' 2='Deuxième enfant'
                 3='Troisième ou plus' 99='Non renseigné';
    value f_sem 36='36 sem. ou moins' 37='37 sem.' 38='38 sem.'
                39='39 sem.' 40='40 sem.' 41='41 sem. et plus'
                99='Non renseigné';
    value f_pres 1='Tête en bas' 2='Siège'
                 3='Autre présentation' 99='Non renseigné';
    value $f_essai 'Y'='Oui' 'N'='Non'
                   'X'='Sans objet (voie basse)' 'U'='Non renseigné';
run;

/* 3.2 Recodage : les codes inconnus deviennent manquants. */
data proj.Recode;
    set proj.Brut(rename=(
        diabete_avant=diabete_avant_c diabete_gest=diabete_gest_c
        hta_avant=hta_avant_c hta_gest=hta_gest_c cesar_ant=cesar_ant_c
        infertilite=infertilite_c tabac=tabac_c));

    /* Variable expliquee */
    if cesarienne = 2 then cesarienne = 1;
    else if cesarienne = 1 then cesarienne = 0;
    else cesarienne = .;

    /* Travail commence : X (voie basse), Y (cesarienne apres essai), N (sans essai). */
    if essai_travail in ('X','Y') then travail_commence = 1;
    else if essai_travail = 'N' then travail_commence = 0;

    /* Assurance privee = categorie de reference (1). */
    if payeur = 2 then payeur = 1;
    else if payeur = 1 then payeur = 2;
    else if payeur = 3 then payeur = 3;
    else if payeur in (4,5,6,8) then payeur = 4;
    else payeur = .;

    /* Week-end construit avant le recodage du jour. */
    if jour in (1,7) then weekend = 1;
    else if jour in (2,3,4,5,6) then weekend = 0;
    if 1 <= jour and jour <= 7 then jour = mod(jour + 5, 7) + 1;
    else jour = .;

    /* Caracteristiques de la mere */
    age2 = age**2;
    if educ in (1,2) then educ = 1;
    else if educ = 3 then educ = 2;
    else if educ = 4 then educ = 3;
    else if educ in (5,6) then educ = 4;
    else if educ in (7,8) then educ = 5;
    else educ = .;

    if hispanique = 9 then origine = .;
    else if hispanique in (1,2,3,4,5) then origine = 4;
    else if origine = 1 then origine = 1;
    else if origine = 2 then origine = 2;
    else if origine = 4 then origine = 3;
    else if origine in (3,5,6) then origine = 5;
    else origine = .;

    if marie = 2 then marie = 0;
    else if marie ne 1 then marie = .;

    /* Caracteristiques medicales */
    if imc_classe = 9 then imc_classe = .;
    if diabete_avant_c = 'Y' then diabete_avant = 1;
    else if diabete_avant_c = 'N' then diabete_avant = 0;
    if diabete_gest_c = 'Y' then diabete_gest = 1;
    else if diabete_gest_c = 'N' then diabete_gest = 0;
    if hta_avant_c = 'Y' then hta_avant = 1;
    else if hta_avant_c = 'N' then hta_avant = 0;
    if hta_gest_c = 'Y' then hta_gest = 1;
    else if hta_gest_c = 'N' then hta_gest = 0;
    if cesar_ant_c = 'Y' then cesar_ant = 1;
    else if cesar_ant_c = 'N' then cesar_ant = 0;
    if infertilite_c = 'Y' then infertilite = 1;
    else if infertilite_c = 'N' then infertilite = 0;
    if tabac_c = 'Y' then tabac = 1;
    else if tabac_c = 'N' then tabac = 0;

    /* Variables de selection */
    if hopital = 2 then hopital = 0;
    else if hopital ne 1 then hopital = .;
    if rang_vivant = 9 then rang_vivant = .;
    else if rang_vivant ne . then rang_vivant = min(rang_vivant, 3);
    if grossesse_multiple = 1 then grossesse_multiple = 0;
    else if grossesse_multiple in (2,3,4) then grossesse_multiple = 1;
    else grossesse_multiple = .;
    if semaines = 99 then semaines = .;
    if semaines ne . then sem_classe = min(max(semaines, 36), 41);
    if presentation = 9 then presentation = .;
    if nb_visites = 99 then nb_visites = .;

    drop hispanique diabete_avant_c diabete_gest_c hta_avant_c hta_gest_c
         cesar_ant_c infertilite_c tabac_c;

    label cesarienne='Césarienne' travail_commence='Travail commencé'
          payeur='Source de paiement (réf. : privée)' jour='Jour de naissance'
          weekend='Naissance le week-end' age='Âge de la mère' age2='Âge au carré'
          educ='Éducation de la mère' origine='Origine de la mère' marie='Statut marital'
          imc_classe='IMC (classes)' diabete_avant='Diabète avant la grossesse'
          diabete_gest='Diabète gestationnel' hta_avant='Hypertension avant la grossesse'
          hta_gest='Hypertension gestationnelle' cesar_ant='Césarienne antérieure'
          infertilite="Traitement d'infertilité" tabac='Tabac pendant la grossesse'
          hopital="Naissance à l'hôpital" rang_vivant='Rang de naissance (classes)'
          grossesse_multiple='Grossesse multiple' semaines='Semaines de grossesse'
          sem_classe='Semaines de grossesse (classes)' presentation='Présentation du bébé'
          essai_travail='Essai de travail' nb_visites='Visites prénatales';

    format cesarienne f_voie. payeur f_payeur. jour f_jour. weekend f_we.
           educ f_educ. origine f_origine. marie f_marie. imc_classe f_imc.
           diabete_avant diabete_gest hta_avant hta_gest cesar_ant infertilite tabac
           travail_commence grossesse_multiple hopital f_nonoui.
           rang_vivant f_rang. sem_classe f_sem. presentation f_pres.
           essai_travail $f_essai.;
run;

/* Verification des recodages */
title "Contrôle des recodages";
proc freq data=proj.Recode;
    tables essai_travail*travail_commence jour*weekend
           / missing norow nocol nopercent;
run;

/* 3.3 Taux de valeurs manquantes pour la regle des 5 %. */
proc sql;
    create table taux as
    select 100*sum(missing(payeur))/count(*) as p_payeur,
           100*sum(missing(educ))/count(*) as p_educ,
           100*sum(missing(origine))/count(*) as p_origine,
           100*sum(missing(marie))/count(*) as p_marie,
           100*sum(missing(imc_classe))/count(*) as p_imc_classe,
           100*sum(missing(diabete_avant))/count(*) as p_diabete_avant,
           100*sum(missing(diabete_gest))/count(*) as p_diabete_gest,
           100*sum(missing(hta_avant))/count(*) as p_hta_avant,
           100*sum(missing(hta_gest))/count(*) as p_hta_gest,
           100*sum(missing(cesar_ant))/count(*) as p_cesar_ant,
           100*sum(missing(infertilite))/count(*) as p_infertilite,
           100*sum(missing(tabac))/count(*) as p_tabac,
           100*sum(missing(rang_vivant))/count(*) as p_rang_vivant,
           100*sum(missing(grossesse_multiple))/count(*) as p_grossesse_multiple,
           100*sum(missing(sem_classe))/count(*) as p_sem_classe,
           100*sum(missing(presentation))/count(*) as p_presentation,
           100*sum(missing(jour))/count(*) as p_jour,
           100*sum(missing(hopital))/count(*) as p_hopital
    from proj.Recode;
quit;

title "Pourcentage de manquants par variable (seuil : 5 %)";
proc print data=taux noobs;
    format _numeric_ 7.3;
run;

/* 3.4 Regle des 5 % */
data proj.Propre;
    if _n_ = 1 then set taux;
    set proj.Recode;
    if missing(cesarienne) or missing(age) then delete;

    if missing(payeur) then do; if p_payeur < 5 then delete; else payeur = 99; end;
    if missing(educ) then do; if p_educ < 5 then delete; else educ = 99; end;
    if missing(origine) then do; if p_origine < 5 then delete; else origine = 99; end;
    if missing(marie) then do; if p_marie < 5 then delete; else marie = 99; end;
    if missing(imc_classe) then do; if p_imc_classe < 5 then delete; else imc_classe = 99; end;
    if missing(diabete_avant) then do; if p_diabete_avant < 5 then delete; else diabete_avant = 99; end;
    if missing(diabete_gest) then do; if p_diabete_gest < 5 then delete; else diabete_gest = 99; end;
    if missing(hta_avant) then do; if p_hta_avant < 5 then delete; else hta_avant = 99; end;
    if missing(hta_gest) then do; if p_hta_gest < 5 then delete; else hta_gest = 99; end;
    if missing(cesar_ant) then do; if p_cesar_ant < 5 then delete; else cesar_ant = 99; end;
    if missing(infertilite) then do; if p_infertilite < 5 then delete; else infertilite = 99; end;
    if missing(tabac) then do; if p_tabac < 5 then delete; else tabac = 99; end;
    if missing(rang_vivant) then do; if p_rang_vivant < 5 then delete; else rang_vivant = 99; end;
    if missing(grossesse_multiple) then do; if p_grossesse_multiple < 5 then delete; else grossesse_multiple = 99; end;
    if missing(sem_classe) then do; if p_sem_classe < 5 then delete; else sem_classe = 99; end;
    if missing(presentation) then do; if p_presentation < 5 then delete; else presentation = 99; end;
    if missing(hopital) then do; if p_hopital < 5 then delete; else hopital = 99; end;
    if missing(jour) then do;
        if p_jour < 5 then delete;
        else do; jour = 99; weekend = 99; end;
    end;
    drop p_:;
run;

/* 3.5 Effectifs avant et apres nettoyage */
title "Naissances avant et après nettoyage";
proc sql;
    select (select count(*) from proj.Recode) as avant format=comma12.,
           (select count(*) from proj.Propre) as apres format=comma12.
    from proj.Recode(obs=1);
quit;

/* 3.6 Description apres nettoyage */
title "Après nettoyage : variables catégorielles";
proc freq data=proj.Propre;
    tables cesarienne travail_commence payeur jour weekend educ origine marie
           imc_classe diabete_avant diabete_gest hta_avant hta_gest cesar_ant
           infertilite tabac hopital rang_vivant grossesse_multiple sem_classe
           presentation / missing nocum;
run;

title "Après nettoyage : variables numériques";
proc means data=proj.Propre n nmiss mean std min median max maxdec=1;
    var age semaines nb_visites;
run;
title;

/*====================================================================
  4. ECHANTILLON A FAIBLE RISQUE ET ATTRITION
  Criteres : hopital, premier enfant, grossesse unique,
             au moins 37 semaines, presentation cephalique.
====================================================================*/
data proj.EchantillonFaibleRisque;
    set proj.Propre;
    if hopital = 1 and rang_vivant = 1 and grossesse_multiple = 0
       and semaines >= 37 and presentation = 1;
run;
proc contents data=proj.EchantillonFaibleRisque; run;

title "Tableau d'attrition";
proc sql;
    select 'Naissances importées' as etape length=45, count(*) as n format=comma12.
      from proj.Brut
    union all
    select 'Après nettoyage (règle des 5 %)', count(*) from proj.Propre
    union all
    select '+ naissance à l''hôpital', count(*) from proj.Propre where hopital=1
    union all
    select '+ premier enfant', count(*) from proj.Propre
      where hopital=1 and rang_vivant=1
    union all
    select '+ grossesse simple', count(*) from proj.Propre
      where hopital=1 and rang_vivant=1 and grossesse_multiple=0
    union all
    select '+ à terme (37 sem. ou plus)', count(*) from proj.Propre
      where hopital=1 and rang_vivant=1 and grossesse_multiple=0 and semaines>=37
    union all
    select '+ tête en bas = échantillon final', count(*) from proj.Propre
      where hopital=1 and rang_vivant=1 and grossesse_multiple=0
        and semaines>=37 and presentation=1;
quit;
title;

/* Effectif couvert par les deux principales assurances. */
title "Échantillon final : assurance privée ou Medicaid";
proc sql;
    select count(*) as n format=comma12.
    from proj.EchantillonFaibleRisque
    where payeur in (1,2);
quit;
title;

/* Verifications de l'echantillon */
title "Taux global de césariennes (référence NCHS : environ 26,8 %)";
proc freq data=proj.EchantillonFaibleRisque;
    tables cesarienne / nocum;
run;

title "Césarienne antérieure dans l'échantillon final";
proc freq data=proj.EchantillonFaibleRisque;
    tables cesar_ant / missing;
run;

title "Modalités non renseignées dans l'échantillon final";
proc sql;
    select sum(payeur=99) as payeur_99,
           sum(educ=99) as educ_99,
           sum(origine=99) as origine_99,
           sum(marie=99) as marie_99,
           sum(imc_classe=99) as imc_99,
           sum(diabete_avant=99) as diab_avant_99,
           sum(diabete_gest=99) as diab_gest_99,
           sum(hta_avant=99) as hta_avant_99,
           sum(hta_gest=99) as hta_gest_99,
           sum(infertilite=99) as infert_99,
           sum(tabac=99) as tabac_99,
           sum(weekend=99) as weekend_99,
           sum(sem_classe=99) as sem_99
    from proj.EchantillonFaibleRisque;
quit;

title "Tabagisme dans le fichier brut (Y/N/U)";
proc freq data=proj.Brut;
    tables tabac / missing;
run;
title;

/*====================================================================
  5. ANALYSE DESCRIPTIVE
====================================================================*/

/* Taux de cesariennes selon le calendrier et la couverture */
proc means data=proj.EchantillonFaibleRisque mean n maxdec=3;
    class weekend;
    var cesarienne;
run;
proc means data=proj.EchantillonFaibleRisque mean n maxdec=3;
    class payeur;
    var cesarienne;
run;
proc means data=proj.EchantillonFaibleRisque mean n maxdec=3;
    class jour;
    var cesarienne;
run;

/* Tableau 1 : description de l'echantillon */
title "Échantillon à faible risque : variables catégorielles";
proc freq data=proj.EchantillonFaibleRisque;
    tables cesarienne travail_commence payeur jour weekend
           educ origine marie imc_classe diabete_avant diabete_gest
           hta_avant hta_gest cesar_ant infertilite tabac / missing nocum;
run;

title "Échantillon à faible risque : variables numériques";
proc means data=proj.EchantillonFaibleRisque n nmiss mean std min median max maxdec=1;
    var age semaines nb_visites;
run;
title;

title "Durée de grossesse par classe";
proc freq data=proj.EchantillonFaibleRisque;
    tables sem_classe / missing nocum;
run;
title;

/* Tableau 2 : repartition par jour et mode d'accouchement */
title "Tableau 2 - Répartition des naissances par jour selon le mode d'accouchement";
proc freq data=proj.EchantillonFaibleRisque;
    tables jour*cesarienne / norow nopercent;
    format jour f_jour. cesarienne f_voie.;
run;
title;

/* Graphique 1 : taux par jour */
title "Graphique 1 : Taux de césarienne selon le jour de naissance";
proc sgplot data=proj.EchantillonFaibleRisque;
    format cesarienne percent8.1;
    vbar jour / response=cesarienne stat=mean datalabel;
    xaxis label="Jour (1=Lundi ... 7=Dimanche)";
    yaxis label="Taux de césarienne" grid;
run;
title;

/* Graphique 2 : semaine / week-end */
title "Graphique 2 : Taux de césarienne selon le week-end";
proc sgplot data=proj.EchantillonFaibleRisque;
    format cesarienne percent8.1;
    vbar weekend / response=cesarienne stat=mean datalabel;
    xaxis label="Jour de naissance (0=Semaine, 1=Week-end)";
    yaxis label="Taux de césarienne" grid;
run;
title;

/* Graphique 3 : source de paiement */
title "Graphique 3 : Taux de césarienne par source de paiement";
proc sgplot data=proj.EchantillonFaibleRisque;
    format cesarienne percent8.1;
    format payeur f_payeur.;
    vbar payeur / response=cesarienne stat=mean datalabel;
    xaxis label="Type de payeur";
    yaxis label="Taux de césarienne" grid;
run;
title;

/* Graphique 4 : jour et couverture (illustration descriptive) */
title "Graphique 4 : Taux de césarienne par jour et source de paiement";
proc sgplot data=proj.EchantillonFaibleRisque(where=(payeur in (1,2)));
    format cesarienne percent8.1;
    vline jour / response=cesarienne stat=mean group=payeur
                 markers markerattrs=(symbol=circlefilled size=8)
                 lineattrs=(thickness=2);
    xaxis label="Jour de naissance" discreteorder=unformatted;
    yaxis label="Taux de césarienne" grid;
    keylegend / title="Source de paiement";
run;
title;

/*====================================================================
  6. REGRESSIONS LOGISTIQUES
    Modele 1 : calendrier + assurance
    Modele 2 : + controles medicaux
    Modele 3 : + controles sociodemographiques
    Modele 4 : modele 3, travail commence seulement
====================================================================*/

/* Modele 1 */
ods output OddsRatios=or_m1;
title "Modèle 1 - Week-end et source de paiement";
proc logistic data=proj.EchantillonFaibleRisque;
    class payeur(ref='Assurance privée') / param=ref;
    model cesarienne(event='Césarienne') = weekend payeur;
run;
title;

/* Modele 2 */
ods output OddsRatios=or_m2;
title "Modèle 2 - Ajout des contrôles médicaux";
proc logistic data=proj.EchantillonFaibleRisque;
    class payeur(ref='Assurance privée')
          imc_classe(ref='Normal (18,5-24,9)')
          sem_classe(ref='39 sem.') / param=ref;
    model cesarienne(event='Césarienne') = weekend payeur age age2
          imc_classe sem_classe diabete_avant diabete_gest
          hta_avant hta_gest cesar_ant infertilite tabac;
run;
title;

/* Modele 3 */
ods output OddsRatios=or_m3;
title "Modèle 3 - Contrôles médicaux et sociodémographiques";
proc logistic data=proj.EchantillonFaibleRisque;
    class payeur(ref='Assurance privée')
          imc_classe(ref='Normal (18,5-24,9)')
          sem_classe(ref='39 sem.')
          educ(ref='Bac ou équivalent')
          origine(ref='Blanche')
          marie(ref='Mariée') / param=ref;
    model cesarienne(event='Césarienne') = weekend payeur age age2
          imc_classe sem_classe diabete_avant diabete_gest
          hta_avant hta_gest cesar_ant infertilite tabac
          educ origine marie;
run;
title;

/* Modele 4 : analyse complementaire, travail commence */
ods output OddsRatios=or_m4;
title "Modèle 4 - Modèle 3 avec travail commencé";
proc logistic data=proj.EchantillonFaibleRisque(where=(travail_commence=1));
    class payeur(ref='Assurance privée')
          imc_classe(ref='Normal (18,5-24,9)')
          sem_classe(ref='39 sem.')
          educ(ref='Bac ou équivalent')
          origine(ref='Blanche')
          marie(ref='Mariée') / param=ref;
    model cesarienne(event='Césarienne') = weekend payeur age age2
          imc_classe sem_classe diabete_avant diabete_gest
          hta_avant hta_gest cesar_ant infertilite tabac
          educ origine marie;
run;
title;

/*====================================================================
  7. ANALYSES COMPLEMENTAIRES ET ROBUSTESSE
====================================================================*/

/* 7.1 Comparaison des odds ratios des quatre modeles */
data proj.comparatif_or;
    length modele $10 Effect $100;
    set or_m1(in=a) or_m2(in=b) or_m3(in=c) or_m4(in=d);
    if a then modele = 'Modele 1';
    else if b then modele = 'Modele 2';
    else if c then modele = 'Modele 3';
    else if d then modele = 'Modele 4';
run;

title "Odds ratios du week-end et de la couverture : quatre modèles";
proc print data=proj.comparatif_or noobs;
    where index(Effect,'weekend') > 0 or index(Effect,'payeur') > 0;
    var modele Effect OddsRatioEst LowerCL UpperCL;
    format OddsRatioEst LowerCL UpperCL 8.3;
run;
title;

/* 7.2 Probabilites predites du modele 3 dans les groupes observes */
title "Modèle 3 : sauvegarde des probabilités prédites";
proc logistic data=proj.EchantillonFaibleRisque;
    class payeur(ref='Assurance privée')
          imc_classe(ref='Normal (18,5-24,9)')
          sem_classe(ref='39 sem.')
          educ(ref='Bac ou équivalent')
          origine(ref='Blanche')
          marie(ref='Mariée') / param=ref;
    model cesarienne(event='Césarienne') = weekend payeur age age2
          imc_classe sem_classe diabete_avant diabete_gest
          hta_avant hta_gest cesar_ant infertilite tabac
          educ origine marie;
    output out=proj.pred_m3 predicted=proba_m3;
run;
title;

title "Probabilité prédite selon la couverture et la période";
proc means data=proj.pred_m3 mean n maxdec=4;
    class payeur weekend;
    var proba_m3;
run;
title;

title "Probabilité prédite par jour et source de paiement (modèle 3)";
proc sgplot data=proj.pred_m3(where=(payeur in (1,2)));
    format proba_m3 percent8.1;
    vline jour / response=proba_m3 stat=mean group=payeur
                 markers markerattrs=(symbol=circlefilled size=8)
                 lineattrs=(thickness=2);
    xaxis label="Jour de naissance" discreteorder=unformatted;
    yaxis label="Probabilité prédite de césarienne" grid;
    keylegend / title="Source de paiement";
run;
title;

/* 7.3 Interaction week-end x assurance (annexe) */
title "Modèle 3 avec interaction week-end x assurance";
proc logistic data=proj.EchantillonFaibleRisque(where=(payeur in (1,2)));
    class payeur(ref='Assurance privée')
          imc_classe(ref='Normal (18,5-24,9)')
          sem_classe(ref='39 sem.')
          educ(ref='Bac ou équivalent')
          origine(ref='Blanche')
          marie(ref='Mariée') / param=ref;
    model cesarienne(event='Césarienne') = weekend payeur weekend*payeur
          age age2 imc_classe sem_classe diabete_avant diabete_gest
          hta_avant hta_gest cesar_ant infertilite tabac
          educ origine marie;
run;
title;

/* 7.4 Sensibilite : modele 3 sans statut marital */
title "Modèle 3 sans le statut marital";
proc logistic data=proj.EchantillonFaibleRisque;
    class payeur(ref='Assurance privée')
          imc_classe(ref='Normal (18,5-24,9)')
          sem_classe(ref='39 sem.')
          educ(ref='Bac ou équivalent')
          origine(ref='Blanche') / param=ref;
    model cesarienne(event='Césarienne') = weekend payeur age age2
          imc_classe sem_classe diabete_avant diabete_gest
          hta_avant hta_gest cesar_ant infertilite tabac
          educ origine;
run;
title;

/* 7.5 Intervalle classique et simulation binomiale de l'ecart brut */
title "Écart brut semaine / week-end : intervalle classique";
proc freq data=proj.EchantillonFaibleRisque;
    tables weekend*cesarienne / riskdiff nocol nopercent;
run;
title;

/* Simulation binomiale, 1000 repetitions, ecart = semaine - week-end. */
proc sql noprint;
    select count(*), sum(cesarienne) into :n0 trimmed, :k0 trimmed
    from proj.EchantillonFaibleRisque where weekend=0;
    select count(*), sum(cesarienne) into :n1 trimmed, :k1 trimmed
    from proj.EchantillonFaibleRisque where weekend=1;
quit;

data boot;
    call streaminit(2026);
    do rep=1 to 1000;
        t0=rand('binomial', &k0/&n0, &n0)/&n0;
        t1=rand('binomial', &k1/&n1, &n1)/&n1;
        ecart=t0-t1;
        output;
    end;
run;

title "Simulation binomiale : écart de taux semaine - week-end";
proc univariate data=boot;
    var ecart;
    output out=ic_boot mean=moyenne pctlpts=2.5 97.5 pctlpre=p;
run;
proc print data=ic_boot noobs; run;
title;
