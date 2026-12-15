"use client"

import { HeaderScreen } from "@/src/components/headerScreen"
import { Tabs, TabsContent, TabsList, TabsTrigger } from "@/src/components/ui/tabs"
import { useSettlementScreen } from "../hooks/useSettlementScreen"
import { MembersTable } from "./MembersTable"
import { MonthNavigator } from "./MonthNavigator"
import { PaymentDialog } from "./PaymentDialog"
import { SettlementHistory } from "./SettlementHistory"
import { SettlementSummary } from "./SettlementSummary"

export const SettlementScreen = () => {
	const {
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
	} = useSettlementScreen()

	return (
		<section className="mx-auto flex w-full max-w-7xl flex-col gap-4 sm:gap-6">
			<div className="flex flex-col gap-4 lg:flex-row lg:items-end lg:justify-between">
				<HeaderScreen
					title="Acertos"
					subtitle="Veja quem deve a quem e registre os pagamentos entre os membros."
				/>

				<MonthNavigator month={month} start={balance?.settlement_start} onChange={changeMonth} />
			</div>

			{error && <p className="text-sm text-destructive">Não foi possível carregar o saldo.</p>}
			{loading && <div className="h-40 animate-pulse rounded-xl bg-muted" />}

			{balance && (
				<Tabs defaultValue="balance" className="gap-4 sm:gap-6">
					<TabsList>
						<TabsTrigger value="balance">Saldo</TabsTrigger>
						<TabsTrigger value="history">Histórico</TabsTrigger>
					</TabsList>

					<TabsContent value="balance" className="flex flex-col gap-4 sm:gap-6">
						<SettlementSummary balance={balance} userId={user.id} onPay={openPayment} />
						<MembersTable members={balance.members} />
					</TabsContent>

					<TabsContent value="history">
						<SettlementHistory
							month={month}
							members={balance.members}
							canCancel={canCancel}
							refresh={refresh}
							onChanged={reload}
						/>
					</TabsContent>
				</Tabs>
			)}

			{open && balance && (
				<PaymentDialog
					userId={user.id}
					month={month}
					balance={balance}
					initialReceiver={payTo}
					onClose={closePayment}
					onSuccess={reload}
				/>
			)}
		</section>
	)
}
