;===========================================================================
; CONFIGURATION POUR ARM COMPILER 6 (AC6)
;===========================================================================
    AREA    main, CODE, READONLY, ALIGN=2
    THUMB
    ENTRY
    EXPORT __main

    ;--------------------------------------------------
    ; IMPORTATION DES MODULES
    ;--------------------------------------------------
    IMPORT MOTEUR_INIT
    IMPORT MOTEUR_DROIT_ON
    IMPORT MOTEUR_DROIT_OFF
    IMPORT MOTEUR_DROIT_AVANT
    IMPORT MOTEUR_DROIT_ARRIERE
    IMPORT MOTEUR_GAUCHE_ON
    IMPORT MOTEUR_GAUCHE_OFF
    IMPORT MOTEUR_GAUCHE_AVANT
    IMPORT MOTEUR_GAUCHE_ARRIERE
    IMPORT SET_VITESSE_DEFAULT
    IMPORT SET_VITESSE_FORCING
    IMPORT BUMPERS_INIT
    IMPORT READ_BUMPER1
    IMPORT READ_BUMPER2
    IMPORT READ_BUMPERS
    IMPORT LEDS_INIT
    IMPORT LEDS_SWITCH
    IMPORT LEDS_ON
    IMPORT LEDS_OFF
    IMPORT LED5_ON
    IMPORT LED4_ON
    IMPORT SWITCH_INIT
    IMPORT READ_SWITCH1
    IMPORT READ_SWITCH2

;===========================================================
; PROGRAMME PRINCIPAL
;===========================================================
__main
    BL BUMPERS_INIT
    BL MOTEUR_INIT     
    BL LEDS_INIT
    BL SWITCH_INIT

    LDR r4, =5      
    MOV r7, #0      ; alternance des LEDS

MENU
    BL MOTEUR_GAUCHE_OFF ; les moteurs sont coupés au ON
    BL MOTEUR_DROIT_OFF
    BL LEDS_ON			 ; LEDS allumées = OK

MENU_LOOP
    BL READ_SWITCH1
    CMP r5, #0x00
    BEQ MODE_SPIRALE   ; si le switch 1 est cliqué => mode spirale
    
    BL READ_SWITCH2
    CMP r5, #0x00
    BEQ PLAY           ; si le switch 2 est cliqué => mode 	autonome
    
    B MENU_LOOP

;-----------------------------------------------------------
; MODE SPIRALE CROISSANTE
;-----------------------------------------------------------
MODE_SPIRALE
    BL LED5_ON
    BL MOTEUR_DROIT_ON
    BL MOTEUR_GAUCHE_ON
    BL MOTEUR_DROIT_AVANT
    BL MOTEUR_GAUCHE_AVANT
    BL SET_VITESSE_DEFAULT

    LDR r1, =0x40028098      ; vitesse moteur gauche
    LDR r3, =0x4002809C      
    MOV r2, #0x0400          ; valeur de départ
    MOV r8, #0x0400          
    MOV r6, #0x0100          ; limite vitesse max
    STR r2, [r1]			 ; vitesse moteur gauche s'adapte

SPIRALE_LOOP
    STR r8, [r3]
    BL WAIT_LED
    BL READ_BUMPERS			; utilisation bumpers 
    CMP r5, #0x00
    BEQ SPIRALE_STOP		; choc et arret

    SUBS r8, r8, #8			; augmente la vitesse du moteur droit
    CMP r8, r6
    BHI SPIRALE_LOOP
    MOV r8, #0x0400
    B SPIRALE_LOOP

SPIRALE_STOP
    BL MOTEUR_GAUCHE_OFF
    BL MOTEUR_DROIT_OFF
    BL LEDS_ON
    B MENU

;-----------------------------------------------------------
; MODE AUTONOME
;-----------------------------------------------------------
PAUSE
    BL MOTEUR_GAUCHE_OFF
    BL MOTEUR_DROIT_OFF
    BL LEDS_ON			;LEDS allumées = OK

PAUSE_LOOP
    BL READ_SWITCH1
    CMP r5, #0x00
    BEQ MENU
    BL READ_SWITCH2
    CMP r5, #0x00
    BEQ PLAY
    B PAUSE_LOOP

PLAY 
    BL MOTEUR_DROIT_ON   ; marche des moteurs
    BL MOTEUR_GAUCHE_ON
    BL MOTEUR_DROIT_AVANT ; droite + gauche = ligne droite
    BL MOTEUR_GAUCHE_AVANT

PLAY_LOOP
    CMP r7, #0			; valeur r7
    BEQ ALLUME_GAUCHE	; r7 = 0 => led gauche allumé

ALLUME_DROITE
    BL LEDS_OFF			; LEDS éteinte
    BL LED4_ON          ; LED 4 allumé
    MOV r7, #0          ; R7 => prochaine tour a gauche
    B CONTINUER_BOUCLE

ALLUME_GAUCHE
    BL LEDS_OFF
    BL LED5_ON         ; LED 5 allumé
    MOV r7, #1         ; R7 => prochaine tour a droite

CONTINUER_BOUCLE    
    BL WAIT_LED
    BL READ_BUMPERS       ; lit tous les bumpers
    BEQ COLISION_FRONTALE ; r5 = 0 => choc avant
    BL READ_BUMPER1
    BEQ ACTION_BUMPER1    ; r5 = 0 => choc gauche
    BL READ_BUMPER2
    BEQ ACTION_BUMPER2    ; r5 = 0 => choc droite
    BL READ_SWITCH2
    CMP r5, #0x00
    BEQ PAUSE
    B PLAY_LOOP

;-----------------------------------------------------------
; GESTION DES COLLISIONS AVEC CLIGNOTANTS 
;-----------------------------------------------------------
COLISION_FRONTALE
    SUBS r4, #1
    BEQ FORCING
    B ROTATION_DROITE  ; manoeuvre a droite 

FORCING
    BL SET_VITESSE_FORCING  ; vitesse maximum
    LDR r4, =5				
    BL CLIGNOTANT_DROIT 	; clignotant pret
    BL SET_VITESSE_DEFAULT  ; apres l'action , repasse a la vitesse de defaut
    BL READ_BUMPERS
    BEQ PAUSE
    B PLAY

ACTION_BUMPER1 ; Obstacle à gauche -> Tourne à droite
    LDR r4, =5
    B ROTATION_DROITE

ACTION_BUMPER2 ; Obstacle à droite -> Tourne à gauche
    LDR r4, =5
    B ROTATION_GAUCHE

ROTATION_DROITE
    BL LEGER_RECUL			; recul 
    BL LEDS_OFF				; eteint les leds
    BL MOTEUR_GAUCHE_AVANT  
    BL MOTEUR_DROIT_OFF		; tourne
    BL CLIGNOTANT_DROIT     ; clignotant ou il tourne
    BL LEDS_OFF				; eteint tous avant de repartir
    B PLAY

ROTATION_GAUCHE
    BL LEGER_RECUL
    BL LEDS_OFF
    BL MOTEUR_DROIT_AVANT
    BL MOTEUR_GAUCHE_OFF
    BL CLIGNOTANT_GAUCHE   
    BL LEDS_OFF
    B PLAY

;-----------------------------------------------------------
; GESTIONS DES CLIGNOTANTS
;-----------------------------------------------------------

CLIGNOTANT_DROIT
    PUSH {R1, R2, LR}	; sauvegarde des calculs
    MOV R2, #8          ; il va clignoter 8 fois             
LOOP_D
    BL LED4_ON          ; led droite ON   
    BL DELAY_CLIGNO
    BL LEDS_OFF         ; led droit OFF
    BL DELAY_CLIGNO
    SUBS R2, #1
    BNE LOOP_D
    POP {R1, R2, PC}	; on restaure tout et retour au code principal

CLIGNOTANT_GAUCHE
    PUSH {R1, R2, LR}   ; sauvegarde des calculs
    MOV R2, #8          ; il va clignoter 8 fois    
LOOP_G
    BL LED5_ON              
    BL DELAY_CLIGNO
    BL LEDS_OFF             
    BL DELAY_CLIGNO
    SUBS R2, #1
    BNE LOOP_G
    POP {R1, R2, PC}

DELAY_CLIGNO
    LDR R1, =0x1FFFFF
WAIT_C
    SUBS R1, #1
    BNE WAIT_C
    BX LR

;-----------------------------------------------------------
; AUTRES ROUTINES
;-----------------------------------------------------------
WAIT_LED
    LDR r1, =0xAFFFF
WAIT_LED_LOOP
    SUBS r1, #1
    BNE WAIT_LED_LOOP
    BX LR

LEGER_RECUL
    PUSH {LR}
    BL LEDS_ON
    BL MOTEUR_DROIT_ARRIERE
    BL MOTEUR_GAUCHE_ARRIERE
    LDR R1, =0xEFFFFF     
	
WAIT_RECUL
    SUBS R1, #1
    BNE WAIT_RECUL
    POP {PC} 
    BX LR

    ALIGN
    END