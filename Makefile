NAME		= kernel.bin
ISO_NAME	= kfs.iso

BUILD		= build
KERNEL		= $(BUILD)/$(NAME)
ISO		= $(BUILD)/$(ISO_NAME)
ISO_ROOT	= $(BUILD)/iso
# The image turned in with the sources. Refresh it with `make image`.
IMAGE		= $(ISO_NAME)

# Toolchain. Override on the command line to use a cross-compiler, e.g.
#   make CC=i686-elf-gcc LD=i686-elf-ld
CC		= gcc
LD		= ld
AS		= nasm
GRUB_MKRESCUE	= grub-mkrescue
QEMU		= qemu-system-i386

CFLAGS		= -m32 -std=gnu99 -ffreestanding -fno-builtin -fno-stack-protector \
		  -fno-pie -nostdlib -nodefaultlibs -fno-omit-frame-pointer \
		  -Wall -Wextra -Werror -Iinclude
ASFLAGS		= -f elf32
LDFLAGS		= -m elf_i386 -T linker.ld -nostdlib

# Only the GRUB modules needed to find and boot the kernel from a CD, so the
# ISO stays far below the 10 MB limit. GRUB_DIR restricts the image to BIOS
# (i386-pc): where GRUB's EFI files are also installed, grub-mkrescue would
# otherwise build an EFI image too, which has no biosdisk module.
GRUB_DIR	= /usr/lib/grub/i386-pc
GRUB_MODULES	= multiboot normal iso9660 biosdisk
GRUB_FLAGS	= -d $(GRUB_DIR) --install-modules="$(GRUB_MODULES)" \
		  --locales="" --themes="" --fonts=""

C_SRCS		= src/kernel.c src/vga.c src/keyboard.c src/gdt.c src/stack.c \
		  src/idt.c src/panic.c src/pmm.c src/paging.c src/heap.c \
		  src/memory.c lib/string.c lib/printk.c
ASM_SRCS	= src/boot.s src/gdt_flush.s src/isr.s
HEADERS		= include/types.h include/vga.h include/string.h include/io.h \
		  include/stdarg.h include/printk.h include/keyboard.h \
		  include/gdt.h include/stack.h include/idt.h include/panic.h \
		  include/memory.h include/multiboot.h include/pmm.h \
		  include/paging.h include/heap.h

OBJS		= $(ASM_SRCS:%.s=$(BUILD)/%.o) $(C_SRCS:%.c=$(BUILD)/%.o)

all: $(KERNEL)

$(KERNEL): $(OBJS) linker.ld
	$(LD) $(LDFLAGS) -o $@ $(OBJS)

$(BUILD)/%.o: %.c $(HEADERS)
	@mkdir -p $(dir $@)
	$(CC) $(CFLAGS) -c $< -o $@

$(BUILD)/%.o: %.s
	@mkdir -p $(dir $@)
	$(AS) $(ASFLAGS) $< -o $@

iso: $(ISO)

$(ISO): $(KERNEL) grub.cfg
	@mkdir -p $(ISO_ROOT)/boot/grub
	cp $(KERNEL) $(ISO_ROOT)/boot/$(NAME)
	cp grub.cfg $(ISO_ROOT)/boot/grub/grub.cfg
	$(GRUB_MKRESCUE) $(GRUB_FLAGS) -o $@ $(ISO_ROOT)

# Copy the freshly built ISO over the one kept in the repository.
image: $(ISO)
	cp $(ISO) $(IMAGE)

# The emulated screen is drawn as text in the terminal. Quit with Esc, 2,
# then type "quit" in the QEMU monitor.
run: $(ISO)
	$(QEMU) -cdrom $(ISO) -display curses

clean:
	rm -rf $(BUILD)/src $(BUILD)/lib

fclean:
	rm -rf $(BUILD)

re: fclean all

.PHONY: all iso image run clean fclean re
