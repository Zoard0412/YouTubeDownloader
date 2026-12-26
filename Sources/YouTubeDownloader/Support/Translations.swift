/// A felület fordításai. Minden „= ” sor a forráskódban szereplő magyar szöveg, alatta nyelvenként egy sor;
/// a `{1}`, `{2}` helyére értékek kerülnek. A hiányzó vagy felesleges sorokat a `--selftest` és a
/// tests/strings-test.py jelzi.
enum Translations {
    static let text = #"""
= YouTube Letöltő
en YouTube Downloader
de YouTube Downloader
es YouTube Downloader
fr YouTube Downloader
it YouTube Downloader
pl YouTube Downloader
pt YouTube Downloader

= Most töltődik
en Downloading now
de Wird gerade geladen
es Descargando ahora
fr Téléchargement en cours
it In download
pl Teraz pobierane
pt Baixando agora

= Letöltési lista
en Download list
de Downloadliste
es Lista de descargas
fr Liste de téléchargement
it Elenco dei download
pl Lista pobierania
pt Lista de downloads

= Kész elemek törlése a listáról
en Clear finished items
de Fertige Einträge entfernen
es Quitar los terminados
fr Retirer les éléments terminés
it Rimuovi gli elementi completati
pl Usuń ukończone z listy
pt Remover os concluídos

= A letöltött fájlok megmaradnak
en The downloaded files are kept
de Die geladenen Dateien bleiben erhalten
es Los archivos descargados se conservan
fr Les fichiers téléchargés sont conservés
it I file scaricati non vengono eliminati
pl Pobrane pliki zostają na dysku
pt Os arquivos baixados são mantidos

= Mit töltsek le?
en What should be downloaded?
de Was soll geladen werden?
es ¿Qué quieres descargar?
fr Que faut-il télécharger ?
it Che cosa vuoi scaricare?
pl Co pobrać?
pt O que você quer baixar?

= Csak ezt a videót
en Only this video
de Nur dieses Video
es Solo este vídeo
fr Seulement cette vidéo
it Solo questo video
pl Tylko ten film
pt Só este vídeo

= A teljes lejátszási listát
en The whole playlist
de Die ganze Playlist
es Toda la lista de reproducción
fr Toute la playlist
it Tutta la playlist
pl Całą playlistę
pt A playlist inteira

= Mégse
en Cancel
de Abbrechen
es Cancelar
fr Annuler
it Annulla
pl Anuluj
pt Cancelar

= A link egy lejátszási lista egyik videójára mutat.
en The link points to a video in a playlist.
de Der Link führt zu einem Video in einer Playlist.
es El enlace lleva a un vídeo de una lista de reproducción.
fr Le lien mène à une vidéo d’une playlist.
it Il link porta a un video di una playlist.
pl Link prowadzi do filmu z playlisty.
pt O link leva a um vídeo de uma playlist.

= Videó, lejátszási lista vagy csatorna linkje
en Link to a video, playlist or channel
de Link zu Video, Playlist oder Kanal
es Enlace de un vídeo, lista de reproducción o canal
fr Lien d’une vidéo, d’une playlist ou d’une chaîne
it Link di un video, una playlist o un canale
pl Link do filmu, playlisty lub kanału
pt Link de um vídeo, playlist ou canal

= Törlés
en Clear
de Löschen
es Borrar
fr Effacer
it Cancella
pl Wyczyść
pt Limpar

= Letöltés
en Download
de Laden
es Descargar
fr Télécharger
it Scarica
pl Pobierz
pt Baixar

= Módosítás…
en Change…
de Ändern …
es Cambiar…
fr Modifier…
it Cambia…
pl Zmień…
pt Alterar…

= Megnyitás
en Open
de Öffnen
es Abrir
fr Ouvrir
it Apri
pl Otwórz
pt Abrir

= Formátum:
en Format:
de Format:
es Formato:
fr Format :
it Formato:
pl Format:
pt Formato:

= Minőség:
en Quality:
de Qualität:
es Calidad:
fr Qualité :
it Qualità:
pl Jakość:
pt Qualidade:

= Csak hang
en Audio only
de Nur Audio
es Solo audio
fr Audio seul
it Solo audio
pl Tylko dźwięk
pt Só áudio

= Csak a videók hangját tölti le. A most hozzáadott linkekre érvényes, a már listában lévőkre nem.
en Downloads only the sound of the videos. Applies to links you add from now on, not to those already in the list.
de Lädt nur den Ton der Videos. Gilt für neu hinzugefügte Links, nicht für die bereits in der Liste.
es Descarga solo el sonido de los vídeos. Se aplica a los enlaces que añadas a partir de ahora, no a los que ya están en la lista.
fr Télécharge seulement le son des vidéos. S’applique aux liens ajoutés désormais, pas à ceux déjà dans la liste.
it Scarica solo l’audio dei video. Vale per i link aggiunti da ora in poi, non per quelli già nell’elenco.
pl Pobiera tylko dźwięk filmów. Dotyczy linków dodawanych od teraz, a nie tych, które są już na liście.
pt Baixa só o som dos vídeos. Vale para os links adicionados a partir de agora, não para os que já estão na lista.

= Beállítások
en Settings
de Einstellungen
es Ajustes
fr Réglages
it Impostazioni
pl Ustawienia
pt Ajustes

= Nyelv
en Language
de Sprache
es Idioma
fr Langue
it Lingua
pl Język
pt Idioma

= A rendszer nyelve ({1})
en System language ({1})
de Systemsprache ({1})
es Idioma del sistema ({1})
fr Langue du système ({1})
it Lingua di sistema ({1})
pl Język systemu ({1})
pt Idioma do sistema ({1})

= A felső menüsor többi része az app következő indításakor vált nyelvet.
en The rest of the menu bar changes language the next time the app starts.
de Der Rest der Menüleiste wechselt die Sprache beim nächsten Start der App.
es El resto de la barra de menús cambiará de idioma la próxima vez que se abra la app.
fr Le reste de la barre des menus changera de langue au prochain lancement de l’app.
it Il resto della barra dei menu cambierà lingua al prossimo avvio dell’app.
pl Pozostała część paska menu zmieni język przy następnym uruchomieniu aplikacji.
pt O restante da barra de menus muda de idioma na próxima vez que o app for aberto.

= Egyszerre letöltött videók
en Simultaneous downloads
de Gleichzeitige Downloads
es Descargas simultáneas
fr Téléchargements simultanés
it Download simultanei
pl Pobierane jednocześnie
pt Downloads simultâneos

= Az 1 a legbiztosabb: több párhuzamos letöltésnél a YouTube hamarabb korlátoz.
en 1 is the safest: YouTube limits you sooner when several downloads run in parallel.
de 1 ist am sichersten: Bei mehreren parallelen Downloads schränkt YouTube früher ein.
es 1 es lo más seguro: con varias descargas en paralelo, YouTube limita antes.
fr 1 est le plus sûr : avec plusieurs téléchargements en parallèle, YouTube limite plus vite.
it 1 è la scelta più sicura: con più download in parallelo YouTube pone limiti prima.
pl 1 jest najbezpieczniejsze: przy kilku pobieraniach naraz YouTube szybciej wprowadza ograniczenia.
pt 1 é o mais seguro: com vários downloads em paralelo, o YouTube limita mais cedo.

= Csatorna letöltésekor
en When downloading a channel
de Beim Laden eines Kanals
es Al descargar un canal
fr Lors du téléchargement d’une chaîne
it Quando scarichi un canale
pl Przy pobieraniu kanału
pt Ao baixar um canal

= Shorts videók is
en Include Shorts
de Auch Shorts
es Incluir los Shorts
fr Inclure les Shorts
it Includi gli Shorts
pl Także Shorts
pt Incluir os Shorts

= Élő adások felvételei is
en Include recorded live streams
de Auch aufgezeichnete Livestreams
es Incluir los directos grabados
fr Inclure les rediffusions de directs
it Includi le dirette registrate
pl Także nagrania transmisji na żywo
pt Incluir gravações de transmissões ao vivo

= Letöltőmotor (yt-dlp)
en Download engine (yt-dlp)
de Download-Engine (yt-dlp)
es Motor de descarga (yt-dlp)
fr Moteur de téléchargement (yt-dlp)
it Motore di download (yt-dlp)
pl Silnik pobierania (yt-dlp)
pt Motor de download (yt-dlp)

= Verzió
en Version
de Version
es Versión
fr Version
it Versione
pl Wersja
pt Versão

= nincs telepítve
en not installed
de nicht installiert
es no instalado
fr non installé
it non installato
pl nie zainstalowano
pt não instalado

= Frissítés letöltése…
en Downloading the update…
de Update wird geladen …
es Descargando la actualización…
fr Téléchargement de la mise à jour…
it Download dell’aggiornamento…
pl Pobieranie aktualizacji…
pt Baixando a atualização…

= A legfrissebb verzió van telepítve ({1}).
en The latest version is installed ({1}).
de Die neueste Version ist installiert ({1}).
es Está instalada la última versión ({1}).
fr La dernière version est installée ({1}).
it È installata la versione più recente ({1}).
pl Zainstalowana jest najnowsza wersja ({1}).
pt A versão mais recente está instalada ({1}).

= Frissítés keresése és telepítése
en Check for an update and install it
de Nach Update suchen und installieren
es Buscar e instalar actualización
fr Rechercher et installer une mise à jour
it Cerca e installa l’aggiornamento
pl Sprawdź i zainstaluj aktualizację
pt Buscar e instalar atualização

= Ha a letöltések hirtelen nem működnek, először ezt frissítsd: a YouTube gyakran változik.
en If downloads suddenly stop working, update this first: YouTube changes often.
de Wenn Downloads plötzlich nicht mehr klappen, zuerst dies aktualisieren: YouTube ändert sich oft.
es Si las descargas dejan de funcionar de repente, actualiza esto primero: YouTube cambia a menudo.
fr Si les téléchargements cessent soudain de fonctionner, commencez par cette mise à jour : YouTube change souvent.
it Se i download smettono di funzionare all’improvviso, aggiorna prima questo: YouTube cambia spesso.
pl Jeśli pobieranie nagle przestanie działać, najpierw zaktualizuj ten element: YouTube często się zmienia.
pt Se os downloads pararem de funcionar de repente, atualize isto primeiro: o YouTube muda com frequência.

= Hiányzik a letöltőmotor (yt-dlp).
en The download engine (yt-dlp) is missing.
de Die Download-Engine (yt-dlp) fehlt.
es Falta el motor de descarga (yt-dlp).
fr Le moteur de téléchargement (yt-dlp) est absent.
it Manca il motore di download (yt-dlp).
pl Brakuje silnika pobierania (yt-dlp).
pt Falta o motor de download (yt-dlp).

= Telepítés
en Install
de Installieren
es Instalar
fr Installer
it Installa
pl Zainstaluj
pt Instalar

= Hiányzik az FFmpeg, ami a letöltött képet és hangot feldolgozza. Telepítés a Terminálban: brew install ffmpeg
en FFmpeg, which processes the downloaded video and audio, is missing. Install it in Terminal: brew install ffmpeg
de FFmpeg fehlt; es verarbeitet das geladene Bild und den Ton. Installation im Terminal: brew install ffmpeg
es Falta FFmpeg, que procesa el vídeo y el audio descargados. Instálalo en Terminal: brew install ffmpeg
fr FFmpeg, qui traite l’image et le son téléchargés, est absent. Installation dans le Terminal : brew install ffmpeg
it Manca FFmpeg, che elabora il video e l’audio scaricati. Installalo nel Terminale: brew install ffmpeg
pl Brakuje FFmpeg, który przetwarza pobrany obraz i dźwięk. Instalacja w Terminalu: brew install ffmpeg
pt Falta o FFmpeg, que processa o vídeo e o áudio baixados. Instale no Terminal: brew install ffmpeg

= Ellenőrzés újra
en Check again
de Erneut prüfen
es Comprobar de nuevo
fr Vérifier à nouveau
it Controlla di nuovo
pl Sprawdź ponownie
pt Verificar de novo

= Frissebb letöltőmotor érhető el ({1}). A YouTube változásai miatt érdemes frissíteni.
en A newer download engine is available ({1}). YouTube keeps changing, so updating is recommended.
de Eine neuere Download-Engine ist verfügbar ({1}). Da YouTube sich oft ändert, ist das Update ratsam.
es Hay un motor de descarga más reciente ({1}). YouTube cambia a menudo, así que conviene actualizar.
fr Un moteur de téléchargement plus récent est disponible ({1}). YouTube change souvent, la mise à jour est conseillée.
it È disponibile un motore di download più recente ({1}). YouTube cambia spesso, conviene aggiornare.
pl Dostępny jest nowszy silnik pobierania ({1}). YouTube często się zmienia, więc warto go zaktualizować.
pt Há um motor de download mais recente ({1}). O YouTube muda com frequência, por isso vale a pena atualizar.

= Frissítés
en Update
de Aktualisieren
es Actualizar
fr Mettre à jour
it Aggiorna
pl Aktualizuj
pt Atualizar

= Elrejtés
en Hide
de Ausblenden
es Ocultar
fr Masquer
it Nascondi
pl Ukryj
pt Ocultar

= Letöltőmotor frissítése…
en Updating the download engine…
de Download-Engine wird aktualisiert …
es Actualizando el motor de descarga…
fr Mise à jour du moteur de téléchargement…
it Aggiornamento del motore di download…
pl Aktualizowanie silnika pobierania…
pt Atualizando o motor de download…

= Nem sikerült a motor frissítése. {1}
en The engine could not be updated. {1}
de Die Engine konnte nicht aktualisiert werden. {1}
es No se pudo actualizar el motor. {1}
fr La mise à jour du moteur a échoué. {1}
it Impossibile aggiornare il motore. {1}
pl Nie udało się zaktualizować silnika. {1}
pt Não foi possível atualizar o motor. {1}

= Újra
en Retry
de Erneut
es Reintentar
fr Réessayer
it Riprova
pl Ponów
pt Tentar de novo

= A legutóbbi letöltésből maradt még {1} videó.
en Videos left from the last session: {1}.
de Noch offene Videos vom letzten Mal: {1}.
es Vídeos pendientes de la última vez: {1}.
fr Vidéos restantes de la dernière fois : {1}.
it Video rimasti dall’ultima volta: {1}.
pl Filmy pozostałe z ostatniego razu: {1}.
pt Vídeos restantes da última vez: {1}.

= Folytatás
en Resume
de Fortsetzen
es Reanudar
fr Reprendre
it Riprendi
pl Wznów
pt Retomar

= {1} A letöltés magától folytatódik {2} múlva.
en {1} The download resumes by itself in {2}.
de {1} Der Download wird in {2} automatisch fortgesetzt.
es {1} La descarga se reanudará sola en {2}.
fr {1} Le téléchargement reprendra tout seul dans {2}.
it {1} Il download riprenderà da solo tra {2}.
pl {1} Pobieranie wznowi się samo za {2}.
pt {1} O download será retomado sozinho em {2}.

= Folytatás most
en Resume now
de Jetzt fortsetzen
es Reanudar ahora
fr Reprendre maintenant
it Riprendi ora
pl Wznów teraz
pt Retomar agora

= Nincs internetkapcsolat. Amint visszajön, a letöltés magától folytatódik.
en No internet connection. The download resumes by itself as soon as it is back.
de Keine Internetverbindung. Sobald sie wieder da ist, geht der Download automatisch weiter.
es No hay conexión a internet. La descarga se reanudará sola en cuanto vuelva.
fr Pas de connexion Internet. Le téléchargement reprendra tout seul dès son retour.
it Nessuna connessione a internet. Il download riprenderà da solo appena torna.
pl Brak połączenia z internetem. Pobieranie wznowi się samo, gdy tylko wróci.
pt Sem conexão com a internet. O download será retomado sozinho assim que ela voltar.

= Illessz be egy YouTube-linket, és nyomj Entert
en Paste a YouTube link and press Return
de YouTube-Link einfügen und Eingabetaste drücken
es Pega un enlace de YouTube y pulsa Intro
fr Collez un lien YouTube et appuyez sur Entrée
it Incolla un link di YouTube e premi Invio
pl Wklej link z YouTube i naciśnij Enter
pt Cole um link do YouTube e pressione Enter

= Videó
en Video
de Video
es Vídeo
fr Vidéo
it Video
pl Film
pt Vídeo

= egy videó letöltése
en downloads a single video
de lädt ein einzelnes Video
es descarga un solo vídeo
fr télécharge une seule vidéo
it scarica un singolo video
pl pobiera jeden film
pt baixa um único vídeo

= Lejátszási lista
en Playlist
de Playlist
es Lista de reproducción
fr Playlist
it Playlist
pl Playlista
pt Playlist

= a lista összes videója sorban, saját mappába
en every video in the list, in order, in its own folder
de alle Videos der Liste der Reihe nach, in einem eigenen Ordner
es todos los vídeos de la lista, en orden, en su propia carpeta
fr toutes les vidéos de la liste, dans l’ordre, dans leur propre dossier
it tutti i video dell’elenco, in ordine, in una cartella dedicata
pl wszystkie filmy z listy po kolei, do osobnego folderu
pt todos os vídeos da lista, em ordem, em uma pasta própria

= Csatorna
en Channel
de Kanal
es Canal
fr Chaîne
it Canale
pl Kanał
pt Canal

= a csatorna összes videója, saját mappába
en every video on the channel, in its own folder
de alle Videos des Kanals, in einem eigenen Ordner
es todos los vídeos del canal, en su propia carpeta
fr toutes les vidéos de la chaîne, dans leur propre dossier
it tutti i video del canale, in una cartella dedicata
pl wszystkie filmy z kanału, do osobnego folderu
pt todos os vídeos do canal, em uma pasta própria

= Szünet
en Pause
de Pause
es Pausar
fr Pause
it Pausa
pl Wstrzymaj
pt Pausar

= Szabad hely
en Free space
de Freier Platz
es Espacio libre
fr Espace libre
it Spazio libero
pl Wolne miejsce
pt Espaço livre

= A hátralévő videók becsült mérete nagyobb, mint a szabad hely.
en The estimated size of the remaining videos is larger than the free space.
de Die restlichen Videos brauchen voraussichtlich mehr als den freien Platz.
es El tamaño estimado de los vídeos restantes supera el espacio libre.
fr La taille estimée des vidéos restantes dépasse l’espace libre.
it La dimensione stimata dei video rimanenti supera lo spazio libero.
pl Szacowany rozmiar pozostałych filmów przekracza wolne miejsce.
pt O tamanho estimado dos vídeos restantes é maior que o espaço livre.

= Szabad hely a letöltési mappa meghajtóján
en Free space on the drive of the download folder
de Freier Platz auf dem Laufwerk des Download-Ordners
es Espacio libre en el disco de la carpeta de descargas
fr Espace libre sur le disque du dossier de téléchargement
it Spazio libero sul disco della cartella di download
pl Wolne miejsce na dysku z folderem pobierania
pt Espaço livre no disco da pasta de downloads

= {1} / {2} videó
en Videos: {1} / {2}
de Videos: {1} / {2}
es Vídeos: {1} / {2}
fr Vidéos : {1} / {2}
it Video: {1} / {2}
pl Filmy: {1} / {2}
pt Vídeos: {1} / {2}

= {1} hibás
en {1} failed
de {1} fehlgeschlagen
es con error: {1}
fr en échec : {1}
it non riusciti: {1}
pl z błędem: {1}
pt com erro: {1}

= {1} kihagyva
en {1} skipped
de {1} übersprungen
es omitidos: {1}
fr ignorées : {1}
it saltati: {1}
pl pominięte: {1}
pt ignorados: {1}

= szüneteltetve
en paused
de pausiert
es en pausa
fr en pause
it in pausa
pl wstrzymano
pt em pausa

= {1} letöltve
en {1} downloaded
de {1} geladen
es {1} descargados
fr {1} téléchargés
it {1} scaricati
pl pobrano {1}
pt {1} baixados

= kb. {1} hátravan
en about {1} left
de noch ca. {1}
es faltan unos {1}
fr environ {1} restants
it circa {1} rimanenti
pl zostało ok. {1}
pt faltam cerca de {1}

= még kb. {1}
en about {1} to go
de noch ca. {1}
es quedan unos {1}
fr encore environ {1}
it ancora circa {1}
pl jeszcze ok. {1}
pt mais uns {1}

= kb. {1}
en ~{1}
de ca. {1}
es aprox. {1}
fr env. {1}
it circa {1}
pl ok. {1}
pt aprox. {1}

= Folyamatban van egy letöltés
en A download is in progress
de Ein Download läuft noch
es Hay una descarga en curso
fr Un téléchargement est en cours
it È in corso un download
pl Trwa pobieranie
pt Há um download em andamento

= Ha most kilépsz, a sor megmarad, és a következő indításkor onnan folytathatod, ahol abbamaradt.
en If you quit now, the list is kept and you can resume where it stopped the next time you open the app.
de Beim Beenden bleibt die Liste erhalten; beim nächsten Start geht es an derselben Stelle weiter.
es Si sales ahora, la lista se conserva y la próxima vez podrás continuar donde se quedó.
fr Si vous quittez maintenant, la liste est conservée et vous pourrez reprendre au même endroit au prochain lancement.
it Se esci ora, l’elenco viene conservato e al prossimo avvio potrai riprendere da dove si era fermato.
pl Po zamknięciu lista zostanie zachowana, a przy następnym uruchomieniu można wznowić od tego samego miejsca.
pt Se você sair agora, a lista será mantida e, na próxima vez, poderá continuar de onde parou.

= Kilépés
en Quit
de Beenden
es Salir
fr Quitter
it Esci
pl Zakończ
pt Sair

= Letöltési mappa kiválasztása…
en Choose Download Folder…
de Download-Ordner auswählen …
es Elegir carpeta de descargas…
fr Choisir le dossier de téléchargement…
it Scegli la cartella di download…
pl Wybierz folder pobierania…
pt Escolher pasta de downloads…

= Letöltési mappa megnyitása
en Open Download Folder
de Download-Ordner öffnen
es Abrir carpeta de descargas
fr Ouvrir le dossier de téléchargement
it Apri la cartella di download
pl Otwórz folder pobierania
pt Abrir pasta de downloads

= Hibás letöltések újra
en Retry Failed Downloads
de Fehlgeschlagene erneut laden
es Reintentar descargas con error
fr Relancer les téléchargements en échec
it Riprova i download non riusciti
pl Ponów nieudane pobierania
pt Tentar de novo os downloads com erro

= Videó kihagyása
en Skip video
de Video überspringen
es Omitir vídeo
fr Ignorer la vidéo
it Salta il video
pl Pomiń film
pt Ignorar vídeo

= Letöltve
en Downloaded
de Geladen
es Descargado
fr Téléchargé
it Scaricato
pl Pobrano
pt Baixado

= Teljes méret
en Total size
de Gesamtgröße
es Tamaño total
fr Taille totale
it Dimensione totale
pl Cały rozmiar
pt Tamanho total

= Sebesség
en Speed
de Tempo
es Velocidad
fr Vitesse
it Velocità
pl Prędkość
pt Velocidade

= Hátralévő idő
en Time left
de Restzeit
es Tiempo restante
fr Temps restant
it Tempo rimanente
pl Pozostały czas
pt Tempo restante

= {1} ({2}. videó)
en {1} (video {2})
de {1} (Video {2})
es {1} (vídeo {2})
fr {1} (vidéo {2})
it {1} (video {2})
pl {1} (film {2})
pt {1} (vídeo {2})

= Leállítás…
en Stopping…
de Wird angehalten …
es Deteniendo…
fr Arrêt…
it Interruzione…
pl Zatrzymywanie…
pt Parando…

= Videó adatainak lekérése…
en Getting video details…
de Videodaten werden abgerufen …
es Obteniendo datos del vídeo…
fr Récupération des informations de la vidéo…
it Recupero dei dati del video…
pl Pobieranie informacji o filmie…
pt Obtendo dados do vídeo…

= Hang letöltése
en Downloading audio
de Ton wird geladen
es Descargando el audio
fr Téléchargement du son
it Download dell’audio
pl Pobieranie dźwięku
pt Baixando o áudio

= Kép letöltése
en Downloading video
de Bild wird geladen
es Descargando la imagen
fr Téléchargement de l’image
it Download del video
pl Pobieranie obrazu
pt Baixando a imagem

= Átalakítás MP3-ba…
en Converting to MP3…
de Umwandlung in MP3 …
es Convirtiendo a MP3…
fr Conversion en MP3…
it Conversione in MP3…
pl Konwersja do MP3…
pt Convertendo para MP3…

= Hangfájl elkészítése…
en Preparing the audio file…
de Audiodatei wird erstellt …
es Preparando el archivo de audio…
fr Préparation du fichier audio…
it Preparazione del file audio…
pl Przygotowywanie pliku dźwiękowego…
pt Preparando o arquivo de áudio…

= Kép és hang összefűzése…
en Merging video and audio…
de Bild und Ton werden zusammengefügt …
es Uniendo imagen y audio…
fr Assemblage de l’image et du son…
it Unione di video e audio…
pl Łączenie obrazu i dźwięku…
pt Unindo imagem e áudio…

= {1} – félbehagyva
en {1} – interrupted
de {1} – unterbrochen
es {1} – interrumpido
fr {1} – interrompu
it {1} – interrotto
pl {1} – przerwano
pt {1} – interrompido

= Várakozik
en Waiting
de Wartet
es En espera
fr En attente
it In attesa
pl Oczekuje
pt Na fila

= Előkészítés
en Preparing
de Vorbereitung
es Preparando
fr Préparation
it Preparazione
pl Przygotowanie
pt Preparando

= Kész
en Done
de Fertig
es Listo
fr Terminé
it Completato
pl Gotowe
pt Concluído

= Lejátszás
en Play
de Abspielen
es Reproducir
fr Lire
it Riproduci
pl Odtwórz
pt Reproduzir

= Megjelenítés a Finderben
en Show in Finder
de Im Finder zeigen
es Mostrar en el Finder
fr Afficher dans le Finder
it Mostra nel Finder
pl Pokaż w Finderze
pt Mostrar no Finder

= Újrapróbálás
en Try again
de Erneut versuchen
es Intentar de nuevo
fr Réessayer
it Riprova
pl Spróbuj ponownie
pt Tentar de novo

= Letöltés mégis
en Download anyway
de Trotzdem laden
es Descargar igualmente
fr Télécharger quand même
it Scarica comunque
pl Pobierz mimo to
pt Baixar mesmo assim

= Letöltés újra
en Download again
de Erneut laden
es Descargar de nuevo
fr Télécharger à nouveau
it Scarica di nuovo
pl Pobierz ponownie
pt Baixar de novo

= Megnyitás a YouTube-on
en Open on YouTube
de Auf YouTube öffnen
es Abrir en YouTube
fr Ouvrir sur YouTube
it Apri su YouTube
pl Otwórz w YouTube
pt Abrir no YouTube

= Link másolása
en Copy link
de Link kopieren
es Copiar enlace
fr Copier le lien
it Copia link
pl Kopiuj link
pt Copiar link

= Hiba részleteinek másolása
en Copy error details
de Fehlerdetails kopieren
es Copiar los detalles del error
fr Copier les détails de l’erreur
it Copia i dettagli dell’errore
pl Kopiuj szczegóły błędu
pt Copiar detalhes do erro

= Levétel a listáról
en Remove from list
de Aus der Liste entfernen
es Quitar de la lista
fr Retirer de la liste
it Rimuovi dall’elenco
pl Usuń z listy
pt Remover da lista

= Levétel a listáról (a letöltött fájl megmarad)
en Remove from list (the downloaded file is kept)
de Aus der Liste entfernen (die geladene Datei bleibt erhalten)
es Quitar de la lista (el archivo descargado se conserva)
fr Retirer de la liste (le fichier téléchargé est conservé)
it Rimuovi dall’elenco (il file scaricato resta)
pl Usuń z listy (pobrany plik zostaje)
pt Remover da lista (o arquivo baixado é mantido)

= Levétel a listáról (a letöltött fájlok megmaradnak)
en Remove from list (the downloaded files are kept)
de Aus der Liste entfernen (die geladenen Dateien bleiben erhalten)
es Quitar de la lista (los archivos descargados se conservan)
fr Retirer de la liste (les fichiers téléchargés sont conservés)
it Rimuovi dall’elenco (i file scaricati restano)
pl Usuń z listy (pobrane pliki zostają)
pt Remover da lista (os arquivos baixados são mantidos)

= Leveszed a listáról: {1}?
en Remove from the list: {1}?
de Aus der Liste entfernen: {1}?
es ¿Quitar de la lista: {1}?
fr Retirer de la liste : {1} ?
it Rimuovere dall’elenco: {1}?
pl Usunąć z listy: {1}?
pt Remover da lista: {1}?

= Még {1} videó nem töltődött le. A már letöltött videók a mappában maradnak.
en Videos not downloaded yet: {1}. The ones already downloaded stay in the folder.
de Noch nicht geladene Videos: {1}. Bereits geladene bleiben im Ordner.
es Vídeos sin descargar: {1}. Los ya descargados se quedan en la carpeta.
fr Vidéos pas encore téléchargées : {1}. Celles déjà téléchargées restent dans le dossier.
it Video non ancora scaricati: {1}. Quelli già scaricati restano nella cartella.
pl Filmy jeszcze niepobrane: {1}. Już pobrane zostają w folderze.
pt Vídeos ainda não baixados: {1}. Os já baixados ficam na pasta.

= Összecsukás
en Collapse
de Einklappen
es Contraer
fr Réduire
it Comprimi
pl Zwiń
pt Recolher

= Kibontás
en Expand
de Ausklappen
es Expandir
fr Développer
it Espandi
pl Rozwiń
pt Expandir

= Hibásak újra
en Retry failed
de Fehler erneut laden
es Reintentar errores
fr Relancer les échecs
it Riprova i falliti
pl Ponów nieudane
pt Tentar erros de novo

= Új videók keresése
en Look for new videos
de Nach neuen Videos suchen
es Buscar vídeos nuevos
fr Rechercher de nouvelles vidéos
it Cerca nuovi video
pl Szukaj nowych filmów
pt Buscar vídeos novos

= Mappa megnyitása
en Open folder
de Ordner öffnen
es Abrir carpeta
fr Ouvrir le dossier
it Apri cartella
pl Otwórz folder
pt Abrir pasta

= videók keresése…
en finding videos…
de Videos werden gesucht …
es buscando vídeos…
fr recherche des vidéos…
it ricerca dei video…
pl szukanie filmów…
pt buscando vídeos…

= {1} / {2} letöltve
en {1} / {2} downloaded
de {1} / {2} geladen
es {1} / {2} descargados
fr {1} / {2} téléchargées
it {1} / {2} scaricati
pl pobrano {1} / {2}
pt {1} / {2} baixados

= Folyamat
en Progress
de Fortschritt
es Progreso
fr Progression
it Avanzamento
pl Postęp
pt Progresso

= Ennek a videónak a hangját már letöltötted ebbe a mappába.
en You already downloaded the audio of this video to this folder.
de Der Ton dieses Videos wurde bereits in diesen Ordner geladen.
es Ya descargaste el audio de este vídeo en esta carpeta.
fr Le son de cette vidéo a déjà été téléchargé dans ce dossier.
it Hai già scaricato l’audio di questo video in questa cartella.
pl Dźwięk tego filmu został już pobrany do tego folderu.
pt Você já baixou o áudio deste vídeo nesta pasta.

= Ezt a videót már letöltötted ebbe a mappába.
en You already downloaded this video to this folder.
de Dieses Video wurde bereits in diesen Ordner geladen.
es Ya descargaste este vídeo en esta carpeta.
fr Cette vidéo a déjà été téléchargée dans ce dossier.
it Hai già scaricato questo video in questa cartella.
pl Ten film został już pobrany do tego folderu.
pt Você já baixou este vídeo nesta pasta.

= Nincs csatlakoztatva a letöltési mappa meghajtója.
en The drive of the download folder is not connected.
de Das Laufwerk des Download-Ordners ist nicht angeschlossen.
es El disco de la carpeta de descargas no está conectado.
fr Le disque du dossier de téléchargement n’est pas connecté.
it Il disco della cartella di download non è collegato.
pl Dysk z folderem pobierania nie jest podłączony.
pt O disco da pasta de downloads não está conectado.

= Megszakadt a kapcsolat, újrapróbálom…
en Connection lost, trying again…
de Verbindung unterbrochen, neuer Versuch …
es Se cortó la conexión, reintentando…
fr Connexion interrompue, nouvelle tentative…
it Connessione interrotta, nuovo tentativo…
pl Połączenie przerwane, ponawianie…
pt A conexão caiu, tentando de novo…

= Nincs internetkapcsolat.
en No internet connection.
de Keine Internetverbindung.
es No hay conexión a internet.
fr Pas de connexion Internet.
it Nessuna connessione a internet.
pl Brak połączenia z internetem.
pt Sem conexão com a internet.

= A kész fájlt nem sikerült a helyére tenni.
en The finished file could not be moved into place.
de Die fertige Datei konnte nicht an ihren Platz verschoben werden.
es No se pudo mover el archivo terminado a su sitio.
fr Le fichier terminé n’a pas pu être mis à sa place.
it Impossibile spostare il file completato nella sua cartella.
pl Nie udało się przenieść gotowego pliku na miejsce.
pt Não foi possível mover o arquivo pronto para o lugar.

= Kihagyva.
en Skipped.
de Übersprungen.
es Omitido.
fr Ignorée.
it Saltato.
pl Pominięto.
pt Ignorado.

= Nem érem el a YouTube-ot.
en YouTube cannot be reached.
de YouTube ist nicht erreichbar.
es No se puede acceder a YouTube.
fr YouTube est injoignable.
it YouTube non è raggiungibile.
pl Nie można połączyć się z YouTube.
pt Não foi possível acessar o YouTube.

= Válaszd ki, hová kerüljenek a letöltött videók
en Choose where the downloaded videos should go
de Zielordner für die geladenen Videos auswählen
es Elige dónde guardar los vídeos descargados
fr Choisissez où enregistrer les vidéos téléchargées
it Scegli dove salvare i video scaricati
pl Wybierz, gdzie zapisywać pobrane filmy
pt Escolha onde salvar os vídeos baixados

= Kiválasztás
en Choose
de Auswählen
es Elegir
fr Choisir
it Scegli
pl Wybierz
pt Escolher

= Nem tudok írni a letöltési mappába.
en The download folder cannot be written to.
de In den Download-Ordner kann nicht geschrieben werden.
es No se puede escribir en la carpeta de descargas.
fr Impossible d’écrire dans le dossier de téléchargement.
it Impossibile scrivere nella cartella di download.
pl Nie można zapisywać w folderze pobierania.
pt Não é possível gravar na pasta de downloads.

= Most zajló vagy még fel nem dolgozott élő adás – később tölthető le.
en A live stream that is still running or being processed – it can be downloaded later.
de Livestream läuft noch oder wird verarbeitet – später ladbar.
es Directo en curso o aún sin procesar: se podrá descargar más tarde.
fr Direct en cours ou pas encore traité – téléchargeable plus tard.
it Diretta in corso o non ancora elaborata: si potrà scaricare più tardi.
pl Transmisja trwa lub jest jeszcze przetwarzana – będzie można ją pobrać później.
pt Transmissão em andamento ou ainda em processamento – poderá ser baixada mais tarde.

= Nincs elég hely: a következő videóhoz kb. {1} kellene, szabad {2}.
en Not enough space: the next video needs about {1}, and {2} is free.
de Zu wenig Platz: Das nächste Video braucht ca. {1}, frei sind {2}.
es No hay espacio suficiente: el siguiente vídeo necesita unos {1} y hay {2} libres.
fr Espace insuffisant : la prochaine vidéo demande environ {1}, il reste {2}.
it Spazio insufficiente: il prossimo video richiede circa {1}, liberi {2}.
pl Za mało miejsca: następny film wymaga ok. {1}, wolne jest {2}.
pt Espaço insuficiente: o próximo vídeo precisa de cerca de {1}, e há {2} livres.

= Nem érhető el a frissítési kiszolgáló ({1}).
en The update server cannot be reached ({1}).
de Der Update-Server ist nicht erreichbar ({1}).
es No se puede acceder al servidor de actualizaciones ({1}).
fr Le serveur de mise à jour est injoignable ({1}).
it Il server degli aggiornamenti non è raggiungibile ({1}).
pl Serwer aktualizacji jest niedostępny ({1}).
pt Não foi possível acessar o servidor de atualização ({1}).

= A kiadásban nem találom a macOS-es csomagot.
en The macOS package was not found in the release.
de Das macOS-Paket wurde in der Veröffentlichung nicht gefunden.
es No se encontró el paquete para macOS en la versión publicada.
fr Le paquet macOS est introuvable dans cette version.
it Nella versione pubblicata non c’è il pacchetto per macOS.
pl W wydaniu nie znaleziono pakietu dla macOS.
pt O pacote para macOS não foi encontrado na versão publicada.

= A letöltött csomag ellenőrzőösszege nem egyezik, ezért nem telepítettem.
en The checksum of the downloaded package does not match, so it was not installed.
de Die Prüfsumme des geladenen Pakets stimmt nicht, daher wurde es nicht installiert.
es La suma de verificación del paquete descargado no coincide, por lo que no se instaló.
fr La somme de contrôle du paquet téléchargé ne correspond pas, il n’a donc pas été installé.
it Il checksum del pacchetto scaricato non corrisponde, quindi non è stato installato.
pl Suma kontrolna pobranego pakietu się nie zgadza, więc go nie zainstalowano.
pt A soma de verificação do pacote baixado não confere, por isso ele não foi instalado.

= A letöltött motor nem indul el, maradt a régi.
en The downloaded engine does not start, so the old one was kept.
de Die geladene Engine startet nicht, die alte bleibt in Verwendung.
es El motor descargado no arranca; se mantiene el anterior.
fr Le moteur téléchargé ne démarre pas, l’ancien est conservé.
it Il motore scaricato non si avvia, resta quello precedente.
pl Pobrany silnik się nie uruchamia, pozostał stary.
pt O motor baixado não inicia; o antigo foi mantido.

= Ez a lejátszási lista üres vagy nem nyilvános.
en This playlist is empty or not public.
de Diese Playlist ist leer oder nicht öffentlich.
es Esta lista de reproducción está vacía o no es pública.
fr Cette playlist est vide ou n’est pas publique.
it Questa playlist è vuota o non è pubblica.
pl Ta playlista jest pusta lub niepubliczna.
pt Esta playlist está vazia ou não é pública.

= Ezen a csatornán nem találok letölthető videót.
en No downloadable videos were found on this channel.
de Auf diesem Kanal wurden keine ladbaren Videos gefunden.
es No se encontraron vídeos descargables en este canal.
fr Aucune vidéo téléchargeable sur cette chaîne.
it Nessun video scaricabile trovato su questo canale.
pl Na tym kanale nie znaleziono filmów do pobrania.
pt Nenhum vídeo para baixar foi encontrado neste canal.

= Privát videó.
en Private video.
de Privates Video.
es Vídeo privado.
fr Vidéo privée.
it Video privato.
pl Film prywatny.
pt Vídeo privado.

= A videót törölték.
en The video was deleted.
de Das Video wurde gelöscht.
es El vídeo se ha eliminado.
fr La vidéo a été supprimée.
it Il video è stato eliminato.
pl Film został usunięty.
pt O vídeo foi excluído.

= A videó nem elérhető.
en The video is unavailable.
de Das Video ist nicht verfügbar.
es El vídeo no está disponible.
fr La vidéo n’est pas disponible.
it Il video non è disponibile.
pl Film jest niedostępny.
pt O vídeo não está disponível.

= Most zajló élő adás – a vége után tölthető le.
en Live right now – it can be downloaded once it ends.
de Läuft gerade live – nach dem Ende ladbar.
es En directo ahora mismo: se podrá descargar cuando termine.
fr En direct en ce moment – téléchargeable après la fin.
it In diretta adesso: si potrà scaricare al termine.
pl Trwa transmisja na żywo – pobranie możliwe po jej zakończeniu.
pt Ao vivo agora – poderá ser baixado quando terminar.

= Még nem kezdődött el (premier vagy élő adás).
en Has not started yet (premiere or live stream).
de Hat noch nicht begonnen (Premiere oder Livestream).
es Aún no ha empezado (estreno o directo).
fr Pas encore commencé (première ou direct).
it Non è ancora iniziato (première o diretta).
pl Jeszcze się nie zaczęło (premiera lub transmisja).
pt Ainda não começou (estreia ou transmissão ao vivo).

= Csak a csatorna támogató tagjai nézhetik meg.
en Only paying members of the channel can watch it.
de Nur für zahlende Kanalmitglieder.
es Solo pueden verlo los miembros de pago del canal.
fr Réservée aux membres payants de la chaîne.
it Solo per gli abbonati a pagamento del canale.
pl Tylko dla płacących członków kanału.
pt Só para membros pagantes do canal.

= Fizetős tartalom.
en Paid content.
de Kostenpflichtiger Inhalt.
es Contenido de pago.
fr Contenu payant.
it Contenuto a pagamento.
pl Treść płatna.
pt Conteúdo pago.

= Betelt a lemez.
en The disk is full.
de Der Speicherplatz ist voll.
es El disco está lleno.
fr Le disque est plein.
it Il disco è pieno.
pl Dysk jest pełny.
pt O disco está cheio.

= A YouTube átmenetileg korlátozza a letöltést.
en YouTube is temporarily limiting downloads.
de YouTube schränkt Downloads vorübergehend ein.
es YouTube está limitando las descargas temporalmente.
fr YouTube limite temporairement les téléchargements.
it YouTube sta limitando temporaneamente i download.
pl YouTube tymczasowo ogranicza pobieranie.
pt O YouTube está limitando os downloads temporariamente.

= Korhatáros videó, csak bejelentkezve nézhető meg.
en Age-restricted video that can only be watched when signed in.
de Video mit Altersbeschränkung, nur angemeldet abspielbar.
es Vídeo con restricción de edad: solo se puede ver con la sesión iniciada.
fr Vidéo soumise à une limite d’âge, visible seulement en étant connecté.
it Video con limiti di età, visibile solo dopo l’accesso.
pl Film z ograniczeniem wiekowym, dostępny tylko po zalogowaniu.
pt Vídeo com restrição de idade, só pode ser visto com login.

= A videó csatornáját megszüntették.
en The channel of this video was closed.
de Der Kanal dieses Videos wurde geschlossen.
es El canal de este vídeo se ha cerrado.
fr La chaîne de cette vidéo a été fermée.
it Il canale di questo video è stato chiuso.
pl Kanał tego filmu został zamknięty.
pt O canal deste vídeo foi encerrado.

= Szerzői jogi okból letiltva.
en Blocked for copyright reasons.
de Aus urheberrechtlichen Gründen gesperrt.
es Bloqueado por derechos de autor.
fr Bloquée pour des raisons de droits d’auteur.
it Bloccato per motivi di copyright.
pl Zablokowany z powodu praw autorskich.
pt Bloqueado por direitos autorais.

= Ebben az országban nem elérhető.
en Not available in this country.
de In diesem Land nicht verfügbar.
es No disponible en este país.
fr Indisponible dans ce pays.
it Non disponibile in questo Paese.
pl Niedostępne w tym kraju.
pt Indisponível neste país.

= Másolásvédett videó.
en Copy-protected video.
de Kopiergeschütztes Video.
es Vídeo protegido contra copia.
fr Vidéo protégée contre la copie.
it Video protetto da copia.
pl Film zabezpieczony przed kopiowaniem.
pt Vídeo protegido contra cópia.

= Nem létezik ilyen videó, lista vagy csatorna.
en There is no such video, playlist or channel.
de Dieses Video, diese Playlist oder diesen Kanal gibt es nicht.
es No existe ese vídeo, lista o canal.
fr Cette vidéo, playlist ou chaîne n’existe pas.
it Questo video, playlist o canale non esiste.
pl Nie ma takiego filmu, playlisty ani kanału.
pt Esse vídeo, playlist ou canal não existe.

= Megszakadt a kapcsolat a YouTube-bal.
en The connection to YouTube was lost.
de Die Verbindung zu YouTube wurde unterbrochen.
es Se perdió la conexión con YouTube.
fr La connexion à YouTube a été interrompue.
it La connessione a YouTube si è interrotta.
pl Połączenie z YouTube zostało przerwane.
pt A conexão com o YouTube caiu.

= Nem található letölthető formátum. Lehet, hogy a letöltőmotort frissíteni kell.
en No downloadable format was found. The download engine may need an update.
de Kein ladbares Format gefunden. Vielleicht muss die Download-Engine aktualisiert werden.
es No se encontró ningún formato descargable. Puede que haya que actualizar el motor de descarga.
fr Aucun format téléchargeable trouvé. Le moteur de téléchargement doit peut-être être mis à jour.
it Nessun formato scaricabile trovato. Forse il motore di download va aggiornato.
pl Nie znaleziono formatu do pobrania. Być może trzeba zaktualizować silnik pobierania.
pt Nenhum formato para baixar foi encontrado. Talvez seja preciso atualizar o motor de download.

= Nem sikerült feldolgozni a letöltött fájlt.
en The downloaded file could not be processed.
de Die geladene Datei konnte nicht verarbeitet werden.
es No se pudo procesar el archivo descargado.
fr Le fichier téléchargé n’a pas pu être traité.
it Impossibile elaborare il file scaricato.
pl Nie udało się przetworzyć pobranego pliku.
pt Não foi possível processar o arquivo baixado.

= A YouTube megváltozott – frissíteni kell a letöltőmotort.
en YouTube has changed – the download engine needs an update.
de YouTube hat sich geändert – die Download-Engine muss aktualisiert werden.
es YouTube ha cambiado: hay que actualizar el motor de descarga.
fr YouTube a changé – le moteur de téléchargement doit être mis à jour.
it YouTube è cambiato: il motore di download va aggiornato.
pl YouTube się zmienił – trzeba zaktualizować silnik pobierania.
pt O YouTube mudou – é preciso atualizar o motor de download.

= A letöltőmotor váratlanul leállt.
en The download engine stopped unexpectedly.
de Die Download-Engine wurde unerwartet beendet.
es El motor de descarga se detuvo inesperadamente.
fr Le moteur de téléchargement s’est arrêté de façon inattendue.
it Il motore di download si è interrotto in modo imprevisto.
pl Silnik pobierania nieoczekiwanie się zatrzymał.
pt O motor de download parou inesperadamente.

= Nem sikerült: {1}
en Failed: {1}
de Fehlgeschlagen: {1}
es Error: {1}
fr Échec : {1}
it Non riuscito: {1}
pl Niepowodzenie: {1}
pt Falhou: {1}

= Ez nem YouTube-link. Videó, lejátszási lista vagy csatorna címét illeszd be.
en This is not a YouTube link. Paste the address of a video, playlist or channel.
de Das ist kein YouTube-Link. Bitte die Adresse eines Videos, einer Playlist oder eines Kanals einfügen.
es Esto no es un enlace de YouTube. Pega la dirección de un vídeo, una lista o un canal.
fr Ce n’est pas un lien YouTube. Collez l’adresse d’une vidéo, d’une playlist ou d’une chaîne.
it Questo non è un link di YouTube. Incolla l’indirizzo di un video, una playlist o un canale.
pl To nie jest link do YouTube. Wklej adres filmu, playlisty lub kanału.
pt Este não é um link do YouTube. Cole o endereço de um vídeo, playlist ou canal.

= Ebből a YouTube-linkből nem derül ki, melyik videót, listát vagy csatornát töltsem le.
en This YouTube link does not say which video, playlist or channel to download.
de Aus diesem YouTube-Link geht nicht hervor, welches Video, welche Playlist oder welcher Kanal gemeint ist.
es Este enlace de YouTube no indica qué vídeo, lista o canal hay que descargar.
fr Ce lien YouTube n’indique pas quelle vidéo, playlist ou chaîne télécharger.
it Da questo link di YouTube non si capisce quale video, playlist o canale scaricare.
pl Z tego linku do YouTube nie wynika, który film, playlistę lub kanał pobrać.
pt Este link do YouTube não indica qual vídeo, playlist ou canal baixar.

= Ez a személyes listád (Megnézendő vagy Kedvelt videók), ami csak bejelentkezve érhető el, ezért nem tölthető le.
en This is your personal list (Watch later or Liked videos). It is only available when signed in, so it cannot be downloaded.
de Das ist eine persönliche Liste („Später ansehen“ oder „Videos, die ich mag“). Sie ist nur angemeldet verfügbar und kann nicht geladen werden.
es Es tu lista personal (Ver más tarde o Vídeos que me gustan). Solo está disponible con la sesión iniciada, así que no se puede descargar.
fr C’est votre liste personnelle (À regarder plus tard ou Vidéos « J’aime »). Elle n’est accessible qu’en étant connecté et ne peut donc pas être téléchargée.
it È la tua lista personale (Guarda più tardi o Video piaciuti). È disponibile solo dopo l’accesso, quindi non si può scaricare.
pl To lista osobista (Do obejrzenia lub Filmy, które mi się podobają). Jest dostępna tylko po zalogowaniu, więc nie można jej pobrać.
pt Esta é a sua lista pessoal (Assistir mais tarde ou Vídeos marcados com Gostei). Ela só fica disponível com login, por isso não pode ser baixada.

= Legjobb elérhető
en Best available
de Beste verfügbare
es La mejor disponible
fr Meilleure disponible
it Migliore disponibile
pl Najlepsza dostępna
pt Melhor disponível

= Legfeljebb 4K (2160p)
en Up to 4K (2160p)
de Bis 4K (2160p)
es Hasta 4K (2160p)
fr Jusqu’à 4K (2160p)
it Fino a 4K (2160p)
pl Do 4K (2160p)
pt Até 4K (2160p)

= Legfeljebb 1440p
en Up to 1440p
de Bis 1440p
es Hasta 1440p
fr Jusqu’à 1440p
it Fino a 1440p
pl Do 1440p
pt Até 1440p

= Legfeljebb 1080p
en Up to 1080p
de Bis 1080p
es Hasta 1080p
fr Jusqu’à 1080p
it Fino a 1080p
pl Do 1080p
pt Até 1080p

= Legfeljebb 720p
en Up to 720p
de Bis 720p
es Hasta 720p
fr Jusqu’à 720p
it Fino a 720p
pl Do 720p
pt Até 720p

= QuickTime-barát (H.264, max. 1080p)
en For QuickTime (H.264, max. 1080p)
de Für QuickTime (H.264, max. 1080p)
es Para QuickTime (H.264, máx. 1080p)
fr Pour QuickTime (H.264, max. 1080p)
it Per QuickTime (H.264, max 1080p)
pl Dla QuickTime (H.264, maks. 1080p)
pt Para QuickTime (H.264, máx. 1080p)

= Legjobb elérhető (eredeti hang)
en Best available (original audio)
de Beste verfügbare (Originalton)
es La mejor disponible (audio original)
fr Meilleure disponible (son d’origine)
it Migliore disponibile (audio originale)
pl Najlepszy dostępny (oryginalny dźwięk)
pt Melhor disponível (áudio original)

= M4A (iPhone, Zene app)
en M4A (iPhone, Music app)
de M4A (iPhone, Musik-App)
es M4A (iPhone, app Música)
fr M4A (iPhone, app Musique)
it M4A (iPhone, app Musica)
pl M4A (iPhone, aplikacja Muzyka)
pt M4A (iPhone, app Música)

= MP3 (bármilyen lejátszó)
en MP3 (any player)
de MP3 (jeder Player)
es MP3 (cualquier reproductor)
fr MP3 (tous les lecteurs)
it MP3 (qualsiasi lettore)
pl MP3 (dowolny odtwarzacz)
pt MP3 (qualquer player)

= legjobb minőség
en best quality
de beste Qualität
es la mejor calidad
fr meilleure qualité
it qualità migliore
pl najlepsza jakość
pt melhor qualidade

= max. {1}
en up to {1}
de max. {1}
es máx. {1}
fr max. {1}
it max {1}
pl maks. {1}
pt máx. {1}

= QuickTime-barát
en for QuickTime
de für QuickTime
es para QuickTime
fr pour QuickTime
it per QuickTime
pl dla QuickTime
pt para QuickTime

= csak hang
en audio only
de nur Audio
es solo audio
fr audio seul
it solo audio
pl tylko dźwięk
pt só áudio

= csak hang ({1})
en audio only ({1})
de nur Audio ({1})
es solo audio ({1})
fr audio seul ({1})
it solo audio ({1})
pl tylko dźwięk ({1})
pt só áudio ({1})

= Videók
en Videos
de Videos
es Vídeos
fr Vidéos
it Video
pl Filmy
pt Vídeos

= Shorts
en Shorts
de Shorts
es Shorts
fr Shorts
it Shorts
pl Shorts
pt Shorts

= Élő adások
en Live streams
de Livestreams
es Directos
fr Directs
it Dirette
pl Transmisje na żywo
pt Transmissões ao vivo
"""#
}
