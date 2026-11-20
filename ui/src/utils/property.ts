export type PropertyImage = {
	label: string
	url: string
}

function parseImages(value: unknown): unknown {
	if (typeof value !== 'string') return value

	const trimmed = value.trim()
	if (!trimmed) return []

	if (trimmed.startsWith('[') || trimmed.startsWith('{')) {
		try {
			return JSON.parse(trimmed)
		} catch {
			return [{ label: '', url: trimmed }]
		}
	}

	return [{ label: '', url: trimmed }]
}

export function normalizeImages(value: unknown): PropertyImage[] {
	const parsed = parseImages(value)
	const values = Array.isArray(parsed) ? parsed : parsed ? [parsed] : []

	return values
		.map((image: any) => {
			if (typeof image === 'string') {
				return { label: '', url: image.trim() }
			}

			return {
				label: String(image?.label ?? image?.name ?? ''),
				url: String(image?.url ?? image?.src ?? '').trim(),
			}
		})
		.filter((image) => /^(https?:\/\/|realtor-photo:photo_\d+_\d+$)/i.test(image.url))
}

export function normalizeProperty(property: any): any {
	if (!property || typeof property !== 'object') return property

	return {
		...property,
		extra_imgs: normalizeImages(property.extra_imgs ?? property.imgs),
	}
}

export function getShellImages(shells: any, shell: string): PropertyImage[] {
	return normalizeImages(shells?.[shell]?.imgs)
}

export function getPropertyImages(property: any, shells: any): PropertyImage[] {
	return [
		...normalizeImages(property?.extra_imgs),
		...getShellImages(shells, property?.shell),
	]
}

export function getPropertyPreview(property: any, shells: any): string {
	return (
		normalizeImages(property?.extra_imgs)[0]?.url ??
		getShellImages(shells, property?.shell)[0]?.url ??
		'images/property-card-img.png'
	)
}