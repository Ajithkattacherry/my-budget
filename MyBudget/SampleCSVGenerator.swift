//
//  SampleCSVGenerator.swift
//  MyBudget
//
//  Created by Ajith Antony on 11/29/25.
//

import Foundation

/// Helper to generate sample CSV files for testing
class SampleCSVGenerator {
    
    /// Generate a sample CSV file content
    /// - Returns: CSV content as string
    static func generateSampleCSV() -> String {
        let calendar = Calendar.current
        let now = Date()
        
        var csv = "Date,Description,Debit,Credit\n"
        
        // Add some income
        if let date1 = calendar.date(byAdding: .day, value: -5, to: now) {
            csv += "\(formatDate(date1)),Salary Payment,,5000.00\n"
        }
        
        if let date2 = calendar.date(byAdding: .day, value: -10, to: now) {
            csv += "\(formatDate(date2)),Freelance Work,,500.00\n"
        }
        
        // Add expenses
        if let date3 = calendar.date(byAdding: .day, value: -1, to: now) {
            csv += "\(formatDate(date3)),Rent Payment,1200.00,\n"
        }
        
        if let date4 = calendar.date(byAdding: .day, value: -3, to: now) {
            csv += "\(formatDate(date4)),Walmart Groceries,350.00,\n"
        }
        
        if let date5 = calendar.date(byAdding: .day, value: -7, to: now) {
            csv += "\(formatDate(date5)),Shell Gas Station,150.00,\n"
        }
        
        if let date6 = calendar.date(byAdding: .day, value: -2, to: now) {
            csv += "\(formatDate(date6)),AMC Movie Theater,80.00,\n"
        }
        
        if let date7 = calendar.date(byAdding: .day, value: -4, to: now) {
            csv += "\(formatDate(date7)),Amazon Shopping,200.00,\n"
        }
        
        if let date8 = calendar.date(byAdding: .day, value: -6, to: now) {
            csv += "\(formatDate(date8)),CVS Pharmacy,45.00,\n"
        }
        
        return csv
    }
    
    /// Generate CSV with single Amount column format
    static func generateSampleCSVWithAmount() -> String {
        let calendar = Calendar.current
        let now = Date()
        
        var csv = "Date,Description,Amount\n"
        
        // Income (positive)
        if let date1 = calendar.date(byAdding: .day, value: -5, to: now) {
            csv += "\(formatDate(date1)),Salary Payment,5000.00\n"
        }
        
        // Expenses (negative)
        if let date2 = calendar.date(byAdding: .day, value: -1, to: now) {
            csv += "\(formatDate(date2)),Rent Payment,-1200.00\n"
        }
        
        if let date3 = calendar.date(byAdding: .day, value: -3, to: now) {
            csv += "\(formatDate(date3)),Walmart Groceries,-350.00\n"
        }
        
        return csv
    }
    
    private static func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MM/dd/yyyy"
        return formatter.string(from: date)
    }
    
    /// Save sample CSV to Documents directory for testing
    static func saveSampleCSVToDocuments() -> URL? {
        let csvContent = generateSampleCSV()
        
        guard let documentsDirectory = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else {
            return nil
        }
        
        let fileURL = documentsDirectory.appendingPathComponent("sample_bank_statement.csv")
        
        do {
            try csvContent.write(to: fileURL, atomically: true, encoding: .utf8)
            return fileURL
        } catch {
            print("Error saving CSV: \(error)")
            return nil
        }
    }
}

