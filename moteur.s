;--------------------------------------------------
; CONFIGURATION DES MOTEURS
;--------------------------------------------------

GPIO_0		EQU	0x1		; Broche 0 => signal vitesse
GPIO_1		EQU	0x2		; Broche 1 => sens rotation
GPIO_2		EQU	0x4		; Broche 2 => freinage
GPIO_5		EQU	0x20	; Broche 5 => puissance vitesse 12V

SYSCTL_RCGC0	EQU	0x400FE100 ; horloge pwm => broche 0
SYSCTL_RCGC2	EQU	0x400FE108 ; horloge des ports GPIO


;--------------------------------------------------
; CONFIGURATION MOTEUR DROIT
;--------------------------------------------------
PORTD_BASE		EQU	0x40007000 		 ; adresse port D
GPIODATA_D		EQU	PORTD_BASE
GPIODIR_D		EQU	PORTD_BASE+0x400 ; direction 0 / 1
GPIODR2R_D		EQU	PORTD_BASE+0x500 ; courant à 2mA
GPIODEN_D		EQU	PORTD_BASE+0x51C ; digital enable
GPIOPCTL_D		EQU	PORTD_BASE+0x52C ; port control
GPIOAFSEL_D		EQU	PORTD_BASE+0x420 ; active pwm

;--------------------------------------------------
; CONFIGURATION MOTEUR GAUCHE
;--------------------------------------------------
PORTH_BASE		EQU	0x40027000		; adresse port H
GPIODATA_H		EQU	PORTH_BASE
GPIODIR_H		EQU	PORTH_BASE+0x400
GPIODR2R_H		EQU	PORTH_BASE+0x500
GPIODEN_H		EQU	PORTH_BASE+0x51C
GPIOPCTL_H		EQU	PORTH_BASE+0x52C
GPIOAFSEL_H		EQU	PORTH_BASE+0x420


;--------------------------------------------------
; CONFIGURATION PWM => allumer / eteindre moteur
;--------------------------------------------------
PWM_BASE		EQU	0x040028000		; adresse PWM
PWMENABLE		EQU	PWM_BASE+0x008	; envoyer / couper signal vers les broches

;--------------------------------------------------
; CONFIGURATION PWM 0 = moteur droit et PWM 1 = moteur gauche
;--------------------------------------------------
PWM0CTL			EQU	PWM_BASE+0x040	
PWM0LOAD		EQU	PWM_BASE+0x050
PWM0CMPA		EQU	PWM_BASE+0x058
PWM0CMPB		EQU	PWM_BASE+0x05C
PWM0GENA		EQU	PWM_BASE+0x060
PWM0GENB		EQU	PWM_BASE+0x064

PWM1CTL			EQU	PWM_BASE+0x080
PWM1LOAD		EQU	PWM_BASE+0x090
PWM1CMPA		EQU	PWM_BASE+0x098
PWM1CMPB		EQU	PWM_BASE+0x09C
PWM1GENA		EQU	PWM_BASE+0x0A0
PWM1GENB		EQU	PWM_BASE+0x0A4

VITESSE_DEFAULT	EQU 0x192 ; vitesse par defaut
VITESSE_FORCING EQU 0x152




	AREA |.text|, CODE, READONLY
	ENTRY

	EXPORT MOTEUR_INIT
	EXPORT MOTEUR_DROIT_ON
	EXPORT MOTEUR_DROIT_OFF
	EXPORT MOTEUR_DROIT_AVANT
	EXPORT MOTEUR_DROIT_ARRIERE
	EXPORT MOTEUR_DROIT_INVERSE
	EXPORT MOTEUR_GAUCHE_ON
	EXPORT MOTEUR_GAUCHE_OFF
	EXPORT MOTEUR_GAUCHE_AVANT
	EXPORT MOTEUR_GAUCHE_ARRIERE
	EXPORT MOTEUR_GAUCHE_INVERSE
	EXPORT SET_VITESSE_DEFAULT
	EXPORT SET_VITESSE_FORCING

;--------------------------------------------------
; INITIALISATION DES MOTEURS
;--------------------------------------------------
MOTEUR_INIT
	; Activer clock PWM
	ldr r6, = SYSCTL_RCGC0
	ldr r0, [r6]
	ORR r0, r0, #0x00100000  ; bit20 = PWM clock ON
	str r0, [r6]			 ; stocke la réponse, PWM est alimenté

	; Activer clock GPIO Port D (moteur droit)
	ldr r6, = SYSCTL_RCGC2	 ; charge l'adresse du clock GPIO
	ldr r0, [r6]
	ORR r0, r0, #0x08		 ; bit 3 à 1 => activer Port D
	str r0, [r6]			 ; broches port D OK

	; Activer clock GPIO Port H (moteur gauche)
	ldr r6, = SYSCTL_RCGC2
	ldr r0, [r6]
	ORR r0, r0, #0x80		 ; bit 7 à 1 => activer Port H
	str r0, [r6]			 ; broches port H OK 

	nop
	nop
	nop

	;--------------------------------------------------
	; ROLE DES BROCHES MOTEURS 
	;--------------------------------------------------
	
	; --- Configuration du rôle des broches (Port Control) ---
	ldr r6, = GPIOPCTL_D       ; charge PCTL du Port D
	mov r0, #0x01              ; Valeur 1 : sélectionne la fonction "PWM" pour les broches du Port D
	str r0, [r6]               ; PD0 et PD1 sont liés sur  PWM

	ldr r6, = GPIOPCTL_H       ; Charge PCTL du Port H
	mov r0, #0x02              ; Valeur 2 : sélectionne la fonction "PWM" pour les broches du Port H
	str r0, [r6]               ; PH0 et PH1 sont liés sur  PWM

	; --- Activation des fonctions alternées (AFSEL) ---
	ldr r6, = GPIOAFSEL_D      ; charge AFSEL du port D
	ldr r0, [r6]  
	ORR r0, r0, #0x01          ; active le bit 0 : plus ON/OFF => role précis
	str r0, [r6]           	   ; resultat : la broche PD0 deconnecté du mode simple => signal PWM

	ldr r6, = GPIOAFSEL_H      ; charge AFSEL du port H
	ldr r0, [r6]               
	ORR r0, r0, #0x01         
	str r0, [r6]               ; Applique : la broche PH0 est maintenant en mode PWM

	;--------------------------------------------------
	; Config PWM moteur droit (PWM0/1)
	;--------------------------------------------------
	ldr r6, = PWM0CTL
	mov r0, #2  				; acceleration progressive
	str r0, [r6]

	ldr r6, = PWM0GENA
	mov r0, #0x0B0 				; config genA => créer la vitesse
	str r0, [r6]

	ldr r6, = PWM0GENB
	mov r0, #0x0B00 			; config GenB
	str r0, [r6]

	ldr r6, = PWM0LOAD			; taille du réservoir
	mov r0, #0x1F4
	str r0, [r6]

	ldr r6, = PWM0CMPA			; accelerateur
	mov r0, #VITESSE_DEFAULT
	str r0, [r6]

	ldr r6, = PWM0CMPB
	mov r0, #0x1F4
	str r0, [r6]

	ldr r6, = PWM0CTL
	ldr r0, [r6]
	ORR r0, r0, #0x07  			; clé de "contact" => envoie le courant au moteur 
	str r0, [r6]

	;--------------------------------------------------
	; Config PWM moteur gauche (PWM2/3)
	;--------------------------------------------------
	ldr r6, = PWM1CTL			; commentaire similaire au moteur droit
	mov r0, #2
	str r0, [r6]

	ldr r6, = PWM1GENA
	mov r0, #0x0B0
	str r0, [r6]

	ldr r6, = PWM1GENB
	mov r0, #0x0B00
	str r0, [r6]

	ldr r6, = PWM1LOAD
	mov r0, #0x1F4
	str r0, [r6]

	ldr r6, = PWM1CMPA
	mov r0, #VITESSE_DEFAULT
	str r0, [r6]

	ldr r6, = PWM1CMPB
	mov r0, #0x1F4
	str r0, [r6]

	ldr r6, = PWM1CTL
	ldr r0, [r6]
	ORR r0, r0, #0x07
	str r0, [r6]

	;--------------------------------------------------
	; Config GPIO Port D (moteur droit)
	;--------------------------------------------------
	ldr r6, = GPIODIR_D						; charge port D
	ldr r0, [r6]							; leture
	ORR r0, #GPIO_0+GPIO_1+GPIO_2+GPIO_5	; met les bits 0 1 2 5 à 1 => Sortie
	str r0, [r6]							; le courant peut sortir par les moteurs

	ldr r6, = GPIODR2R_D					; registre de puissance
	ldr r0, [r6]
	ORR r0, #GPIO_0+GPIO_1+GPIO_2+GPIO_5	; courant 2mA
	str r0, [r6]

	ldr r6, = GPIODEN_D						; registre digital enable
	ldr r0, [r6]
	ORR r0, #GPIO_0+GPIO_1+GPIO_2+GPIO_5
	str r0, [r6]

	ldr r6, =(GPIODATA_D + ((GPIO_0+GPIO_1+GPIO_2+GPIO_5)<<2))
	mov r0, #(GPIO_2+GPIO_5) 
	str r0, [r6]							; le moteur a du courant 

	;--------------------------------------------------
	; Config GPIO Port H (moteur gauche)
	;--------------------------------------------------
	ldr r6, = GPIODIR_H
	mov r0, #0x03
	str r0, [r6]

	ldr r6, = GPIODR2R_H
	mov r0, #0x03
	str r0, [r6]

	ldr r6, = GPIODEN_H
	mov r0, #0x03
	str r0, [r6]

	ldr r6, =(GPIODATA_H + (GPIO_1<<2))
	mov r0, #0x02  ; direction moteur gauche
	str r0, [r6]

	BX LR

;--------------------------------------------------
; ACTIVATION / DESACTIVATION PWM
;--------------------------------------------------
MOTEUR_DROIT_ON
	ldr r6, = PWMENABLE
	ldr r0, [r6]
	ORR r0, #0x01 ; active PWM0 => bit 0 à 1
	str r0, [r6]  ; moteur droit commence a tourner
	BX LR

MOTEUR_DROIT_OFF
	ldr r6, = PWMENABLE
	ldr r0, [r6]
	AND r0, #0x0E ; désactive PWM0 => bit 0 à 0
	str r0, [r6]  ; moteur droit s'arrete
	BX LR

MOTEUR_GAUCHE_ON
	ldr r6, = PWMENABLE
	ldr r0, [r6]
	ORR r0, #0x04 ; active PWM2 => bit 2 a 1
	str r0, [r6]  ; moteur gauche commence a tourner
	BX LR

MOTEUR_GAUCHE_OFF
	ldr r6, = PWMENABLE
	ldr r0, [r6]
	AND r0, #0x0B ; désactive PWM2 => bit 2 a 1
	str r0, [r6]  ; moteur gauche s'arrete
	BX LR

;--------------------------------------------------
; DIRECTION DES MOTEURS
;--------------------------------------------------

; --- Marche ARRIÈRE (Moteur Droit) ---
MOTEUR_DROIT_ARRIERE
	ldr r6, =(GPIODATA_D + (GPIO_1<<2)) ; PD1
	mov r0, #0		; signal a 0
	str r0, [r6]	; envoie ordre au moteur
	BX LR


; --- Marche AVANT (Moteur Droit) ---
MOTEUR_DROIT_AVANT
	ldr r6, =(GPIODATA_D + (GPIO_1<<2)) ; PD1
	mov r0, #2		; signal a 1
	str r0, [r6]
	BX LR

; --- Marche ARRIÈRE (Moteur Gauche) ---
MOTEUR_GAUCHE_ARRIERE
	ldr r6, =(GPIODATA_H + (GPIO_1<<2)) ; PH1
	mov r0, #2
	str r0, [r6]
	BX LR

; --- Marche AVANT (Moteur Gauche) ---
MOTEUR_GAUCHE_AVANT
	ldr r6, =(GPIODATA_H + (GPIO_1<<2)) ; PH1
	mov r0, #0
	str r0, [r6]
	BX LR

; --- INVERSER le sens (Moteur Droit) ---
MOTEUR_DROIT_INVERSE
	ldr r6, =(GPIODATA_D + (GPIO_1<<2)) ; PH1
	ldr r1, [r6]
	EOR r0, r1, #GPIO_1  ; XOR; 1 devient 0 et inversement
	str r0, [r6]
	BX LR

; --- INVERSER le sens (Moteur Gauche) ---
MOTEUR_GAUCHE_INVERSE
	ldr r6, =(GPIODATA_H + (GPIO_1<<2))
	ldr r1, [r6]
	EOR r0, r1, #GPIO_1
	str r0, [r6]
	BX LR

;--------------------------------------------------
; VITESSE DES MOTEURS
;--------------------------------------------------
SET_VITESSE_DEFAULT			; vitesse par défaut
	ldr r6, = PWM0CMPA		; on vise le moteur droit
	mov r0, #VITESSE_DEFAULT ; on charge la valeur par défaut
	str r0, [r6]

	ldr r6, = PWM1CMPA		; on vise le moteur gauche
	mov r0, #VITESSE_DEFAULT
	str r0, [r6]
	BX LR

SET_VITESSE_FORCING
	ldr r6, = PWM0CMPA		; moteur droit 
	mov r0, #VITESSE_FORCING ; on charge la valeur "rapide"
	str r0, [r6]			; on applique l'accélératon a droite

	ldr r6, = PWM1CMPA		; moteur gauche
	mov r0, #VITESSE_FORCING
	str r0, [r6]			; on applique l'accélératon a gauche
	BX LR

	END
