//
//  UpdaterSettingsView.swift
//  MeoAsstMac
//
//  Created by hguandl on 13/3/2023.
//

import Sparkle
import SwiftUI

struct UpdaterSettingsView: View {
    private let updater: SPUUpdater

    @State private var automaticallyChecksForUpdates: Bool
    @State private var automaticallyDownloadsUpdates: Bool

    @AppStorage("MaaUseBetaChannel") private var useBetaChannel = false
    @AppStorage("AutoResourceUpdate") var autoResourceUpdate = false
    @AppStorage("ResourceUpdateChannel") var resourceChannel = MAAResourceChannel.github
    @AppStorage("AppUpdateTiming") private var appUpdateTiming = MAAUpdateTiming.beforeEachRun
    @AppStorage("ResourceUpdateTiming") private var resourceUpdateTiming = MAAUpdateTiming.beforeEachRun

    init(updater: SPUUpdater) {
        self.updater = updater
        self.automaticallyChecksForUpdates = updater.automaticallyChecksForUpdates
        self.automaticallyDownloadsUpdates = updater.automaticallyDownloadsUpdates
    }

    var body: some View {
        Form {
            Toggle("接收开发版更新", isOn: $useBetaChannel)

            Toggle("自动检查更新", isOn: $automaticallyChecksForUpdates)
                .onChange(of: automaticallyChecksForUpdates) {
                    updater.automaticallyChecksForUpdates = $1
                }

            Toggle("自动下载更新", isOn: $automaticallyDownloadsUpdates)
                .disabled(!automaticallyChecksForUpdates)
                .onChange(of: automaticallyDownloadsUpdates) {
                    updater.automaticallyDownloadsUpdates = $1
                }

            Divider()

            Picker("资源更新来源", selection: $resourceChannel) {
                ForEach(MAAResourceChannel.allCases, id: \.hashValue) { channel in
                    Text(channel.description).tag(channel)
                }
            }

            if resourceChannel == .mirrorChyan {
                SecureField("CDK", text: mirrorChyanCDK)
            } else if resourceChannel == .github {
                Text("可能需要设置系统代理。")
                    .font(.caption).foregroundStyle(.secondary)
            }

            Toggle("自动资源更新", isOn: $autoResourceUpdate)

            Picker("程序更新时机", selection: $appUpdateTiming) {
                ForEach(MAAUpdateTiming.allCases) { timing in
                    Text(timing.title).tag(timing)
                }
            }

            Picker("资源更新时机", selection: $resourceUpdateTiming) {
                ForEach(MAAUpdateTiming.allCases) { timing in
                    Text(timing.title).tag(timing)
                }
            }

            Text("关卡与活动数据在启动时加载，应用保持打开时至少每 12 小时再拉一次。程序更新仍受「自动检查更新」控制：选「仅在启动时」后平时不再定时检查；选「每次任务开始前」后，开跑前以及每 12 小时都会再查。资源选「每次任务开始前」时，开跑前会先更新关卡数据；若打开了自动资源更新且资源包有新版本，会先下载再开始任务。")
                .font(.caption).foregroundStyle(.secondary)
        }
        .animation(.default, value: resourceChannel)
        .padding()
    }
}

private let mirrorChyanCDK = Binding {
    MirrorChyan.getCDK() ?? ""
} set: {
    _ = MirrorChyan.setCDK($0)
}

struct UpdaterSettingsView_Previews: PreviewProvider {
    private static let updateController = SPUStandardUpdaterController(
        startingUpdater: true, updaterDelegate: nil, userDriverDelegate: nil)

    static var previews: some View {
        UpdaterSettingsView(updater: updateController.updater)
    }
}
