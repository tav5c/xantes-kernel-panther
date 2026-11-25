// SPDX-License-Identifier: GPL-2.0
/*
 * Force fast charge for USB SDP sources.
 *
 * Originally by Chad Froebel (legacy sysfs toggle) and engstk (power supply
 * hooks for the Pixel 6). The sysfs knob is kept identical so existing scripts
 * and the Sauce module can drive it:
 *
 *   echo 0 > /sys/kernel/fast_charge/force_fast_charge   (disable, default)
 *   echo 1 > /sys/kernel/fast_charge/force_fast_charge   (report SDP as CDP)
 *
 * Reporting an SDP charger as CDP raises the current ceiling the charger IC
 * enforces on a standard USB port (500 mA -> 900 mA). USB-PD, PPS and the
 * crDroid charging control path are untouched: they carry their own supply
 * types and never consult this flag.
 */

#include <linux/kobject.h>
#include <linux/module.h>
#include <linux/string.h>
#include <linux/sysfs.h>

bool force_fast_charge;
EXPORT_SYMBOL_GPL(force_fast_charge);

static ssize_t force_fast_charge_show(struct kobject *kobj,
				      struct kobj_attribute *attr, char *buf)
{
	return sysfs_emit(buf, "%d\n", force_fast_charge);
}

static ssize_t force_fast_charge_store(struct kobject *kobj,
				       struct kobj_attribute *attr,
				       const char *buf, size_t count)
{
	bool val;

	if (kstrtobool(buf, &val))
		return -EINVAL;

	force_fast_charge = val;
	return count;
}

static struct kobj_attribute force_fast_charge_attribute =
	__ATTR(force_fast_charge, 0644, force_fast_charge_show,
	       force_fast_charge_store);

static struct attribute *attrs[] = {
	&force_fast_charge_attribute.attr,
	NULL,
};

static struct attribute_group attr_group = {
	.attrs = attrs,
};

static struct kobject *force_fast_charge_kobj;

static int __init force_fast_charge_init(void)
{
	int retval;

	force_fast_charge_kobj = kobject_create_and_add("fast_charge",
							kernel_kobj);
	if (!force_fast_charge_kobj)
		return -ENOMEM;

	retval = sysfs_create_group(force_fast_charge_kobj, &attr_group);
	if (retval)
		kobject_put(force_fast_charge_kobj);

	return retval;
}
device_initcall(force_fast_charge_init);
