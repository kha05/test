// Your task is to finish this application to satisfy requirements below and make it look like on the attached screenshots. Try to use 80/20 principle.
// Good luck! 🍀

// 1. Setup UI of the ContentView. Try to keep it as similar as possible.
// 2. Subscribe to the timer and count seconds down from 60 to 0 on the ContentView.
// 3. Present PaymentModalView as a sheet after tapping on the "Open payment" button.
// 4. Load payment types from repository in PaymentInfoView. Show loader when waiting for the response. No need to handle error.
// 5. List should be refreshable.
// 6. Show search bar for the list to filter payment types. You can filter items in any way.
// 7. User should select one of the types on the list. Show checkmark next to the name when item is selected.
// 8. Show "Done" button in navigation bar only if payment type is selected. Tapping this button should hide the modal.
// 9. Show "Finish" button on ContentScreen only when "payment type" was selected.
// 10. Replace main view with "FinishView" when user taps on the "Finish" button.

import SwiftUI
import Combine

@MainActor
class Model: ObservableObject {

    @Published private(set) var processDurationInSeconds: Int = 60
    @Published private(set) var isLoading = false
    @Published private(set) var paymentTypes: [PaymentType] = []
    @Published private(set) var filteredPaymentTypes: [PaymentType] = []
    @Published var query: String = ""

    private var task: Task<Void, Error>?

    private var repository: PaymentTypesRepository = PaymentTypesRepositoryImplementation()
    var cancellables: [AnyCancellable] = []

    init() {
//        Timer.publish(every: 1, on: .main, in: .common)
//            .autoconnect()
//            .store(in: &cancellables)
    }

    func start() {
        task = Task {
            for second in stride(from: 60, through: 0, by: -1) {
                processDurationInSeconds = second
                try await Task.sleep(nanoseconds: 1_000_000_000)
            }
        }
    }

    func stop() {
        task?.cancel()
        task = nil
    }

    func fetchPaymentTypes() {
        guard !isLoading else { return }
        isLoading = true
        repository.getTypes { [weak self] result in
            switch result {
            case let .success(types):
                self?.paymentTypes = types
                self?.filteredPaymentTypes = types
            case let .failure(error):
                break
            }
            self?.isLoading = false
        }
    }

    func applyFilters() {
        let query = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        filteredPaymentTypes = query.isEmpty ? paymentTypes : paymentTypes.filter { $0.name.lowercased().contains(query) }
    }

    deinit {
        task = nil
    }
}

struct ContentView: View {
    @StateObject var model = Model()
    @State private var showSheet = false

    var body: some View {
        VStack {
            // Seconds should count down from 60 to 0
            Text("You have only \(model.processDurationInSeconds) seconds left to get the discount")

            Button("Open payment") {
                showSheet = true
            }.sheet(isPresented: $showSheet) {
                PaymentModalView(model: model)
            }

            // Visible only if payment type is selected
            Button("Finish", action: {})
        }.task {
            model.start()
        }.onDisappear {
            model.stop()
        }
    }
}

struct FinishView: View {
    var body: some View {
        Text("Congratulations")
    }
}

struct PaymentModalView : View {
    @ObservedObject var model: Model
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationView {
            PaymentInfoView(model: model)
        }.navigationBarItems(trailing: Button("Done", action: { dismiss() }))
    }
}

struct PaymentInfoView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var model: Model

    var body: some View {
        // Load payment types when presenting the view. Repository has 2 seconds delay.
        // User should select an item.
        // Show checkmark in a selected row.
        //
        // No need to handle error.
        // Use refreshing mechanism to reload the list items.
        // Show loader before response comes.
        // Show search bar to filter payment types
        //
        // Finish button should be only available if user selected payment type.
        // Tapping on Finish button should close the modal.
        Group {
            if model.isLoading {
                ProgressView("Loading payment types...")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List(model.filteredPaymentTypes) {
                    Text($0.name)
                }
            }
        }
        .navigationTitle("Payment info")
        .searchable(text: $model.query, prompt: "Search payment methods")
        .onChange(of: model.query, perform: { _ in model.applyFilters() })
        .navigationBarItems(trailing: Button("Done", action: { dismiss() }))
        .task {
            model.fetchPaymentTypes()
        }.refreshable {
            model.fetchPaymentTypes()
        }
    }
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
    }
}
