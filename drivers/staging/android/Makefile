# SPDX-License-Identifier: GPL-2.0
ccflags-y += -I$(src)			# needed for trace events

obj-$(CONFIG_ASHMEM_C)			+= ashmem.o
obj-$(CONFIG_ASHMEM_RUST)		+= ashmem_rust.o
# The Rust driver in this tree is ashmem.rs + ashmem_exports.c, so the
# composite object must name those, not the pre-rename ashmem_rust*.o files.
ashmem_rust-objs += ashmem.o ashmem_exports.o
