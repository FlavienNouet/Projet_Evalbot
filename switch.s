	AREA    |.text|, CODE, READONLY

;--------------------------------------------------
; REGISTRES POUR SWITCHES
;--------------------------------------------------
SYSCTL_PERIPH_GPIO EQU 0x400FE108   ; registre pour activer l'horloge GPIO
GPIO_PORTD_BASE    EQU 0x40007000   ; adresse de base Port D

GPIO_O_DEN         EQU 0x0000051C   ; activer Digital Enable 
GPIO_I_PUR         EQU 0x00000510   ; activer PullUp Resistor 

;--------------------------------------------------
; BROCHES SWITCH
;--------------------------------------------------
BROCHE6            EQU 0x40   ; Switch 1 = Broche 6 = 0100 0000
BROCHE7            EQU 0x80   ; Switch 2 = Broche 7 = 1000 0000
BROCHE6_7          EQU 0xC0   ; Switch 1 & 2		= 1100 0000

	EXPORT SWITCH_INIT		; fonction accessible pour nos fichiers 
	EXPORT READ_SWITCH1
	EXPORT READ_SWITCH2

;--------------------------------------------------
; INITIALISATION DES SWITCHES
;--------------------------------------------------
SWITCH_INIT
	; activer l'horloge Port D
	ldr r12, = SYSCTL_PERIPH_GPIO	;charge le registre de l'horloge dans r12
	ldr r0, [r12]					;lit la valeur actuelle dans R0
	ORR r0, r0, #0x08   ; active l'horloge du port D = bit 3
	str r0, [r12]		; applique le changement

	; petit délai pour stabiliser l'accès aux registres
	nop
	nop
	nop

	; activer pull-up sur BROCHE6 et BROCHE7
	ldr r11, = GPIO_PORTD_BASE + GPIO_I_PUR
	ldr r0, [r11]							; lit la valeure actuelle
	ORR r0, r0, #BROCHE6_7					; met bit 6 et 7 a 1 => Pull-up
	str r0, [r11]							; applique le changement

	; activer Digital Enable sur BROCHE6 et BROCHE7
	ldr r11, = GPIO_PORTD_BASE + GPIO_O_DEN
	ldr r0, [r11]							; lit la valeure actuelle
	ORR r0, r0, #BROCHE6_7					; rend les broches 6 / 7 utilisables => Digital Enable
	str r0, [r11]							; applique le changement

	; préparer adresses des switches pour lecture
	ldr r11, = GPIO_PORTD_BASE + (BROCHE6<<2)  ; R11 va lire unquement le switch 1
	ldr r12, = GPIO_PORTD_BASE + (BROCHE7<<2)  ; R11 va lire unquement le switch 2

	BX LR

;--------------------------------------------------
; LECTURE DU SWITCH 1 => BROCHE 6
;--------------------------------------------------
READ_SWITCH1
	ldr r11, = GPIO_PORTD_BASE + (BROCHE6<<2)  ; adresse DATA Switch 1
	ldr r5, [r11]                              ; lire état de r11 et le stock dans r5
	cmp r5, #0x00                              ; comparer à 0 => "flags"
	BX LR

;--------------------------------------------------
; LECTURE DU SWITCH 2 => BROCHE 7
;--------------------------------------------------
READ_SWITCH2
	ldr r12, = GPIO_PORTD_BASE + (BROCHE7<<2)  ; adresse DATA Switch 2
	ldr r5, [r12]                              ; lire état de r12 et stock dans r5
	cmp r5, #0x00                              ; comparer à 0 => si r5 = 0 alors le flag Z est activé
	BX LR


    NOP      
    NOP      
    END      
