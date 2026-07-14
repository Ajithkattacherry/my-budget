//
//  BankStatementParser.swift
//  MyBudget
//
//  Created by Ajith Antony on 11/29/25.
//

import Foundation
import UniformTypeIdentifiers
import PDFKit

struct ParsedTransaction {
    let date: Date
    let description: String
    let amount: Double
    let type: TransactionType
    let suggestedCategory: ExpenseCategory
}

class BankStatementParser {
    
    /// Parse a CSV file and extract transactions
    /// - Parameter csvContent: The content of the CSV file as a string
    /// - Returns: Array of parsed transactions
    static func parseCSV(_ csvContent: String) -> [ParsedTransaction] {
        var transactions: [ParsedTransaction] = []
        
        let lines = csvContent.components(separatedBy: .newlines)
        guard lines.count > 1 else { return transactions }
        
        // Try to detect the format by examining the header
        let header = lines[0].lowercased()
        
        // Common CSV formats:
        // Format 1: Date,Description,Amount (or Debit/Credit)
        // Format 2: Date,Description,Debit,Credit
        // Format 3: Date,Description,Type,Amount
        
        var dateIndex: Int?
        var descriptionIndex: Int?
        var amountIndex: Int?
        var debitIndex: Int?
        var creditIndex: Int?
        var typeIndex: Int?
        
        let headerColumns = parseCSVLine(header)
        
        // Find column indices
        for (index, column) in headerColumns.enumerated() {
            let col = column.trimmingCharacters(in: .whitespaces)
            if col.contains("date") {
                dateIndex = index
            } else if col.contains("description") || col.contains("memo") || col.contains("details") || col.contains("transaction") {
                descriptionIndex = index
            } else if col.contains("amount") && !col.contains("debit") && !col.contains("credit") {
                amountIndex = index
            } else if col.contains("debit") {
                debitIndex = index
            } else if col.contains("credit") {
                creditIndex = index
            } else if col.contains("type") {
                typeIndex = index
            }
        }
        
        // Parse data rows
        for i in 1..<lines.count {
            let line = lines[i].trimmingCharacters(in: .whitespaces)
            if line.isEmpty { continue }
            
            let columns = parseCSVLine(line)
            guard columns.count > 0 else { continue }
            
            // Extract date
            guard let dateIdx = dateIndex, dateIdx < columns.count,
                  let date = parseDate(columns[dateIdx]) else {
                continue
            }
            
            // Extract description
            let descIdx = descriptionIndex ?? 1
            let description = descIdx < columns.count ? columns[descIdx].trimmingCharacters(in: .whitespaces) : ""
            
            // Extract amount and determine type
            var amount: Double = 0
            var transactionType: TransactionType = .expense
            
            if let debitIdx = debitIndex, let creditIdx = creditIndex {
                // Format with separate Debit/Credit columns
                if debitIdx < columns.count, let debit = parseAmount(columns[debitIdx]), debit > 0 {
                    amount = debit
                    transactionType = .expense
                } else if creditIdx < columns.count, let credit = parseAmount(columns[creditIdx]), credit > 0 {
                    amount = credit
                    transactionType = .income
                } else {
                    continue
                }
            } else if let amtIdx = amountIndex, amtIdx < columns.count {
                // Format with single Amount column
                if let parsedAmount = parseAmount(columns[amtIdx]) {
                    amount = abs(parsedAmount)
                    // Negative amounts are typically expenses, positive are income
                    transactionType = parsedAmount < 0 ? .expense : .income
                } else {
                    continue
                }
            } else {
                continue
            }
            
            // Categorize based on description
            let category = categorizeTransaction(description: description, type: transactionType)
            
            let transaction = ParsedTransaction(
                date: date,
                description: description,
                amount: amount,
                type: transactionType,
                suggestedCategory: category
            )
            
            transactions.append(transaction)
        }
        
        return transactions
    }
    
    /// Parse a CSV line handling quoted fields
    private static func parseCSVLine(_ line: String) -> [String] {
        var result: [String] = []
        var currentField = ""
        var insideQuotes = false
        
        for char in line {
            if char == "\"" {
                insideQuotes.toggle()
            } else if char == "," && !insideQuotes {
                result.append(currentField)
                currentField = ""
            } else {
                currentField.append(char)
            }
        }
        result.append(currentField)
        
        return result
    }
    
    /// Parse date from various formats
    private static func parseDate(_ dateString: String) -> Date? {
        let formatters: [DateFormatter] = [
            createFormatter("MM/dd/yyyy"),
            createFormatter("dd/MM/yyyy"),
            createFormatter("yyyy-MM-dd"),
            createFormatter("MM-dd-yyyy"),
            createFormatter("dd-MM-yyyy"),
            createFormatter("MMM dd, yyyy"),
            createFormatter("MMMM dd, yyyy")
        ]
        
        for formatter in formatters {
            if let date = formatter.date(from: dateString.trimmingCharacters(in: .whitespaces)) {
                return date
            }
        }
        
        return nil
    }
    
    private static func createFormatter(_ format: String) -> DateFormatter {
        let formatter = DateFormatter()
        formatter.dateFormat = format
        formatter.locale = Locale(identifier: "en_US_POSIX")
        return formatter
    }
    
    /// Parse amount from string
    private static func parseAmount(_ amountString: String) -> Double? {
        let cleaned = amountString
            .replacingOccurrences(of: "$", with: "")
            .replacingOccurrences(of: ",", with: "")
            .replacingOccurrences(of: "(", with: "-")
            .replacingOccurrences(of: ")", with: "")
            .trimmingCharacters(in: .whitespaces)
        
        return Double(cleaned)
    }
    
    /// Categorize transaction based on description keywords
    private static func categorizeTransaction(description: String, type: TransactionType) -> ExpenseCategory {
        guard type == .expense else { return .other }
        
        let lowercased = description.lowercased()
        
        // Food category
        if lowercased.contains("restaurant") || lowercased.contains("cafe") ||
           lowercased.contains("mcdonald") || lowercased.contains("starbucks") ||
           lowercased.contains("pizza") || lowercased.contains("food") ||
           lowercased.contains("grocery") || lowercased.contains("supermarket") ||
           lowercased.contains("walmart") || lowercased.contains("target") ||
           lowercased.contains("kroger") || lowercased.contains("safeway") {
            return .food
        }
        
        // Transportation
        if lowercased.contains("gas") || lowercased.contains("fuel") ||
           lowercased.contains("uber") || lowercased.contains("lyft") ||
           lowercased.contains("taxi") || lowercased.contains("parking") ||
           lowercased.contains("metro") || lowercased.contains("transit") ||
           lowercased.contains("bus") || lowercased.contains("train") ||
           lowercased.contains("airline") || lowercased.contains("flight") {
            return .transportation
        }
        
        // Bills
        if lowercased.contains("electric") || lowercased.contains("utility") ||
           lowercased.contains("water") || lowercased.contains("gas bill") ||
           lowercased.contains("internet") || lowercased.contains("cable") ||
           lowercased.contains("phone") || lowercased.contains("mobile") ||
           lowercased.contains("rent") || lowercased.contains("mortgage") ||
           lowercased.contains("insurance") || lowercased.contains("subscription") {
            return .bills
        }
        
        // Shopping
        if lowercased.contains("amazon") || lowercased.contains("store") ||
           lowercased.contains("shop") || lowercased.contains("mall") ||
           lowercased.contains("retail") || lowercased.contains("clothing") ||
           lowercased.contains("apparel") {
            return .shopping
        }
        
        // Entertainment
        if lowercased.contains("movie") || lowercased.contains("cinema") ||
           lowercased.contains("netflix") || lowercased.contains("spotify") ||
           lowercased.contains("entertainment") || lowercased.contains("game") ||
           lowercased.contains("theater") || lowercased.contains("concert") {
            return .entertainment
        }
        
        // Healthcare
        if lowercased.contains("pharmacy") || lowercased.contains("drug") ||
           lowercased.contains("hospital") || lowercased.contains("doctor") ||
           lowercased.contains("medical") || lowercased.contains("health") ||
           lowercased.contains("dental") || lowercased.contains("clinic") {
            return .healthcare
        }
        
        // Education
        if lowercased.contains("school") || lowercased.contains("university") ||
           lowercased.contains("tuition") || lowercased.contains("education") ||
           lowercased.contains("course") || lowercased.contains("book") {
            return .education
        }
        
        return .other
    }
    
    // MARK: - PDF Parsing
    
    /// Parse a PDF file and extract transactions
    /// - Parameter pdfURL: URL to the PDF file
    /// - Returns: Array of parsed transactions
    static func parsePDF(_ pdfURL: URL) -> [ParsedTransaction] {
        guard let pdfDocument = PDFDocument(url: pdfURL) else {
            return []
        }
        
        var allText = ""
        
        // Extract text from all pages
        for pageIndex in 0..<pdfDocument.pageCount {
            if let page = pdfDocument.page(at: pageIndex),
               let pageText = page.string {
                allText += pageText + "\n"
            }
        }
        
        return parsePDFText(allText)
    }
    
    /// Parse PDF text content and extract transactions
    /// - Parameter text: The extracted text from PDF
    /// - Returns: Array of parsed transactions
    static func parsePDFText(_ text: String) -> [ParsedTransaction] {
        var transactions: [ParsedTransaction] = []
        
        let lines = text.components(separatedBy: .newlines)
        
        // Common patterns for bank statements:
        // Pattern 1: MM/DD/YYYY Description $Amount
        // Pattern 2: MM/DD/YYYY Description Amount (with CR/DR indicators)
        // Pattern 3: Date Description Debit Credit
        
        // Regex patterns to match transaction lines
        let patterns = [
            // Pattern: MM/DD/YYYY or DD/MM/YYYY followed by description and amount
            #"(\d{1,2}[/-]\d{1,2}[/-]\d{2,4})\s+(.+?)\s+([\$]?[\d,]+\.?\d{0,2})\s*(CR|DR|DEBIT|CREDIT)?"#,
            // Pattern: Date Description Amount (with parentheses for negative)
            #"(\d{1,2}[/-]\d{1,2}[/-]\d{2,4})\s+(.+?)\s+\(?([\$]?[\d,]+\.?\d{0,2})\)?"#,
            // Pattern: Date Description Amount (simple)
            #"(\d{1,2}[/-]\d{1,2}[/-]\d{2,4})\s+(.+?)\s+([\$]?[\d,]+\.?\d{0,2})"#
        ]
        
        for line in lines {
            let trimmedLine = line.trimmingCharacters(in: .whitespaces)
            if trimmedLine.isEmpty || trimmedLine.count < 10 { continue }
            
            // Skip header lines and summary lines
            let lowercased = trimmedLine.lowercased()
            if lowercased.contains("date") && lowercased.contains("description") ||
               lowercased.contains("balance") || lowercased.contains("total") ||
               lowercased.contains("statement") || lowercased.contains("account") {
                continue
            }
            
            // Try each pattern
            for pattern in patterns {
                if let transaction = extractTransactionFromLine(trimmedLine, pattern: pattern) {
                    transactions.append(transaction)
                    break // Found a match, move to next line
                }
            }
        }
        
        // If we didn't find many transactions with regex, try a more flexible approach
        if transactions.count < 3 {
            transactions = parsePDFTextFlexible(text)
        }
        
        return transactions
    }
    
    /// Extract transaction from a line using regex pattern
    private static func extractTransactionFromLine(_ line: String, pattern: String) -> ParsedTransaction? {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else {
            return nil
        }
        
        let nsString = line as NSString
        let results = regex.matches(in: line, options: [], range: NSRange(location: 0, length: nsString.length))
        
        guard let match = results.first, match.numberOfRanges >= 4 else {
            return nil
        }
        
        // Extract date
        let dateRange = match.range(at: 1)
        guard dateRange.location != NSNotFound,
              let dateString = nsString.substring(with: dateRange) as String?,
              let date = parseDate(dateString) else {
            return nil
        }
        
        // Extract description
        let descRange = match.range(at: 2)
        guard descRange.location != NSNotFound else { return nil }
        var description = nsString.substring(with: descRange).trimmingCharacters(in: .whitespaces)
        
        // Clean up description (remove extra spaces, special characters at start/end)
        description = description.replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
        
        // Extract amount
        let amountRange = match.range(at: 3)
        guard amountRange.location != NSNotFound,
              let amountString = nsString.substring(with: amountRange) as String?,
              let amount = parseAmount(amountString) else {
            return nil
        }
        
        // Determine transaction type
        var transactionType: TransactionType = .expense
        if match.numberOfRanges >= 4 {
            let typeRange = match.range(at: 4)
            if typeRange.location != NSNotFound {
                let typeString = nsString.substring(with: typeRange).uppercased()
                if typeString.contains("CR") || typeString.contains("CREDIT") {
                    transactionType = .income
                } else if typeString.contains("DR") || typeString.contains("DEBIT") {
                    transactionType = .expense
                }
            }
        }
        
        // If amount is negative or in parentheses, it's likely an expense
        if amountString.contains("(") || amountString.hasPrefix("-") {
            transactionType = .expense
        }
        
        // Categorize transaction
        let category = categorizeTransaction(description: description, type: transactionType)
        
        return ParsedTransaction(
            date: date,
            description: description,
            amount: abs(amount),
            type: transactionType,
            suggestedCategory: category
        )
    }
    
    /// More flexible parsing for PDFs that don't match standard patterns
    private static func parsePDFTextFlexible(_ text: String) -> [ParsedTransaction] {
        var transactions: [ParsedTransaction] = []
        
        let lines = text.components(separatedBy: .newlines)
        var currentDate: Date?
        
        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.isEmpty { continue }
            
            // Try to find a date in the line
            if let date = findDateInText(trimmed) {
                currentDate = date
            }
            
            // Look for amount patterns
            let amountPattern = #"[\$]?([\d,]+\.?\d{0,2})"#
            if let regex = try? NSRegularExpression(pattern: amountPattern),
               let date = currentDate {
                let nsString = trimmed as NSString
                let results = regex.matches(in: trimmed, options: [], range: NSRange(location: 0, length: nsString.length))
                
                for match in results {
                    let amountRange = match.range(at: 1)
                    if amountRange.location != NSNotFound,
                       let amountString = nsString.substring(with: amountRange) as String?,
                       let amount = parseAmount(amountString),
                       amount > 10 { // Filter out small numbers that aren't amounts
                        
                        // Extract description (everything before the amount)
                        let descEnd = amountRange.location
                        let description = nsString.substring(to: descEnd).trimmingCharacters(in: .whitespaces)
                        
                        if !description.isEmpty && description.count > 3 {
                            // Try to determine type from context (this is a best guess)
                            // Most transactions in statements are expenses unless marked otherwise
                            let transactionType: TransactionType = .expense
                            let category = categorizeTransaction(description: description, type: transactionType)
                            
                            transactions.append(ParsedTransaction(
                                date: date,
                                description: description,
                                amount: abs(amount),
                                type: transactionType,
                                suggestedCategory: category
                            ))
                        }
                    }
                }
            }
        }
        
        return transactions
    }
    
    /// Find a date in text string
    private static func findDateInText(_ text: String) -> Date? {
        let datePatterns = [
            #"\d{1,2}/\d{1,2}/\d{2,4}"#,
            #"\d{1,2}-\d{1,2}-\d{2,4}"#,
            #"\d{1,2}\.\d{1,2}\.\d{2,4}"#
        ]
        
        for pattern in datePatterns {
            if let regex = try? NSRegularExpression(pattern: pattern),
               let match = regex.firstMatch(in: text, options: [], range: NSRange(location: 0, length: text.count)),
               match.range.location != NSNotFound {
                let dateString = (text as NSString).substring(with: match.range)
                if let date = parseDate(dateString) {
                    return date
                }
            }
        }
        
        return nil
    }
}

