; Adresse du serveur proposée par le menu réseau : hôte:port, 47 caractères au plus.
; Lettres majuscules, chiffres, point, tiret et deux-points.
	section	donnees,data
adresse_defaut:
	dc.b	"192.168.1.20:6464",0
	even
	section	code,code
