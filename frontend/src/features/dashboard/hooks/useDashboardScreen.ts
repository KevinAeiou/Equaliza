import { format } from "date-fns"
import { useMemo, useState } from "react"
import { useSharedFilters } from "@/src/components/providers/FiltersProvider"
import { useDashboardCategories } from "./useDashboardCategories"
import { useDashboardCharts } from "./useDashboardCharts"
import { useDashboardInsights } from "./useDashboardInsights"
import { useDashboardTrend } from "./useDashboardTrend"

export const useDashboardScreen = () => {
	const [showFilters, setShowFilters] = useState<boolean>(false)
	const { filters: shared, setFilters } = useSharedFilters()

	const filters = useMemo(
		() => ({ type: shared.type, period: shared.period, categories: shared.categories }),
		[shared.type, shared.period, shared.categories]
	)

	const { categoryOptions, categoryGroups } = useDashboardCategories()
	const { chartData } = useDashboardCharts(filters)
	const { trend } = useDashboardTrend(filters)
	const { report: insights, error: insightsError, retry: retryInsights } = useDashboardInsights(filters)

	return {
		showFilters, setShowFilters,
		filters, setFilters,
		month: format(filters.period.from, "yyyy-MM"),
		categoryOptions,
		categoryGroups,
		chartData,
		trend,
		insights, insightsError, retryInsights,
	}
}
