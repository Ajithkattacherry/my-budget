//
//  ChartsView.swift
//  MyBudget
//
//  Created by Ajith Antony on 11/29/25.
//

import SwiftUI
import SwiftData
import Charts

struct ChartsView: View {
    @Query(sort: \Transaction.date, order: .reverse) private var transactions: [Transaction]
    @State private var selectedMonth: Date = Date()
    @State private var showingAddTransaction = false
    
    private var currentMonthTransactions: [Transaction] {
        let calendar = Calendar.current
        return transactions.filter { transaction in
            calendar.isDate(transaction.date, equalTo: selectedMonth, toGranularity: .month)
        }
    }
    
    private var expenseTransactions: [Transaction] {
        currentMonthTransactions.filter { $0.transactionType == .expense }
    }
    
    private var expenseByCategory: [(category: String, amount: Double, color: Color)] {
        Dictionary(grouping: expenseTransactions, by: { $0.category })
            .map { (category: $0.key, amount: $0.value.reduce(0) { $0 + $1.amount }, color: colorForCategory($0.key)) }
            .sorted { $0.amount > $1.amount }
    }
    
    private var monthlyData: [(month: String, income: Double, expense: Double)] {
        let calendar = Calendar.current
        let grouped = Dictionary(grouping: transactions) { transaction in
            calendar.dateInterval(of: .month, for: transaction.date)?.start ?? transaction.date
        }
        
        return grouped.map { (date, transactions) in
            let income = transactions.filter { $0.transactionType == .income }.reduce(0) { $0 + $1.amount }
            let expense = transactions.filter { $0.transactionType == .expense }.reduce(0) { $0 + $1.amount }
            let formatter = DateFormatter()
            formatter.dateFormat = "MMM yyyy"
            return (month: formatter.string(from: date), income: income, expense: expense)
        }
        .sorted { $0.month < $1.month }
    }
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 24) {
                    // Month Selector
                    MonthPickerView(selectedMonth: $selectedMonth)
                    
                    // Pie Chart for Expenses
                    if !expenseByCategory.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Expenses by Category")
                                .font(.headline)
                                .padding(.horizontal)
                            
                            Chart(expenseByCategory, id: \.category) { item in
                                SectorMark(
                                    angle: .value("Amount", item.amount),
                                    innerRadius: .ratio(0.5),
                                    angularInset: 2
                                )
                                .foregroundStyle(item.color)
                                .annotation(position: .overlay) {
                                    if let firstAmount = expenseByCategory.first?.amount,
                                       item.amount > firstAmount * 0.1 {
                                        Text(formatCurrency(item.amount))
                                            .font(.caption2)
                                            .foregroundColor(.white)
                                    }
                                }
                            }
                            .frame(height: 300)
                            .padding()
                            .background(Color(.systemGray6))
                            .cornerRadius(12)
                            .padding(.horizontal)
                            
                            // Legend
                            VStack(alignment: .leading, spacing: 8) {
                                ForEach(expenseByCategory, id: \.category) { item in
                                    HStack {
                                        Circle()
                                            .fill(item.color)
                                            .frame(width: 12, height: 12)
                                        Text(item.category)
                                            .font(.subheadline)
                                        Spacer()
                                        Text(formatCurrency(item.amount))
                                            .font(.subheadline)
                                            .fontWeight(.medium)
                                    }
                                }
                            }
                            .padding()
                            .background(Color(.systemGray6))
                            .cornerRadius(12)
                            .padding(.horizontal)
                        }
                    } else {
                        VStack(spacing: 8) {
                            Image(systemName: "chart.pie")
                                .font(.system(size: 40))
                                .foregroundColor(.gray)
                            Text("No expense data for this month")
                                .foregroundColor(.gray)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 40)
                    }
                    
                    // Bar Chart for Monthly Cash Flow
                    if !monthlyData.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Monthly Cash Flow")
                                .font(.headline)
                                .padding(.horizontal)
                            
                            Chart {
                                ForEach(monthlyData, id: \.month) { data in
                                    BarMark(
                                        x: .value("Month", data.month),
                                        y: .value("Income", data.income)
                                    )
                                    .foregroundStyle(.green)
                                    .cornerRadius(4)
                                    
                                    BarMark(
                                        x: .value("Month", data.month),
                                        y: .value("Expense", -data.expense)
                                    )
                                    .foregroundStyle(.red)
                                    .cornerRadius(4)
                                }
                            }
                            .chartYAxis {
                                AxisMarks(position: .leading) { value in
                                    AxisGridLine()
                                    AxisValueLabel {
                                        if let doubleValue = value.as(Double.self) {
                                            Text(formatCurrency(abs(doubleValue)))
                                                .font(.caption2)
                                        }
                                    }
                                }
                            }
                            .chartXAxis {
                                AxisMarks { value in
                                    AxisGridLine()
                                    AxisValueLabel {
                                        if let stringValue = value.as(String.self) {
                                            Text(stringValue)
                                                .font(.caption2)
                                                .rotationEffect(.degrees(-45))
                                        }
                                    }
                                }
                            }
                            .frame(height: 300)
                            .padding()
                            .background(Color(.systemGray6))
                            .cornerRadius(12)
                            .padding(.horizontal)
                            
                            // Legend
                            HStack(spacing: 20) {
                                HStack(spacing: 8) {
                                    Rectangle()
                                        .fill(.green)
                                        .frame(width: 16, height: 16)
                                    Text("Income")
                                        .font(.subheadline)
                                }
                                
                                HStack(spacing: 8) {
                                    Rectangle()
                                        .fill(.red)
                                        .frame(width: 16, height: 16)
                                    Text("Expenses")
                                        .font(.subheadline)
                                }
                            }
                            .padding(.horizontal)
                        }
                    } else {
                        VStack(spacing: 8) {
                            Image(systemName: "chart.bar")
                                .font(.system(size: 40))
                                .foregroundColor(.gray)
                            Text("No transaction data available")
                                .foregroundColor(.gray)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 40)
                    }
                }
                .padding(.vertical)
            }
            .navigationTitle("Charts")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: {
                        showingAddTransaction = true
                    }) {
                        Image(systemName: "plus.circle.fill")
                            .font(.title2)
                    }
                }
            }
            .sheet(isPresented: $showingAddTransaction) {
                AddTransactionView()
            }
        }
    }
    
    private func formatCurrency(_ amount: Double) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = "USD"
        formatter.maximumFractionDigits = 0
        return formatter.string(from: NSNumber(value: amount)) ?? "$0"
    }
    
    private func colorForCategory(_ category: String) -> Color {
        let colors: [String: Color] = [
            "Food": .orange,
            "Transportation": .blue,
            "Shopping": .purple,
            "Entertainment": .pink,
            "Bills": .red,
            "Healthcare": .green,
            "Education": .cyan,
            "Other": .gray
        ]
        return colors[category] ?? .gray
    }
}

#Preview {
    ChartsView()
        .modelContainer(for: Transaction.self, inMemory: true)
}

