import { FinanceEntryType, SelectOption } from "@/src/types"
import { toast } from "sonner"
import { ExportFormat } from "../infra/finance"
import { useSearchParams } from "next/navigation"
import { useCallback, useEffect, useMemo, useState } from "react"
import { FormFinanceFilterSchemaType } from "../schemas/filter.schema"
import { useSharedFilters } from "@/src/components/providers/FiltersProvider"
import { FinanceService } from "../services/financial.service"
import { useDashboardCategories } from "../../dashboard/hooks/useDashboardCategories"


export const useFinanceScreen = () => {
	const [open, setOpen] = useState<boolean>(false)
	const [financeId, setFinanceId] = useState<number | undefined>(undefined)
	const searchParams = useSearchParams()
	const [type, setType] = useState<FinanceEntryType>(
		searchParams.get("type") === "INCOME" ? "INCOME" : "EXPENSE"
	)
	const [refresh, setRefresh] = useState<number>(0)
	const [showFilter, setShowFilter] = useState<boolean>(false)
	const { filters: shared, setFilters: setShared } = useSharedFilters()

	// Nomes das categorias para as etiquetas de filtros ativos.
	const { categories, categoryOptions } = useDashboardCategories()

	const typeCategoryIds = useMemo(
		() => new Set(categories.filter((category) => category.type === type).map((category) => category.id)),
		[categories, type]
	)

	const filters = useMemo(
		() => categories.length
			? { ...shared, categories: shared.categories.filter((id) => typeCategoryIds.has(id)) }
			: shared,
		[shared, categories.length, typeCategoryIds]
	)

	const setFilters = useCallback(
		(next: FormFinanceFilterSchemaType) =>
			setShared((current) => ({
				...next,
				categories: [
					...current.categories.filter((id) => !typeCategoryIds.has(id)),
					...next.categories,
				],
			})),
		[setShared, typeCategoryIds]
	)

	// Nomes dos membros para as etiquetas de filtros ativos.
	const [memberOptions, setMemberOptions] = useState<SelectOption<number>[]>([])

	useEffect(() => {
		FinanceService.listMembers()
			.then((members) =>
				setMemberOptions(members.map((member) => ({ label: member.name, value: member.id })))
			)
			.catch(() => setMemberOptions([]))
	}, [])

	const handleTypeChange = (value: FinanceEntryType) => {
		setType(value)
	}

	const [exporting, setExporting] = useState<boolean>(false)

	const handleExport = async (exportFormat: ExportFormat) => {
		setExporting(true)

		try {
			await FinanceService.export(type, filters, exportFormat)
		} catch (error) {
			toast.error(error instanceof Error ? error.message : "Não foi possível exportar.")
		} finally {
			setExporting(false)
		}
	}

	return {
		exporting, handleExport,
		type,
		open, setOpen,
		refresh, setRefresh,
		financeId, setFinanceId,
		showFilter, setShowFilter,
		filters, setFilters,
		handleTypeChange,
		categoryOptions,
		memberOptions,
	}
}