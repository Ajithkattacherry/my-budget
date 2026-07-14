//
//  BankStatementImportView.swift
//  MyBudget
//
//  Created by Ajith Antony on 11/29/25.
//

import SwiftUI
import SwiftData
import UniformTypeIdentifiers

struct BankStatementImportView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    
    @State private var showingFilePicker = false
    @State private var parsedTransactions: [ParsedTransaction] = []
    @State private var selectedTransactions: Set<Int> = []
    @State private var isImporting = false
    @State private var importError: String?
    @State private var showSuccessAlert = false
    
    var body: some View {
        NavigationView {
            VStack {
                if parsedTransactions.isEmpty {
                    // Empty state - show file picker button
                    VStack(spacing: 20) {
                        Image(systemName: "doc.text.magnifyingglass")
                            .font(.system(size: 60))
                            .foregroundColor(.blue)
                        
                        Text("Import Bank Statement")
                            .font(.title2)
                            .fontWeight(.bold)
                        
                        Text("Upload a CSV or PDF file from your bank to automatically extract transactions")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                        
                        Button(action: {
                            showingFilePicker = true
                        }) {
                            HStack {
                                Image(systemName: "folder.fill")
                                Text("Choose CSV or PDF File")
                            }
                            .font(.headline)
                            .foregroundColor(.white)
                            .padding()
                            .frame(maxWidth: .infinity)
                            .background(Color.blue)
                            .cornerRadius(12)
                        }
                        .padding(.horizontal)
                        
                        #if DEBUG
                        Button(action: {
                            loadSampleData()
                        }) {
                            HStack {
                                Image(systemName: "doc.text.fill")
                                Text("Load Sample CSV (Testing)")
                            }
                            .font(.subheadline)
                            .foregroundColor(.blue)
                            .padding()
                            .frame(maxWidth: .infinity)
                            .background(Color(.systemGray6))
                            .cornerRadius(12)
                        }
                        .padding(.horizontal)
                        #endif
                        
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Supported Formats:")
                                .font(.subheadline)
                                .fontWeight(.semibold)
                            
                            Text("CSV:")
                            Text("• Date, Description, Amount")
                            Text("• Date, Description, Debit, Credit")
                            Text("• Date, Description, Type, Amount")
                            
                            Text("\nPDF:")
                            Text("• Standard bank statement PDFs")
                            Text("• Text-based PDFs (not scanned images)")
                            Text("• Common formats: MM/DD/YYYY Description Amount")
                        }
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .padding()
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color(.systemGray6))
                        .cornerRadius(8)
                        .padding(.horizontal)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    // Show parsed transactions
                    VStack(spacing: 0) {
                        // Header with select all
                        HStack {
                            Button(action: {
                                if selectedTransactions.count == parsedTransactions.count {
                                    selectedTransactions.removeAll()
                                } else {
                                    selectedTransactions = Set(0..<parsedTransactions.count)
                                }
                            }) {
                                Text(selectedTransactions.count == parsedTransactions.count ? "Deselect All" : "Select All")
                                    .font(.subheadline)
                            }
                            
                            Spacer()
                            
                            Text("\(selectedTransactions.count) of \(parsedTransactions.count) selected")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                        }
                        .padding()
                        .background(Color(.systemGray6))
                        
                        // Transactions list
                        List {
                            ForEach(Array(parsedTransactions.enumerated()), id: \.offset) { index, transaction in
                                TransactionImportRow(
                                    transaction: transaction,
                                    isSelected: selectedTransactions.contains(index)
                                ) {
                                    if selectedTransactions.contains(index) {
                                        selectedTransactions.remove(index)
                                    } else {
                                        selectedTransactions.insert(index)
                                    }
                                }
                            }
                        }
                        .listStyle(.plain)
                    }
                }
            }
            .navigationTitle("Import Statement")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                
                if !parsedTransactions.isEmpty {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Import") {
                            importSelectedTransactions()
                        }
                        .disabled(selectedTransactions.isEmpty || isImporting)
                    }
                }
            }
            .fileImporter(
                isPresented: $showingFilePicker,
                allowedContentTypes: [.commaSeparatedText, .text, .data, .pdf],
                allowsMultipleSelection: false
            ) { result in
                handleFileSelection(result)
            }
            .alert("Import Successful", isPresented: $showSuccessAlert) {
                Button("OK") {
                    dismiss()
                }
            } message: {
                Text("Successfully imported \(selectedTransactions.count) transaction(s)")
            }
            .alert("Import Error", isPresented: .constant(importError != nil)) {
                Button("OK") {
                    importError = nil
                }
            } message: {
                if let error = importError {
                    Text(error)
                }
            }
        }
    }
    
    #if DEBUG
    private func loadSampleData() {
        let csvContent = SampleCSVGenerator.generateSampleCSV()
        let transactions = BankStatementParser.parseCSV(csvContent)
        
        if transactions.isEmpty {
            importError = "No transactions found in sample data"
        } else {
            parsedTransactions = transactions
            selectedTransactions = Set(0..<transactions.count)
        }
    }
    #endif
    
    private func handleFileSelection(_ result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            guard let url = urls.first else { return }
            
            // Check if we have access to the file
            guard url.startAccessingSecurityScopedResource() else {
                importError = "Unable to access the selected file"
                return
            }
            defer { url.stopAccessingSecurityScopedResource() }
            
            let fileExtension = url.pathExtension.lowercased()
            var transactions: [ParsedTransaction] = []
            
            if fileExtension == "pdf" {
                // Parse PDF file
                transactions = BankStatementParser.parsePDF(url)
                
                if transactions.isEmpty {
                    importError = "No transactions found in the PDF. The PDF format may not be supported, or it may be a scanned image (OCR not supported)."
                } else {
                    parsedTransactions = transactions
                    selectedTransactions = Set(0..<transactions.count) // Select all by default
                }
            } else {
                // Parse CSV file
                do {
                    let csvContent = try String(contentsOf: url, encoding: .utf8)
                    transactions = BankStatementParser.parseCSV(csvContent)
                    
                    if transactions.isEmpty {
                        importError = "No transactions found in the file. Please check the CSV format."
                    } else {
                        parsedTransactions = transactions
                        selectedTransactions = Set(0..<transactions.count) // Select all by default
                    }
                } catch {
                    importError = "Error reading file: \(error.localizedDescription)"
                }
            }
            
        case .failure(let error):
            importError = "Error selecting file: \(error.localizedDescription)"
        }
    }
    
    private func importSelectedTransactions() {
        isImporting = true
        
        let transactionsToImport = selectedTransactions.compactMap { index -> Transaction? in
            guard index < parsedTransactions.count else { return nil }
            let parsed = parsedTransactions[index]
            
            return Transaction(
                amount: parsed.amount,
                type: parsed.type,
                category: parsed.suggestedCategory,
                note: parsed.description,
                date: parsed.date
            )
        }
        
        for transaction in transactionsToImport {
            modelContext.insert(transaction)
        }
        
        do {
            try modelContext.save()
            showSuccessAlert = true
            isImporting = false
        } catch {
            importError = "Error saving transactions: \(error.localizedDescription)"
            isImporting = false
        }
    }
}

struct TransactionImportRow: View {
    let transaction: ParsedTransaction
    let isSelected: Bool
    let onToggle: () -> Void
    
    var body: some View {
        Button(action: onToggle) {
            HStack {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .foregroundColor(isSelected ? .blue : .gray)
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(transaction.description)
                        .font(.body)
                        .foregroundColor(.primary)
                    
                    HStack {
                        Text(transaction.date, format: .dateTime.month().day().year())
                            .font(.caption)
                            .foregroundColor(.secondary)
                        
                        Text("•")
                            .foregroundColor(.secondary)
                        
                        Text(transaction.suggestedCategory.rawValue)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                
                Spacer()
                
                VStack(alignment: .trailing, spacing: 4) {
                    Text(formatCurrency(transaction.amount))
                        .font(.body)
                        .fontWeight(.semibold)
                        .foregroundColor(transaction.type == .income ? .green : .red)
                    
                    Text(transaction.type.rawValue)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            .padding(.vertical, 4)
        }
        .buttonStyle(.plain)
    }
    
    private func formatCurrency(_ amount: Double) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = "USD"
        return formatter.string(from: NSNumber(value: amount)) ?? "$0.00"
    }
}

#Preview {
    BankStatementImportView()
        .modelContainer(for: Transaction.self, inMemory: true)
}

