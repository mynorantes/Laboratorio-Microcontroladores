//UNIVERSIDAD DEL VALLE DE GUATEMALA
//IE2023: PROGRAMACI?N DE MICROCONTROLADORES
//Post_Laboratorio1.asm
//AUTOR: Mynor Eduardo Orantes Gonzalez
//PROYECTO: Contadores binarios de 4 bits y sumador
//HARDWARE: ATMEGA328P


.INCLUDE "M328PDEF.INC"

.CSEG						
.ORG 0X00
	RJMP SETUP				//Salta a Setup

//STACK POINTER SPL SPH
LDI R16, LOW(RAMEND)		//Inicializa el stackpointer
OUT SPL, R16
LDI R17, HIGH(RAMEND)
OUT SPH, R17				


SETUP:
	LDI R16, (1 << CLKPCE)	//Habilita el cambio del prescaler 
	STS CLKPR, R16

	LDI R16, 0X04			//16MHz / 16	//Exige trabajar a esta frecuencia
	STS CLKPR, R16			//FREC: 1MHz


	//ENCREASE BUTTON AND CARRY LED
	LDI R16, 0x1F			//PC0 - PC4 COMO INPUT CON PULL-UP INTERNO
	OUT PORTC, R16			//GUARDA CONFIGURACION DE PORT, DEFAULT, INPUTS (0)

	LDI R16, 0x20
	OUT DDRC, R16			//TODO PC0 - PC4 COMO INPUT, Y PC5 COMO OUTPUT (LED CARRY)

	//LEDS
	LDI R16, 0x3F			//Contador 1	//SET PB0 - PB3 
	OUT DDRB, R16			//SET PB4 - PB5 COMO RESULTADO DEL SUMADOR

	LDI R17, 0xFC			//SET PD2 - PD5 COMO OUTPUT
	OUT DDRD, R17			//SET PD6 - PD7 COMO RESULTADO DEL SUMADOR
	
	//SET EL VALOR A MOSTRAR
	LDI R19, 0x00			//cONTADOR 1
	LDI R20, 0x00			//CONTADOR 2
	LDI R23, 0x00			//contador 2 desplazado
	LDI R25, 0x00			//Resultado de la suma


LOOP:
    CPI R18, 1
    BREQ SHOW_RESULT		//Si est? en modo resultado, no tocar contadores

    CALL COUNTER1
    CALL COUNTER2			//Actualiza ambos contadores

    SBIS PINC, PC4			//PC4 = 1 ? no presionado
    RJMP DO_SUM
    RJMP LOOP


DO_SUM:
    CALL DELAYBOUNCE		//Aplica antirrebote
    CALL ADITION			//Suma los contadores
    CALL ADDER				//Muestra el resultado
    LDI R18, 1				//Activar latch
    RJMP LOOP


SHOW_RESULT:
    SBIS PINC, PC4			//espera a que presiones otra vez
    RJMP CLEAR_RESULT		//Mantiene visible el resultado
    RJMP LOOP


CLEAR_RESULT:
    CALL DELAYBOUNCE		//Sale del modo resultado de la suma
    LDI R18, 0				//volver a modo contadores
    RJMP LOOP				



;*****SUBROUTINES*****
COUNTER1:
	IN R16, PINC			//Lee el registro de portC
	SBRS R16, PC0			//Lee PC0, INCREASE, Si es 1 salta a la siguiente instruccion
	RJMP INCREASE1			//CALL INCREASE

	IN R17, PINC
	SBRS R17, PC1			//Lee PC1, DECREASE, Si es 1 salta a la siguiente instruccion
	RJMP DECREASE1			//CALL DECREASE

	IN   R26, PORTB         //leer estado actual del puerto
	ANDI R26, 0b11110000    //limpiar PB0?PB3 (solo bits del contador)
	OR   R26, R19           //insertar valor del contador
	OUT  PORTB, R26         //escribir sin tocar el sumador
	RET

COUNTER2:
	IN R21, PINC			//Lee el registro de portC
	SBRS R21, PC2			//Lee PC0, INCREASE, Si es 1 salta a la siguiente instruccion
	RJMP INCREASE2			//CALL INCREASE

	IN R22, PINC			//Leer el estado actual del puerto
	SBRS R22, PC3			//Lee PC1, DECREASE, Si es 1 salta a la siguiente instruccion
	RJMP DECREASE2			//CALL DECREASE

	IN   R26, PORTD
	ANDI R26, 0b11000011     //limpia PD2?PD5
	OR   R26, R23            //insertar contador 2
	OUT  PORTD, R26
	RET

DELAYBOUNCE:				//Subrutina ANTIRREBOTE
	LDI R16, 255			//INTRODUCE UN RETARDO // Contador interno del retardo
	LDI R17, 255			//Contador ecterno, crea un retardo mas largo
	
	DELAY:					//Bucle de Retardo
		DEC R16				//Decrementa en 1 el registro en R16
		BRNE DELAY			//Si R16 no es cero, vuelve a la etiqueta de DELAY
		DEC R17				//Cuando R16 llega a cero, R17 decrementa
		BRNE DELAY			//Si R17 no es cero, vuelve al bucle Delay
		RET

INCREASE1:
	CPI R19, 15				//Compara el valor del contador 1 con 15
	BREQ END_INC1			//Si R19 es igual a 15, salta a END_INC1 //EVITA QUE SE DESBORDE EL CONTADOR
	INC R19					//Incrementa el contador

WAIT_REL_INC1:				//Para incrementar una valor a la vez //ONE SHOT
    SBIS PINC, PC0			//Espera a que PC0 vuelva a 1 (bot?n suelto)
    RJMP WAIT_REL_INC1
END_INC1:					//**Salida de la Subrutina**
	RET

DECREASE1:					
	CPI R19, 0				//Compara el contador con cero
	BREQ END_DEC1			//Si el contador es cero, ya no se decrementa
	DEC R19					//Decrementa el contador en 1

WAIT_RELEASE1:				//ONE SHOT
    SBIS PINC, PC1			//Espera a que PC1 = 1 (bot?n suelto)
    RJMP WAIT_RELEASE1
END_DEC1:
	RET	

INCREASE2:					
	CPI R20, 15				//Compara el valor del contador 1 con 15
	BREQ END_INC2			//Si R20 es igual a 15, salta y evita el desbordamiento
	INC R20					//Incrementa el contador
	CALL SHIFTL				//Subrutina SHIFTL acomoda el valor del contador en los bits correctos 

WAIT_REL_INC2:				//ONE SHOT
    SBIS PINC, PC2			//Espera a que PC2 se libere
    RJMP WAIT_REL_INC2
END_INC2:
	RET

DECREASE2:					
	CPI R20, 0				//Compara el contador con cero
	BREQ END_DEC2			//Si el contador es cero, ya no se decrementa
	DEC R20					//Decrementa el contador en 1
	CALL SHIFTL				//Actualiza el valor desplazado del contador

WAIT_REL_DEC2:				//ONE SHOT
    SBIS PINC, PC3			//Espera a que PC3 se libere
    RJMP WAIT_REL_DEC2
END_DEC2:
	RET

SHIFTL:						//Subrutina de desplazamiento
	MOV R23, R20			//Copia el valor de R20 a R23
	LSL R23					//Desplaza R23 un bit a la izquierda
	LSL R23					//Desplaza OTRO bit a la izquierda a R23 //Contador alineado a PD2-PD5
	RET

ADITION:					//Subrutina de SUMA
	CLC						//Limpiar carry antes de la suma //Garantiza una suma correcta
	MOV R25, R20			//Copia el valor de R20 a R25
	ADC R25, R19			//Suma el valor del contador 1 R19 al contenido de R25 //El resultado queda en R25
	RET

ADDER:						//Subrutina Visualizacion de resultado
	//BIT0
	SBRC R25, 0				//Si el Bit es cero, APAGA EL LED
	SBI PORTD, PD6			
	SBRS R25, 0				//Si el Bit es 1, ENCIENDE EL LED
	CBI PORTD, PD6			

	//BIT1
	SBRC R25, 1				//Si el Bit es cero, APAGA EL LED
	SBI PORTD, PD7			
	SBRS R25, 1				//Si el Bit es 1, ENCIENDE EL LED
	CBI PORTD, PD7			

	//BIT2
	SBRC R25, 2				//Si el Bit es cero, APAGA EL LED
	SBI PORTB, PB5			
	SBRS R25, 2				//Si el Bit es 1, ENCIENDE EL LED
	CBI PORTB, PB5			

	//BIT3
	SBRC R25, 3				//Si el Bit es cero, APAGA EL LED
	SBI PORTB, PB4			
	SBRS R25, 3				//Si el Bit es 1, ENCIENDE EL LED
	CBI PORTB, PB4			

	//CARRY BIT
	SBRC R25, 4				//Si la suma excede 4 bits, se enciende LED Carry
	SBI PORTC, PC5			//SET PC5
	SBRS R25, 4				
	CBI PORTC, PC5			//Clear PC5

	RET