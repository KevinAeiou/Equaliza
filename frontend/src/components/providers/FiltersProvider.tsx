"use client"

import {
	createContext,
	useCallback,
	useContext,
	useMemo,
	useState,
} from "react"

import {
	FormFinanceFilterSchemaType,
	getDefaultValues,
} from "@/src/features/finance/schemas/filter.schema"

type FilterUpdate =
	| Partial<FormFinanceFilterSchemaType>
	| ((current: FormFinanceFilterSchemaType) => Partial<FormFinanceFilterSchemaType>)

interface FiltersContextType {
	filters: FormFinanceFilterSchemaType
	setFilters: (update: FilterUpdate) => void
}

const FiltersContext = createContext({} as FiltersContextType)

export const useSharedFilters = () => useContext(FiltersContext)

export function FiltersProvider({ children }: { children: React.ReactNode }) {
	const [filters, setState] = useState<FormFinanceFilterSchemaType>(getDefaultValues)

	const setFilters = useCallback((update: FilterUpdate) => {
		setState((current) => ({
			...current,
			...(typeof update === "function" ? update(current) : update),
		}))
	}, [])

	const value = useMemo(() => ({ filters, setFilters }), [filters, setFilters])

	return (
		<FiltersContext.Provider value={value}>
			{children}
		</FiltersContext.Provider>
	)
}
