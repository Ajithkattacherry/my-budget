//
//  DataHelper.swift
//  MyBudget
//
//  Created by Ajith Antony on 11/29/25.
//

import Foundation
import SwiftData

/// Helper class to demonstrate how to programmatically add and load transactions
class DataHelper {
    
    /// Add a transaction programmatically
    /// - Parameters:
    ///   - modelContext: The SwiftData model context
    ///   - amount: Transaction amount
    ///   - type: Income or Expense
    ///   - category: Expense category (only used for expenses)
    ///   - note: Optional note
    ///   - date: Transaction date
    static func addTransaction(
        to modelContext: ModelContext,
        amount: Double,
        type: TransactionType,
        category: ExpenseCategory = .other,
        note: String = "",
        date: Date = Date()
    ) {
        let transaction = Transaction(
            amount: amount,
            type: type,
            category: category,
            note: note,
            date: date
        )
        modelContext.insert(transaction)
    }
    
    /// Load all transactions from the model context
    /// - Parameter modelContext: The SwiftData model context
    /// - Returns: Array of all transactions
    static func loadAllTransactions(from modelContext: ModelContext) -> [Transaction] {
        let descriptor = FetchDescriptor<Transaction>(
            sortBy: [SortDescriptor(\.date, order: .reverse)]
        )
        return (try? modelContext.fetch(descriptor)) ?? []
    }
    
    /// Load transactions filtered by type
    /// - Parameters:
    ///   - modelContext: The SwiftData model context
    ///   - type: Transaction type to filter by
    /// - Returns: Array of filtered transactions
    static func loadTransactions(
        from modelContext: ModelContext,
        type: TransactionType
    ) -> [Transaction] {
        let descriptor = FetchDescriptor<Transaction>(
            predicate: #Predicate<Transaction> { transaction in
                transaction.type == type.rawValue
            },
            sortBy: [SortDescriptor(\.date, order: .reverse)]
        )
        return (try? modelContext.fetch(descriptor)) ?? []
    }
    
    /// Load transactions for a specific month
    /// - Parameters:
    ///   - modelContext: The SwiftData model context
    ///   - month: Date representing the month
    /// - Returns: Array of transactions for that month
    static func loadTransactions(
        from modelContext: ModelContext,
        forMonth month: Date
    ) -> [Transaction] {
        let calendar = Calendar.current
        guard let startOfMonth = calendar.dateInterval(of: .month, for: month)?.start,
              let endOfMonth = calendar.dateInterval(of: .month, for: month)?.end else {
            return []
        }
        
        let descriptor = FetchDescriptor<Transaction>(
            predicate: #Predicate<Transaction> { transaction in
                transaction.date >= startOfMonth && transaction.date < endOfMonth
            },
            sortBy: [SortDescriptor(\.date, order: .reverse)]
        )
        return (try? modelContext.fetch(descriptor)) ?? []
    }
    
    /// Add sample data for testing/demo purposes
    static func addSampleData(to modelContext: ModelContext) {
        let calendar = Calendar.current
        let now = Date()
        
        // Add some income for current month
        addTransaction(
            to: modelContext,
            amount: 5000.0,
            type: .income,
            note: "Salary",
            date: calendar.date(byAdding: .day, value: -5, to: now) ?? now
        )
        
        addTransaction(
            to: modelContext,
            amount: 500.0,
            type: .income,
            note: "Freelance Work",
            date: calendar.date(byAdding: .day, value: -10, to: now) ?? now
        )
        
        // Add expenses for current month
        addTransaction(
            to: modelContext,
            amount: 1200.0,
            type: .expense,
            category: .bills,
            note: "Rent",
            date: calendar.date(byAdding: .day, value: -1, to: now) ?? now
        )
        
        addTransaction(
            to: modelContext,
            amount: 350.0,
            type: .expense,
            category: .food,
            note: "Groceries",
            date: calendar.date(byAdding: .day, value: -3, to: now) ?? now
        )
        
        addTransaction(
            to: modelContext,
            amount: 150.0,
            type: .expense,
            category: .transportation,
            note: "Gas",
            date: calendar.date(byAdding: .day, value: -7, to: now) ?? now
        )
        
        addTransaction(
            to: modelContext,
            amount: 80.0,
            type: .expense,
            category: .entertainment,
            note: "Movie tickets",
            date: calendar.date(byAdding: .day, value: -2, to: now) ?? now
        )
        
        addTransaction(
            to: modelContext,
            amount: 200.0,
            type: .expense,
            category: .shopping,
            note: "New clothes",
            date: calendar.date(byAdding: .day, value: -4, to: now) ?? now
        )
        
        // Add some data for previous month
        if let lastMonth = calendar.date(byAdding: .month, value: -1, to: now) {
            addTransaction(
                to: modelContext,
                amount: 5000.0,
                type: .income,
                note: "Salary",
                date: lastMonth
            )
            
            addTransaction(
                to: modelContext,
                amount: 1200.0,
                type: .expense,
                category: .bills,
                note: "Rent",
                date: lastMonth
            )
            
            addTransaction(
                to: modelContext,
                amount: 400.0,
                type: .expense,
                category: .food,
                note: "Groceries",
                date: lastMonth
            )
        }
        
        try? modelContext.save()
    }
}

