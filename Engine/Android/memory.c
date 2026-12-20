// Give each replaceable block an HVF allocation at the VMM's stable host address.
#include <Hypervisor/Hypervisor.h>
#include <mach/mach.h>
#include <mach/mach_vm.h>

int replace_ram(void *dst, size_t size) {
    void *src = NULL;
    if (hv_vm_allocate(&src, size, 0) != HV_SUCCESS) return -1;
    mach_vm_address_t addr = (mach_vm_address_t)dst;
    vm_prot_t current = 0, maximum = 0;
    kern_return_t result = mach_vm_remap(mach_task_self(), &addr, size, 0,
        VM_FLAGS_FIXED | VM_FLAGS_OVERWRITE, mach_task_self(), (mach_vm_address_t)src,
        FALSE, &current, &maximum, VM_INHERIT_NONE);
    hv_vm_deallocate(src, size);
    return result == KERN_SUCCESS ? 0 : -1;
}
