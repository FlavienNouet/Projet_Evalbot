	AREA    |.text|, CODE, READONLY

;--------------------------------------------------
; REGISTRES POUR LES LEDS
;--------------------------------------------------
SYSCTL_PERIPH_GPIO  EQU		0x400FE108 ; active clock GPIO

GPIO_PORTE_BASE		EQU		0x40024000 ; adresse du port E
	
GPIO_O_DEN  		EQU 	0x0000051C ; Digital Enable
GPIO_I_PUR   		EQU 	0x00000510 ; Pull Up Resistor
	
;--------------------------------------------------
; BROCHES UTILISEES 
;--------------------------------------------------
BROCHE0             EQU     0x01		; Broche 0 = 0000 0001
BROCHE1             EQU     0x02        ; Broche 1 = 0000 0010
BROCHE0_1           EQU     0x03        ; Broche 0 et 1 = 0000 0011
	
	EXPORT BUMPERS_INIT
	EXPORT READ_BUMPER1
	EXPORT READ_BUMPER2
	EXPORT READ_BUMPERS

;--------------------------------------------------
; INITIALISE BUMPERS
;--------------------------------------------------
BUMPERS_INIT
	ldr r6, = SYSCTL_PERIPH_GPIO  			; charge les GPIO 
	mov r0, #0x10 							; Port E = 0x10
	str r0, [r6]							; active l'horloge
	
	nop
	nop
	nop
	
	; active la resistance 
	ldr r6, = GPIO_PORTE_BASE+GPIO_I_PUR    
	ldr r0, = BROCHE0_1						; cible broche 0 et 1 
	str r0, [r6]							; applique le Pull-Up Resistor
	
	; active digital enable
	ldr r6, = GPIO_PORTE_BASE+GPIO_O_DEN   
	ldr r0, = BROCHE0_1	
	str r0, [r6]							; broches capables de lire 0 ou 1
	
	ldr r9, = GPIO_PORTE_BASE + (BROCHE0<<2)
	ldr r8, = GPIO_PORTE_BASE + (BROCHE1<<2)
	
	BX LR

;--------------------------------------------------
; LECTURE BUMPER 1
;--------------------------------------------------
READ_BUMPER1
	
	ldr r9, = GPIO_PORTE_BASE + (BROCHE0<<2) ; adresse broche 0
	ldr r5, [r9]							 ; lit l'état (R5 = 0 si touché, 1 si libre)
	cmp r5,#0x00							 ; compare à 0 (Flag Z=1 si contact détecté)
	BX LR

;--------------------------------------------------
; LECTURE BUMPER 2
;--------------------------------------------------
READ_BUMPER2
	
	ldr r8, = GPIO_PORTE_BASE + (BROCHE1<<2) ; adresse broche 1
	ldr r5, [r8]
	cmp r5,#0x00
	BX LR

;--------------------------------------------------
; LECTURE BUMPER 1 et 2
;--------------------------------------------------
READ_BUMPERS

	ldr r8, = GPIO_PORTE_BASE + (BROCHE0_1<<2) ; adresse broche 0 et 1 ensemble
	ldr r5, [r8]							   ; r5 contiendra 0x00 si les DEUX sont touchés
	cmp r5,#0x00
	BX LR

	NOP
	NOP
	END