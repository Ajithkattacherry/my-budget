//
//  Transaction.swift
//  MyBudget
//
//  Created by Ajith Antony on 11/29/25.
//

import Foundation
import SwiftData

enum TransactionType: String, Codable, CaseIterable {
    case income = "Income"
    case expense = "Expense"
}

enum ExpenseCategory: String, Codable, CaseIterable {
    case food = "Food"
    case transportation = "Transportation"
    case shopping = "Shopping"
    case entertainment = "Entertainment"
    case bills = "Bills"
    case healthcare = "Healthcare"
    case education = "Education"
    case other = "Other"
}

@Model
final class Transaction {
    var id: UUID
    var amount: Double
    var type: String // TransactionType as String for SwiftData
    var category: String // ExpenseCategory as String for SwiftData
    var note: String
    var date: Date
    
    init(amount: Double, type: TransactionType, category: ExpenseCategory, note: String, date: Date) {
        self.id = UUID()
        self.amount = amount
        self.type = type.rawValue
        self.category = category.rawValue
        self.note = note
        self.date = date
    }
    
    var transactionType: TransactionType {
        get { TransactionType(rawValue: type) ?? .expense }
        set { type = newValue.rawValue }
    }
    
    var expenseCategory: ExpenseCategory {
        get { ExpenseCategory(rawValue: category) ?? .other }
        set { category = newValue.rawValue }
    }
}

