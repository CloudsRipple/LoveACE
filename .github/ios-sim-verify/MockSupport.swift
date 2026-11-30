import Foundation
import SwiftUI

// MARK: - Minimal Models & Styling matching LoveACE iOS

struct UniResponse<T: Sendable>: Sendable {
    let success: Bool
    let data: T?
    let message: String
    let error: String?
    let retryable: Bool

    static func success(_ data: T, message: String = "操作成功") -> UniResponse {
        UniResponse(success: true, data: data, message: message, error: nil, retryable: false)
    }

    static func failure(_ error: String, message: String = "操作失败", retryable: Bool = false) -> UniResponse {
        UniResponse(success: false, data: nil, message: message, error: error, retryable: retryable)
    }
}

struct ElectricityBalance: Codable, Sendable {
    let remainingPurchased: Double
    let remainingSubsidy: Double
    var total: Double { remainingPurchased + remainingSubsidy }

    init(remainingPurchased: Double = 0.0, remainingSubsidy: Double = 0.0) {
        self.remainingPurchased = remainingPurchased
        self.remainingSubsidy = remainingSubsidy
    }
}

struct ElectricityUsageRecord: Codable, Identifiable, Sendable {
    var id: String { "\(recordTime)_\(meterName)" }
    let recordTime: String
    let usageAmount: Double
    let meterName: String
}

struct PaymentRecord: Codable, Identifiable, Sendable {
    var id: String { "\(paymentTime)_\(amount)" }
    let paymentTime: String
    let amount: Double
    let paymentType: String
}

struct ElectricityInfo: Codable, Sendable {
    let balance: ElectricityBalance
    let usageRecords: [ElectricityUsageRecord]
    let payments: [PaymentRecord]
}

struct SelectOption: Identifiable, Hashable, Sendable {
    var id: String { value }
    let value: String
    let name: String
}

struct StudentInfo: Sendable {
    let studentId: String
    let name: String
    let balance: Double
}

struct UtilityPaymentResult: Sendable {
    let success: Bool
    let message: String
}

enum AppFont {
    static let heroNumber = Font.system(size: 52, weight: .bold, design: .rounded)
}

// MARK: - Mock Services & ViewModels

actor ISIMService {
    func getBuildings() async -> UniResponse<[[String: String]]> {
        .success([
            ["code": "B1", "name": "龙湖东校区 1栋"],
            ["code": "B2", "name": "龙湖东校区 2栋"],
        ])
    }

    func getFloors(buildingCode: String) async -> UniResponse<[[String: String]]> {
        .success([
            ["code": "\(buildingCode)-F3", "name": "3层"],
            ["code": "\(buildingCode)-F4", "name": "4层"],
        ])
    }

    func getRooms(floorCode: String) async -> UniResponse<[[String: String]]> {
        .success([
            ["code": "\(floorCode)-R301", "name": "301室"],
            ["code": "\(floorCode)-R302", "name": "302室"],
        ])
    }

    func getElectricityInfo(roomCode: String, displayText: String? = nil) async -> UniResponse<ElectricityInfo> {
        .success(
            ElectricityInfo(
                balance: ElectricityBalance(remainingPurchased: 98.5, remainingSubsidy: 30.0),
                usageRecords: [
                    ElectricityUsageRecord(recordTime: "2026-11-30", usageAmount: 4.25, meterName: "照明电表")
                ],
                payments: [
                    PaymentRecord(paymentTime: "2026-11-20", amount: 100.0, paymentType: "一卡通划转")
                ]
            )
        )
    }
}

@MainActor @Observable
final class AuthViewModel {
    var isimService: ISIMService? = ISIMService()
}

@MainActor @Observable
final class YKTViewModel {
    var studentInfo: StudentInfo? = nil
    var dorms: [SelectOption] = []
    var buildings: [SelectOption] = []
    var floors: [SelectOption] = []
    var rooms: [SelectOption] = []
    var selectedDorm: SelectOption? = nil
    var selectedBuilding: SelectOption? = nil
    var selectedFloor: SelectOption? = nil
    var selectedRoom: SelectOption? = nil
    var loadingOptions = false
    var isPaying = false
    var paymentResult: UtilityPaymentResult? = nil

    func selectDorm(_ option: SelectOption) { selectedDorm = option }
    func selectBuilding(_ option: SelectOption) { selectedBuilding = option }
    func selectFloor(_ option: SelectOption) { selectedFloor = option }
    func selectRoom(_ option: SelectOption) { selectedRoom = option }
    func payElectricity(amount: Int) {}
}

// MARK: - Test Harness App (mirrors MoreView nested NavigationStack & iPad sidebar unnested mode)

@main
struct VerifyHarnessApp: App {
    @State private var authVM = AuthViewModel()
    private let sidebarMode: Bool

    init() {
        UserDefaults.standard.removeObject(forKey: "elec_room_code")
        UserDefaults.standard.removeObject(forKey: "elec_room_display")
        self.sidebarMode = ProcessInfo.processInfo.arguments.contains("--mode=ipad-sidebar")
    }

    var body: some Scene {
        WindowGroup {
            Group {
                if sidebarMode {
                    ElectricityView()
                } else {
                    NavigationStack {
                        List {
                            NavigationLink("宿舍电费") {
                                ElectricityView()
                            }
                        }
                        .navigationTitle("更多功能")
                    }
                }
            }
            .environment(authVM)
        }
    }
}
