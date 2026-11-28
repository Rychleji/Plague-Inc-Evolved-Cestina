# Plague Inc.: Evolved – čeština pro Steam

[![Plague Inc.: Evolved na Steamu](https://shared.akamai.steamstatic.com/store_item_assets/steam/apps/246620/4c67f0dc09d833b843cf5c3834d95bef246ccd49/header.jpg)](https://store.steampowered.com/app/246620/?l=czech)

První nakažený, první zpráva o epidemii, první závod o lék. S tímhle fanouškovským překladem si zahraješ **Plague Inc.: Evolved v češtině**. Instalátor je určený pro verzi hry ze Steamu na Windows.

**[Stáhnout češtinu pro verzi 1.24.0.9][vydani]**

## Jak nainstalovat češtinu

1. Na [stránce vydání 1.24.0.9][vydani] najdi sekci **Assets** a stáhni soubor s příponou `.exe`.
2. Ujisti se, že máš hru nainstalovanou přes Steam. Pokud běží, ukonči ji. Spusť stažený instalátor a potvrď žádost Windows o oprávnění správce.
3. Zkontroluj cílovou složku. Instalátor ji zkusí najít i v knihovnách Steamu na dalších discích. Pokud ji nenajde, klikni v knihovně Steamu na hru pravým tlačítkem a vyber **Spravovat → Procházet místní soubory**. V instalátoru vyber složku, která se otevřela a obsahuje podsložku `PlagueIncEvolved_Data`.
4. Dokonči instalaci a spusť hru. Překlad používá anglickou jazykovou sadu. Pokud se hra otevře v jiném jazyce, vyber v nastavení hry **English**. V přeložené nabídce se tato volba jmenuje **Čeština**.

## Jak se vrátit k původnímu jazyku

V knihovně Steamu klikni na hru pravým tlačítkem a otevři **Vlastnosti → Nainstalované soubory → Ověřit integritu souborů hry**. Steam stáhne původní herní soubor. Ten může nahradit češtinu také při aktualizaci hry. Pokud se to stane, použij instalátor určený pro novou verzi.

## Podklady k překladu

V repozitáři najdeš [původní překladovou tabulku](Legacy/Plague%20Inc._%20Evolved%20CZ.xlsx) a [skript pro sestavení instalátoru v Inno Setup](PlagueIncPatchInstaller/PlagueTranslationPatch.iss). K sestavení potřebuješ také přeložený soubor `sharedassets0.assets` ve stejné složce jako skript. Výsledný instalátor najdeš v podsložce `Output`.

### Příprava nástrojů a sestavení na Windows

Editor herních dat spustíš z kořene repozitáře v PowerShellu.

```powershell
$uabea = .\Tools\Restore-Tool.ps1 -Name UABEA
& $uabea
```

Skript použije místní kopii [UABEA v8](https://github.com/nesrak1/UABEA/releases/tag/v8), případně stáhne tuto verzi do `Tools/UABEA`. Ke spuštění editoru potřebuješ 64bitový .NET Runtime 6 a Microsoft Visual C++ Redistributable. Odkazy na obě součásti najdeš na stránce vydání UABEA.

Ulož přeložený soubor jako `PlagueIncPatchInstaller/sharedassets0.assets`. Zkontroluj hodnotu `PatchVersion` na začátku souboru `PlagueTranslationPatch.iss` a sestav instalátor následujícím příkazem.

```powershell
.\PlagueIncPatchInstaller\Build-Installer.ps1
```

Skript použije kompilátor `ISCC.exe` z Inno Setup 6.7.1. Pokud tuto verzi nemáš, stáhne ji od vydavatele, ověří SHA-256 a připraví přenosnou kopii v `Tools/InnoSetup`. Hotový soubor `.exe` najdeš v `PlagueIncPatchInstaller/Output`.

V GitHub Actions můžeš spustit **Sestavení instalátoru** ručně. Při změnách sestavovacích skriptů v pull requestu se kontrola spustí automaticky. V obou případech ověří stažení UABEA a kompilaci na malém testovacím souboru. Pro sestavení skutečného instalátoru může jiná úloha ve stejném běhu uložit přeložený `sharedassets0.assets` do kořene artefaktu a zavolat `.github/workflows/installer.yml` se vstupem `asset-artifact` nastaveným na jeho název. Výsledkem je artefakt `cesky-instalator`.

[vydani]: https://github.com/Rychleji/Plague-Inc-Evolved-Cestina/releases/tag/1.24.0.9
