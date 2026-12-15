import { useRouter, useSearchParams } from "next/navigation"
import { endOfMonth, format, parse, startOfMonth } from "date-fns"
import { useState } from "react"
import { useAuth } from "@/src/components/providers/AuthProvider"
import { useSharedFilters } from "@/src/components/providers/FiltersProvider"
import { UserRole } from "@/src/types"
import { PeriodType } from "../../dashboard/schemas/filters.schema"
import { currentMonth, isValidMonth } from "../utils"
import { useSettlementBalance } from "./useSettlementBalance"

export const useSettlementScreen = () => {
	const router = useRouter()
	const params = useSearchParams()
	const { user } = useAuth()

	const { filters, setFilters } = useSharedFilters()

	const queryMonth = params.get("month")
	const sharedMonth = format(filters.period.from, "yyyy-MM")
	const month = isValidMonth(queryMonth)
		? queryMonth
		: sharedMonth > currentMonth() ? currentMonth() : sharedMonth

	const [refresh, setRefresh] = useState(0)
	const [payTo, setPayTo] = useState<number | undefined>(() => {
		const pay = Number(params.get("pay"))

		return pay > 0 ? pay : undefined
	})
	const [open, setOpen] = useState(() => Number(params.get("pay")) > 0)

	const { balance, loading, error } = useSettlementBalance(month, refresh)

	const canCancel = user?.role === UserRole.OWNER || user?.role === UserRole.ADMIN

	const changeMonth = (value: string) => {
		const date = parse(value, "yyyy-MM", new Date())

		setFilters({
			type: PeriodType.MONTH,
			period: { from: startOfMonth(date), to: endOfMonth(date) },
		})

		router.replace(`/settlement?month=${value}`)
	}

	const openPayment = (receiver?: number) => {
		setPayTo(receiver)
		setOpen(true)
	}

	const closePayment = () => setOpen(false)

	const reload = () => setRefresh((value) => value + 1)

	return {
		user,
		month,
		refresh,
		payTo,
		open,
		balance, loading, error,
		canCancel,
		changeMonth,
		openPayment,
		closePayment,
		reload,
	}
}
