		AREA    |.text|, CODE, READONLY
 
;--------------------------------------------------
; REGISTRES POUR LES LEDS
;--------------------------------------------------
SYSCTL_PERIPH_GPIO EQU		0x400FE108	; active clock GPIO

GPIO_PORTF_BASE		EQU		0x40025000	; adresse du port F

GPIO_O_DIR   		EQU 	0x00000400  ; registre de direction => 0= Entrée, 1= Sortie
GPIO_O_DR2R   		EQU 	0x00000500  ; GPIO 2-mA => puissance courant
GPIO_O_DEN  		EQU 	0x0000051C 	; Digital Enable 
GPIO_I_PUR   		EQU 	0x00000510

;--------------------------------------------------
; BROCHES UTILISEES 
;--------------------------------------------------
BROCHE4				EQU		0x10		; led1 = 0001 0000
BROCHE5				EQU		0x20		; led2 = 0010 0000
BROCHE4_5			EQU		0x30		; led1 & led2 sur broche 4 et 5 = 0011 0000 
		
		EXPORT	LEDS_INIT
		EXPORT  LEDS_ON
		EXPORT  LEDS_OFF
		EXPORT  LEDS_SWITCH
		EXPORT 	LED4_ON
		EXPORT  LED5_ON
		
			
LEDS_INIT

;--------------------------------------------------
; ACTIVE HORLOGE PORT F
;--------------------------------------------------
		ldr r10, = SYSCTL_PERIPH_GPIO  	; charge les GPIO 
		ldr	r5, [r10]					; lit la valeure du registre
        ORR r5, r5, #0x00000020  		; bit 5 à 1 (0x20 = 100000 en binaire) = activer Port F
        str r5, [r10]					; enregistre la modif 
		
		nop
		nop	   
		nop

        ldr r10, = GPIO_PORTF_BASE+GPIO_O_DIR	; charge le registre de direction
		ldr r5, [r10]							
        orr r5, r5, #BROCHE4_5 					; met les bits 4 et 5 à 1 => Sortie
        str r5, [r10]							; enregistre les modifs = les leds recoivent du courant
		
		ldr r10, = GPIO_PORTF_BASE+GPIO_O_DEN   ; charge digital enable
		ldr r5, [r10]
        orr r5, r5, #BROCHE4_5		
        str r5, [r10]							; les broches peuvent gérer 0 et 1
		
		ldr r10, = GPIO_PORTF_BASE+GPIO_O_DR2R	; choix de l'intensite de sortie (2mA)
		ldr r5, [r10]
        orr r5, r5, #BROCHE4_5					; configure les broches pour recevoir 2Ma
        str r5, [r10]							
		

		
		BX LR ; quitte et retourne au main


;--------------------------------------------------
; ALLUMER LES LEDS
;--------------------------------------------------
LEDS_ON
		ldr r10, = GPIO_PORTF_BASE + (BROCHE4_5<<2) ; adresse qui cible les broches 4 et 5
        ldr r0, = BROCHE4_5							; met la valeure 0x30 dans R0
		STR r0, [r10]								; ecrit 1 sur les broches => allume les leds 
		BX LR
	
;--------------------------------------------------
; ETEINDRE LES LEDS
;--------------------------------------------------	
LEDS_OFF
		ldr r10, = GPIO_PORTF_BASE + (BROCHE4_5<<2)
        mov r0, #0x00 								; met 0 dans r0
		STR r0, [r10]								; ecrit 0 sur les broches => eteint les leds
		BX LR
	
;--------------------------------------------------
; ALLUMER LES DEUX LEDS
;--------------------------------------------------	
LEDS_SWITCH
		ldr r10, = GPIO_PORTF_BASE + (BROCHE4_5<<2) 
		ldr r0, [r10]								; lire etat des leds = 0 ou 1 ?
		EOR r0, r0, #0x30 ; BROCHE4_5				; = XOR = Ou exclusif = inverse l'etat des bits 4 et 5
		STR r0, [r10]								; enregistre l'état
		BX LR

;--------------------------------------------------
; ALLUMER LA LEDS 4
;--------------------------------------------------	
LED4_ON
		ldr r10, = GPIO_PORTF_BASE + (BROCHE4_5<<2) ; adresse qui controle les deux LEDS
		ldr r0, = BROCHE4							; Valeur 0x10 (Bit 4=1, Bit 5=0)
		STR r0, [r10]								; Allume la 4 et éteint la 5
		BX LR

;--------------------------------------------------
; ALLUMER LA LEDS 5
;--------------------------------------------------	
LED5_ON
		ldr r10, = GPIO_PORTF_BASE + (BROCHE4_5<<2)
		ldr r0, = BROCHE5							; Valeur 0x20 (Bit 4=0, Bit 5=1)
		STR r0, [r10]								; Allume la 5 et éteint la 4
		BX LR

		NOP
		NOP		
		END 