;UNIVERSIDAD DEL VALLE DE GUATEMALA
;IE2023: PROGRAMACIÓN DE MICROCONTROLADORES
;PreLab1.asm
;AUTOR: Mynor Eduardo Orantes Gonzalez
;PROYECTO: Contador binario de 4 bits
;HARDWARE: ATMEGA328P
; Created: 1/2/2026 12:57:00 PM

.INCLUDE "M328PDEF.INC"
.CSEG
.ORG 0X00

;STACK POINTER SPL SPH
LDI R16, LOW(RAMEND)				//Carga en R16 la parte baja de la direccion final de RAM
OUT SPL, R16						//Carga el valor bajo del stack pointer
LDI R17, HIGH(RAMEND)				//Carga la parte alta de la direccion final de RAM
OUT SPH, R17						//Carga la parte alta del stack pointer

SETUP:
	LDI R16, (1 << CLKPCE)			//Carga en R16 el bit CLKPCE
	STS CLKPR, R16					//Autoriza prescaler

	LDI R16, 0X03					//16MHz Division entre 8
	STS CLKPR, R16					//Frec: 2MHz

;ENCREASE BUTTON AND CARRY LED
	LDI R16, 0x1F					//Activa pull-up interno PC0-PC4	//0x1F=0001 1111
	OUT PORTC, R16					//Valores en PortC

	LDI R16, 0x20					//0xf20 = 0010 0000					//PC5 sera Output
	OUT DDRC, R16					//PC0 - PC4 como INPUT; y PC5 como OUTPUT

;LEDS
	LDI R16, 0x3F					//0x3F= 0011 1111
	OUT DDRB, R16					//SET PB0 - PB5 como OUTPUT
	
	LDI R19, 0X00					//R19 almacena el valor del contador


LOOP:
	IN R16, PINC					//Lee el registro de PORTC
	SBRS R16, PC0					//Si lee PC0 = 0 ejecuta; Si lee PC0 = 1 Salta la siguiente instruccion
	RJMP INCREASE					

	IN R17, PINC					//Vuelve a leer PORTC
	SBRS R17, PC1					//Lee PC1, Decrementa, Si es 1 Salta la instruccion
	RJMP DECREASE					//Presionado = Decrementa
	
	OUT PORTB, R19					//Muestra el valor del contador en los LEDS
	RJMP LOOP						


;*****SUBRUTINAS*****
DELAYBOUNCE:
	LDI R16, 0						//Inicia contadores
	LDI R17, 0
	DELAY:
		DEC R16						//Bucle interno de retardo
		BRNE DELAY					//Si R16 no es 0 RETORNA a DELAY
		DEC R17						//Bucle externo de retardo
		BRNE DELAY
	
	SBIS PINC, (PC1 & PC0)			//Duda SBIS solo acepta un bit
	RJMP DELAYBOUNCE				//Si sigue presionado sigue esperando
	RJMP LOOP						//Retorna al programa principal

INCREASE:
	INC R19							//R19 para el contador; incrementa
	CPI R19, 15						//Compara con 15 (Maximo 4 bits)
	BREQ LOOP						//Si llega a 15, vuelve al loop
	RJMP DELAYBOUNCE				//antirebote

DECREASE:
	DEC R19							//Decrementa el contador
	CPI R19, 0						//Compara con 0
	BREQ LOOP						//Si llega a 0, vuelve al loop
	RJMP DELAYBOUNCE				//antirebote