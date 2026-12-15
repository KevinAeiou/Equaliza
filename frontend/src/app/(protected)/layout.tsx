"use client"

import { AuthenticatedRoute } from "@/src/components/auth/AuthenticatedRoute"
import { HeaderApp } from "@/src/components/headerApp"
import { useAuth } from "@/src/components/providers/AuthProvider"
import { FiltersProvider } from "@/src/components/providers/FiltersProvider"

export default function ProtectedLayout({
	children,
}: {
	children: React.ReactNode
}) {
	const { user } = useAuth()

	return (
		<main className="flex h-screen flex-col bg-muted/30">
			<AuthenticatedRoute>
				<FiltersProvider key={user.current_family?.id}>
					<HeaderApp />

					<div className="flex-1 overflow-auto px-4 py-6 sm:px-8">
						{children}
					</div>
				</FiltersProvider>
			</AuthenticatedRoute>
		</main>
	)
}