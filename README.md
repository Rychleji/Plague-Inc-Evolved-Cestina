# Plague Inc.: Evolved – čeština pro Steam

[![Plague Inc.: Evolved na Steamu](https://shared.akamai.steamstatic.com/store_item_assets/steam/apps/246620/4c67f0dc09d833b843cf5c3834d95bef246ccd49/header.jpg)](https://store.steampowered.com/app/246620/?l=czech)

První nakažený, první zpráva o epidemii, první závod o lék. S tímhle fanouškovským překladem si zahraješ **Plague Inc.: Evolved v češtině**. Překlad vznikl pro **verzi hry 1.24.0.9** na Steamu pro Windows.

**[Stáhnout nejnovější češtinu][vydani]**

[Stránka překladu na Lokalizace.net](https://lokalizace.net/localizations/plague-inc-evolved) · [Zdrojové soubory na GitHubu](https://github.com/Rychleji/Plague-Inc-Evolved-Cestina)

## Jak nainstalovat češtinu

1. Na [stránce nejnovějšího vydání][vydani] najdi sekci **Assets** a stáhni soubor s příponou `.exe`.
2. Ujisti se, že máš hru nainstalovanou přes Steam. Pokud běží, ukonči ji. Spusť stažený instalátor a potvrď žádost Windows o oprávnění správce.
3. Zkontroluj cílovou složku. Instalátor ji zkusí najít i v knihovnách Steamu na dalších discích. Pokud ji nenajde, klikni v knihovně Steamu na hru pravým tlačítkem a vyber **Spravovat → Procházet místní soubory**. V instalátoru vyber složku, která se otevřela a obsahuje podsložku `PlagueIncEvolved_Data`.
4. V instalátoru **EN-PL** vyber, který jazyk chceš nahradit češtinou. Předvolená je angličtina. Pokud ji chceš ve hře ponechat, vyber polštinu. Jestli už máš češtinu místo angličtiny a chceš ji přesunout, nejdřív obnov původní soubory podle návodu níže.
5. Nech zaškrtnuté **Automaticky přepnout hru do češtiny** a spusť hru. Pokud chceš jazyk přepnout později, v nastavení hry vyber **Čeština**.

Starší instalátor pro verzi 1.24.0.9 překládá angličtinu. Instalátor s výběrem jazyka poznáš podle označení **EN-PL** v názvu souboru.

## Po aktualizaci hry

Pokud Steam při aktualizaci obnoví původní texty, spusť znovu instalátor **EN-PL**. Použije soubory právě nainstalované verze hry. Nové texty z pozdějších verzí se zobrazí anglicky. Pokud se změní formát herních dat, může být potřeba nová verze instalátoru.

## Jak se vrátit k původnímu jazyku

V knihovně Steamu klikni na hru pravým tlačítkem a otevři **Vlastnosti → Nainstalované soubory → Ověřit integritu souborů hry**. Steam obnoví originál. Jazyk si pak můžeš vybrat v nastavení hry.

## Podklady k překladu a sestavení

Český překlad je v souboru `en-sharedassets0.assets-1857.txt` v kořeni repozitáře. Ve složce `Original lang/1.24.0.9` jsou původní anglické a polské texty pro porovnání. K dispozici je také [starší překladová tabulka](Legacy/Plague%20Inc._%20Evolved%20CZ.xlsx).

Na 64bitových Windows s .NET Framework 4.7.2 nebo novějším spusť z kořene repozitáře:

```powershell
.\PlagueIncPatchInstaller\Build-Installer.ps1
```

Skript připraví knihovnu AssetsTools.NET z UABEA v8, sestaví nástroj pro úpravu textů a zabalí ho pomocí Inno Setup 6.7.1. Výsledné `.exe` najdeš v `PlagueIncPatchInstaller/Output`. V GitHub Actions můžeš spustit **Sestavení instalátoru** a stáhnout artefakt `cesky-instalator`. Pro sestavení stačí soubory z repozitáře. Herní data se načtou až při instalaci u hráče.

Cílovou verzi hry určuje jediný řádek v souboru [game-version.txt](game-version.txt). Při sestavení se verze použije v průvodci instalací, v názvu souboru `.exe` i v jeho vlastnostech. Pro porovnání textů skript vybere nejnovější anglický export ze složky `Original lang` pro tuto nebo starší verzi hry.

Po změně překladu v `en-sharedassets0.assets-1857.txt` nebo cílové verze v `game-version.txt` ve větvi `main` sestaví GitHub Actions instalátor a zveřejní ho. Název vydání, popis i Git tag převezmou verzi ze sestaveného instalátoru. Tag obsahuje také číslo revize překladu, například `1.24.0.9-cz.r1`.

[vydani]: https://github.com/Rychleji/Plague-Inc-Evolved-Cestina/releases/latest
