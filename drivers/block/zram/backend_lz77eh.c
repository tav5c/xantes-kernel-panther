// SPDX-License-Identifier: GPL-2.0-or-later

#include <linux/kernel.h>
#include <linux/mm.h>
#include <linux/vmalloc.h>
#include <linux/err.h>
#include <linux/eh.h>

#include "backend_lz77eh.h"

static inline struct page *zram_ptr_to_page(const void *ptr)
{
	return is_vmalloc_addr(ptr) ? vmalloc_to_page(ptr) : virt_to_page(ptr);
}

static void lz77eh_release_params(struct zcomp_params *params)
{
	if (params->drv_data) {
		eh_destroy(params->drv_data);
		params->drv_data = NULL;
	}
}

static int lz77eh_setup_params(struct zcomp_params *params)
{
	struct eh_device *eh_dev = eh_create(NULL);

	if (IS_ERR(eh_dev))
		return PTR_ERR(eh_dev);

	params->drv_data = eh_dev;
	return 0;
}

static int lz77eh_create(struct zcomp_params *params, struct zcomp_ctx *ctx)
{
	return 0;
}

static void lz77eh_destroy(struct zcomp_ctx *ctx)
{
}

static int lz77eh_compress(struct zcomp_params *params, struct zcomp_ctx *ctx,
			   struct zcomp_req *req)
{
	struct eh_device *eh_dev = params->drv_data;
	struct page *page = zram_ptr_to_page(req->src);
	unsigned int dst_len = req->dst_len;
	int ret;

	ret = eh_compress_page_sync(eh_dev, page, req->dst, &dst_len);
	if (!ret)
		req->dst_len = dst_len;
	return ret;
}

static int lz77eh_decompress(struct zcomp_params *params, struct zcomp_ctx *ctx,
			     struct zcomp_req *req)
{
	struct eh_device *eh_dev = params->drv_data;
	struct page *page = zram_ptr_to_page(req->dst);

	if (!req->src_len || req->src_len > PAGE_SIZE)
		return -EINVAL;

	return eh_decompress_page(eh_dev, (void *)req->src, req->src_len, page);
}

const struct zcomp_ops backend_lz77eh = {
	.compress	= lz77eh_compress,
	.decompress	= lz77eh_decompress,
	.create_ctx	= lz77eh_create,
	.destroy_ctx	= lz77eh_destroy,
	.setup_params	= lz77eh_setup_params,
	.release_params	= lz77eh_release_params,
	.name		= "lz77eh",
};
