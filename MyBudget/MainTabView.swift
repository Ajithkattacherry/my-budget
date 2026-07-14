//
//  MainTabView.swift
//  MyBudget
//
//  Created by Ajith Antony on 11/29/25.
//

import SwiftUI
import SwiftData

struct MainTabView: View {
    var body: some View {
        TabView {
            DashboardView()
                .tabItem {
                    Label("Dashboard", systemImage: "house.fill")
                }
            
            TransactionsListView()
                .tabItem {
                    Label("Transactions", systemImage: "list.bullet")
                }
            
            ChartsView()
                .tabItem {
                    Label("Charts", systemImage: "chart.pie.fill")
                }
        }
    }
}

#Preview {
    MainTabView()
        .modelContainer(for: Transaction.self, inMemory: true)
}

