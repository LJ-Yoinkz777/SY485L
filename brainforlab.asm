; This line tells NASM to start the code at address 0x100, which is
; required for .COM executables in MS-DOS.
ORG 0x100

; Entry point of the program
start:
    ; DOS function 09h: Display string
    ; AH = 09h
    ; DX = offset of string to display (terminated by '$')
    mov ah, 0x09
    mov dx, msg
    int 0x21

    ; CLI: Clear Interrupts (Disable interrupts)
    ; This is often done before changing interrupt vectors to prevent
    ; an interrupt from firing while the vector is in an inconsistent state.
    cli

    ; DOS function 35h: Get Interrupt Vector
    ; AX = 350Dh (Get vector for interrupt 0x13, the disk interrupt)
    int 0x21
    ; After INT 0x21, BX will contain the offset and ES will contain the segment
    ; of the old INT 0x13 handler.

    ; Store the old INT 0x13 handler's offset and segment
    mov [old_int13_off], bx
    mov [old_int13_seg], es

    ; Set up the new interrupt handler (our 'new_int13' routine)
    ; DX = offset of our new handler
    mov dx, new_int13
    ; AX = 250Dh (Set vector for interrupt 0x13)
    mov ax, 0x250D
    int 0x21

    ; STI: Set Interrupts (Enable interrupts)
    ; Re-enable interrupts after changing the vector.
    sti

    ; DOS function 01h: Read character from stdin
    ; This will wait for a key press.
    mov ah, 0x01
    int 0x21

    ; DOS function 20h: Terminate Program
    ; This exits the program and returns control to DOS.
    int 0x20

; Our new Interrupt 0x13 handler
new_int13:
    ; Save AX and DX registers on the stack, as interrupt handlers should
    ; preserve the state of registers they use.
    push ax
    push dx

    ; BIOS function 0Eh: Teletype Output
    ; AH = 0Eh
    ; AL = character to display (ASCII value of '.')
    ; This will print a '.' to the screen on every disk access.
    mov ah, 0x0E
    mov al, '.'
    int 0x10

    ; Restore DX and AX registers from the stack
    pop dx
    pop ax

    ; Jump to the original INT 0x13 handler
    ; This ensures that the original disk operation still proceeds.
    ; JMP FAR [memory_location] takes the segment and offset from the
    ; memory location to perform a far jump.
    jmp far [old_int13_ptr]

; Data Segment (Variables)

; old_int13_off: Double Word (2 bytes) to store the offset of the original INT 0x13 handler
old_int13_off: dw 0

; old_int13_seg: Double Word (2 bytes) to store the segment of the original INT 0x13 handler
old_int13_seg: dw 0

; old_int13_ptr: Double Word (4 bytes) to store the full far pointer (segment:offset)
; This line is crucial for NASM. Instead of two separate DWORDS then a single DWORDS,
; you define it as a single DWORD where you will later store the segment and offset.
; A far pointer is segment:offset.
; You store `old_int13_seg` in the segment part and `old_int13_off` in the offset part.
; The common way to define a far pointer storage in NASM is using DD,
; or manually filling it after retrieving the segment and offset.
; Given your earlier code, it implies storing BX and ES into the respective DWs.
; For the JMP FAR instruction, NASM will correctly use the values from `old_int13_off` and `old_int13_seg`.
; The `dw 0, 0` was correct for NASM, but it's more common to just have `dd 0` or similar
; to define a 4-byte space for the far pointer that will be dynamically filled.
; The way your original code assigns to `old_int13_off` and `old_int13_seg`
; and then jumps to `[old_int13_ptr]` relies on the assembler knowing how to combine them.
; In NASM, this is implicitly handled by the `jmp far [address]` instruction if the address
; points to two consecutive DWs (offset then segment).
; So, your original `dw 0, 0` for `old_int13_ptr` is actually fine for NASM,
; assuming NASM correctly maps `old_int13_off` and `old_int13_seg` to form this.
; However, a more explicit definition for a far pointer storage would be:
old_int13_ptr: dd 0 ; Define a double word (4 bytes) to hold the far pointer (offset:segment)
                     ; The 'dd 0' reserves 4 bytes. The code will then fill it.

; The message string. 'db' defines bytes. The '$' is a DOS string terminator.
msg db 'Brain virus simulation running.$'
